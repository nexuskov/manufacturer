#include "catalogue.hpp"
#include <algorithm>
#include <fstream>
#include <set>
#include <stdexcept>
#include <system_error>

namespace kov {
namespace {
using json = nlohmann::json;
bool token(const std::string& s) {
    return !s.empty() && s.size() <= 96 && std::all_of(s.begin(),s.end(),[](unsigned char c) {
        return (c>='a'&&c<='z')||(c>='A'&&c<='Z')||(c>='0'&&c<='9')||c=='.'||c=='_'||c=='-';
    });
}
bool version(const std::string& s, std::array<int,3>& v) {
    std::size_t pos=0;
    for(int i=0;i<3;++i) {
        int n=0,d=0;
        while(pos<s.size()&&s[pos]>='0'&&s[pos]<='9') {
            if(++d>5) return false;
            n=n*10+s[pos++]-'0';
        }
        if(!d) return false;
        v[i]=n;
        if(i<2&&(pos>=s.size()||s[pos++]!='.')) return false;
    }
    return pos==s.size();
}
const std::set<std::string> categories{
    "FrontalCortex","OperatingSystem","Arms","Face","Skeleton","Hands",
    "NervousSystem","CirculatorySystem","IntegumentarySystem","Legs"
};
void require(bool ok,const char* message) { if(!ok) throw std::runtime_error(message); }
}
bool Catalogue::Register(const nlohmann::json& m,std::string& error) {
    try {
        require(m.is_object(),"manifest must be an object");
        require(m.at("apiVersion").is_number_integer() && m.at("apiVersion")==ApiVersion,"unsupported API version");
        const auto id=m.at("id").get<std::string>();
        const auto name=m.at("name").get<std::string>();
        require(token(id)&&id.starts_with("kov."),"invalid series ID");
        require(!name.empty()&&name.size()<=128&&std::none_of(name.begin(),name.end(),[](unsigned char c){return c<32;}),"invalid series name");
        require(std::find(series_.begin(),series_.end(),id)==series_.end(),"duplicate series ID");
        std::array<int,3> min{},ver{},current{};
        require(version(m.at("version").get<std::string>(),ver),"invalid series version");
        require(version(m.at("minimumCoreVersion").get<std::string>(),min)&&version(Version,current)&&min<=current,"incompatible minimum Core version");
        const auto& entries=m.at("products");
        require(entries.is_array()&&!entries.empty()&&entries.size()<=256&&products_.size()+entries.size()<=4096,"invalid product count");
        std::vector<Product> pending;
        std::set<std::string> keys,records;
        for(const auto& old:products_) {
            keys.insert(old.key);
            records.insert(old.records.begin(),old.records.end());
        }
        for(const auto& entry:entries) {
            Product p;
            p.series=id; p.seriesName=name;
            p.code=entry.at("id").get<std::string>();
            require(token(p.code),"invalid product code");
            p.key=id+"/"+p.code;
            require(keys.insert(p.key).second,"duplicate product ID");
            p.category=entry.at("category").get<std::string>();
            require(categories.contains(p.category),"invalid cyberware category");
            require(entry.at("price").is_number_integer(),"price must be an integer");
            const auto price=entry.at("price").get<std::int64_t>();
            require(price>0&&price<=100000000,"price outside supported range");
            p.price=static_cast<std::int32_t>(price);
            p.iconic=entry.at("iconic").get<bool>();
            const auto& variants=entry.at("records");
            p.records={variants.at("5").get<std::string>(),variants.at("5+").get<std::string>(),variants.at("5++").get<std::string>()};
            std::set<std::string> own;
            for(const auto& record:p.records) {
                require(token(record)&&record.starts_with("Items."),"invalid item record");
                require(!records.contains(record),"record already belongs to another product");
                own.insert(record);
            }
            records.insert(own.begin(),own.end());
            pending.push_back(std::move(p));
        }
        // Publish only after every product has passed validation.
        products_.reserve(products_.size()+pending.size());
        series_.reserve(series_.size()+1);
        series_.push_back(id);
        for(auto& product:pending) products_.push_back(std::move(product));
        error.clear();
        return true;
    } catch(const std::exception& e) { error=e.what(); return false; }
}
std::vector<std::string> Catalogue::Discover(const std::filesystem::path& root) {
    std::vector<std::string> errors;
    std::error_code ec;
    if(!std::filesystem::exists(root,ec)) {
        if(ec) errors.push_back("series directory: "+ec.message());
        return errors;
    }
    if(std::filesystem::is_symlink(root,ec)||ec||!std::filesystem::is_directory(root,ec)||ec)
        return {"invalid series directory"};
    std::vector<std::filesystem::path> paths;
    for(std::filesystem::directory_iterator it(root,ec),end;!ec&&it!=end;it.increment(ec)) {
        std::error_code status;
        if(it->path().extension()!=".json"||it->is_symlink(status)||status||!it->is_regular_file(status)||status) continue;
        paths.push_back(it->path());
        if(paths.size()>128) return {"too many series manifests (max 128); discovery aborted"};
    }
    if(ec) return {"series directory enumeration failed: "+ec.message()};
    std::sort(paths.begin(),paths.end());
    for(const auto& path:paths) {
        try {
            const auto size=std::filesystem::file_size(path);
            require(size>0&&size<=256*1024,"manifest size outside limits");
            std::ifstream stream(path,std::ios::binary);
            require(static_cast<bool>(stream),"cannot open manifest");
            auto m=json::parse(stream);
            std::string error;
            if(!Register(m,error)) errors.push_back(path.filename().string()+": "+error);
        } catch(const std::exception& e) { errors.push_back(path.filename().string()+": "+e.what()); }
    }
    return errors;
}
const Product* Catalogue::At(int i) const { return i>=0&&static_cast<std::size_t>(i)<products_.size()?&products_[i]:nullptr; }
int Catalogue::Count() const { return static_cast<int>(products_.size()); }
int Catalogue::AvailableCount() const { return static_cast<int>(std::count_if(products_.begin(),products_.end(),[](const Product& p){return p.available;})); }
std::string Catalogue::Find(const std::string& record) const {
    for(const auto& p:products_) if(p.available&&std::find(p.records.begin(),p.records.end(),record)!=p.records.end()) return p.key;
    return {};
}
bool Catalogue::Validate(int index,bool available) {
    if(!At(index)) return false;
    products_[index].available=available;
    return true;
}
void Catalogue::ResetAvailability() { for(auto& p:products_) p.available=false; }
}
