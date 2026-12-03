#include "catalogue.hpp"
#include <algorithm>
#include <charconv>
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
void require(bool ok,const char* message) { if(!ok) throw std::runtime_error(message); }
std::string optionalText(const json& entry, const char* field, std::size_t limit) {
    const auto value = entry.find(field);
    if (value == entry.end() || !value->is_string()) return {};
    auto text = value->get<std::string>();
    if (text.size() > limit || std::any_of(text.begin(), text.end(),
            [](unsigned char ch) { return ch < 32; })) return {};
    return text;
}
Presentation presentation(const json& entry, std::string name) {
    Presentation result;
    result.name = std::move(name);
    result.description = optionalText(entry, "description", 2048);
    result.nameLocKey = optionalText(entry, "nameLocKey", 128);
    result.descriptionLocKey = optionalText(entry, "descriptionLocKey", 128);
    result.artwork = optionalText(entry, "artwork", 256);
    const auto order = entry.find("displayOrder");
    if (order != entry.end() && order->is_number_integer() && *order <= 100000 &&
        (order->is_number_unsigned() || *order >= -100000)) {
        result.displayOrder = order->get<std::int32_t>();
    }
    return result;
}
std::int32_t accentColor(const json& entry) {
    const auto text = optionalText(entry, "accentColor", 7);
    if (text.size() != 7 || text.front() != '#') return -1;
    const auto* end = text.data() + text.size();
    std::uint32_t color{};
    const auto parsed = std::from_chars(text.data() + 1, end, color, 16);
    return parsed.ec == std::errc{} && parsed.ptr == end ? static_cast<std::int32_t>(color) : -1;
}
bool hasRequirements(const json& entry, const char* field) {
    const auto values = entry.find(field);
    if (values == entry.end()) return false;
    require(values->is_array(), "requirements must be arrays");
    for (const auto& value : *values) {
        require(value.is_string() && token(value.get<std::string>()), "invalid requirement identifier");
    }
    return !values->empty();
}
}

bool Catalogue::Register(const nlohmann::json& m,std::string& error) {
    try {
        require(m.is_object(),"manifest must be an object");
        require(m.at("apiVersion").is_number_integer() && m.at("apiVersion")==ApiVersion,"unsupported API version");
        const auto id=m.at("id").get<std::string>();
        const auto name=m.at("name").get<std::string>();
        require(token(id)&&id.starts_with("kov."),"invalid series ID");
        require(!name.empty()&&name.size()<=128&&std::none_of(name.begin(),name.end(),[](unsigned char c){return c<32;}),"invalid series name");
        require(!GetSeries(id),"duplicate series ID");
        require(!hasRequirements(m, "requiredCapabilities"), "unsupported required series capability");
        Series series{id, m.at("version").get<std::string>(), m.at("minimumCoreVersion").get<std::string>(),
                      optionalText(m, "branding", 128), optionalText(m, "brandingLocKey", 128),
                      presentation(m, name), accentColor(m)};
        std::array<int,3> min{},ver{},current{};
        require(version(series.version,ver),"invalid series version");
        require(version(series.minimumCoreVersion,min)&&version(Version,current)&&min<=current,"incompatible minimum Core version");
        const auto& entries=m.at("products");
        require(entries.is_array()&&entries.size()<=256&&products_.size()+entries.size()<=4096,"invalid product count");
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
            require(token(p.category),"invalid category identifier");
            auto productName = optionalText(entry, "name", 128);
            p.presentation = presentation(entry, productName.empty() ? p.code : std::move(productName));
            const auto flagship = entry.find("flagship");
            p.flagship = flagship != entry.end() && flagship->is_boolean() && flagship->get<bool>();
            for (const auto field : {"requiredCapabilities", "requiredGameContent",
                                     "availabilityRequirements", "purchaseRestrictions"}) {
                if (hasRequirements(entry, field) && p.unavailableReason.empty()) {
                    p.unavailableReason = std::string("unsupported requirements: ") + field;
                }
            }
            require(entry.at("price").is_number_integer(),"price must be an integer");
            const auto& price = entry.at("price");
            require(price > 0 && price <= 100000000,"price outside supported range");
            p.price = price.get<std::int32_t>();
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
        products_.reserve(products_.size() + pending.size());
        productOrder_.reserve(productOrder_.size() + pending.size());
        series_.reserve(series_.size() + 1);
        series_.push_back(std::move(series));
        for (auto& product : pending) {
            productOrder_.push_back(Count());
            products_.push_back(std::move(product));
        }
        std::sort(series_.begin(), series_.end(), [](const Series& left, const Series& right) {
            if (left.presentation.displayOrder != right.presentation.displayOrder)
                return left.presentation.displayOrder < right.presentation.displayOrder;
            return left.id < right.id;
        });
        std::sort(productOrder_.begin(), productOrder_.end(), [this](int a, int b) {
            const auto& left = products_[a];
            const auto& right = products_[b];
            if (left.presentation.displayOrder != right.presentation.displayOrder)
                return left.presentation.displayOrder < right.presentation.displayOrder;
            return left.key < right.key;
        });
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
            constexpr std::size_t maxBytes = 256 * 1024;
            std::ifstream stream(path, std::ios::binary);
            require(static_cast<bool>(stream), "cannot open manifest");
            std::string input(maxBytes + 1, '\0');
            stream.read(input.data(), static_cast<std::streamsize>(input.size()));
            require(stream.eof() && !stream.bad() && stream.gcount() > 0,
                    "manifest unreadable or larger than 256 KiB");
            input.resize(static_cast<std::size_t>(stream.gcount()));
            auto m = json::parse(input, [](int depth, json::parse_event_t, json&) {
                require(depth <= 32, "manifest nested too deeply");
                return true;
            });
            std::string error;
            if(!Register(m,error)) errors.push_back(path.filename().string()+": "+error);
        } catch(const std::exception& e) { errors.push_back(path.filename().string()+": "+e.what()); }
    }
    return errors;
}
const Product* Catalogue::At(int i) const { return i>=0&&static_cast<std::size_t>(i)<products_.size()?&products_[i]:nullptr; }
const Series* Catalogue::GetSeries(const std::string& id) const {
    const auto found = std::find_if(series_.begin(), series_.end(), [&](const Series& series) {
        return series.id == id;
    });
    return found == series_.end() ? nullptr : &*found;
}
const Series* Catalogue::SeriesAt(int position) const {
    return position >= 0 && position < SeriesCount() ? &series_[position] : nullptr;
}
int Catalogue::SeriesCount() const { return static_cast<int>(series_.size()); }
int Catalogue::ProductIndex(int position) const {
    return position >= 0 && position < Count() ? productOrder_[position] : -1;
}
std::vector<std::string> Catalogue::List(const std::string& series, const std::string& category) const {
    std::vector<std::string> keys;
    for (const int index : productOrder_) {
        const auto& product = products_[index];
        if ((series.empty() || product.series == series) &&
            (category.empty() || product.category == category)) keys.push_back(product.key);
    }
    return keys;
}
int Catalogue::Count() const { return static_cast<int>(products_.size()); }
int Catalogue::AvailableCount() const { return static_cast<int>(std::count_if(products_.begin(),products_.end(),[](const Product& p){return p.available;})); }
std::string Catalogue::Find(const std::string& record) const {
    for(const auto& p:products_) if(p.available&&std::find(p.records.begin(),p.records.end(),record)!=p.records.end()) return p.key;
    return {};
}
bool Catalogue::Validate(int index,bool available) {
    if(!At(index)) return false;
    products_[index].available=available && products_[index].unavailableReason.empty();
    return true;
}
void Catalogue::ResetAvailability() { for(auto& p:products_) p.available=false; }
}
