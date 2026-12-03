#include "catalogue.hpp"
#include "commerce.hpp"
#include <RED4ext/RED4ext.hpp>
#include <Windows.h>
#include <limits>
#include <mutex>
#include <string>

namespace {
using RED4ext::CString;
using RED4ext::CStackFrame;
using RED4ext::IScriptable;
kov::Catalogue catalogue;
kov::QuoteBook quotes;
std::int64_t activeSession{}, lastSession{};
std::mutex guard;
RED4ext::v1::PluginHandle pluginHandle{};
const RED4ext::v1::Sdk* api{};
void Log(const std::string& text,bool warning=false) {
    if(!api||!api->logger) return;
    if(warning) { if(api->logger->Warn) api->logger->Warn(pluginHandle,text.c_str()); }
    else if(api->logger->Info) api->logger->Info(pluginHandle,text.c_str());
}
std::filesystem::path Directory() {
    HMODULE dll=nullptr;
    if(!GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS|GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
        reinterpret_cast<LPCWSTR>(&Directory),&dll)) return {};
    wchar_t path[32768]{};
    auto n=GetModuleFileNameW(dll,path,32768);
    return n&&n<32768?std::filesystem::path(path).parent_path():std::filesystem::path{};
}
void Version(IScriptable*,CStackFrame* f,CString* out,std::int64_t) { f->code++; if(out)*out=CString(kov::Version); }
void Count(IScriptable*,CStackFrame* f,std::int32_t* out,std::int64_t) { f->code++; std::scoped_lock lock(guard); if(out)*out=catalogue.Count(); }
void AvailableCount(IScriptable*,CStackFrame* f,std::int32_t* out,std::int64_t) { f->code++; std::scoped_lock lock(guard); if(out)*out=catalogue.AvailableCount(); }
void Record(IScriptable*,CStackFrame* f,CString* out,std::int64_t) {
    std::int32_t i=0,tier=0; RED4ext::GetParameter(f,&i); RED4ext::GetParameter(f,&tier); f->code++;
    std::scoped_lock lock(guard); const auto* p=catalogue.At(i);
    if(out)*out=CString(p&&tier>=0&&tier<3?p->records[tier].c_str():"");
}
void Field(IScriptable*,CStackFrame* f,CString* out,std::int64_t) {
    std::int32_t i=0; CString field; RED4ext::GetParameter(f,&i); RED4ext::GetParameter(f,&field); f->code++;
    std::scoped_lock lock(guard); const auto* p=catalogue.At(i); const std::string k=field.c_str(); const char* value="";
    if(p) {
        if(k=="key")value=p->key.c_str(); else if(k=="series")value=p->series.c_str();
        else if(k=="seriesName")value=p->seriesName.c_str(); else if(k=="code")value=p->code.c_str();
        else if(k=="category")value=p->category.c_str();
        else if(k=="name")value=p->presentation.name.c_str();
        else if(k=="description")value=p->presentation.description.c_str();
        else if(k=="nameLocKey")value=p->presentation.nameLocKey.c_str();
        else if(k=="descriptionLocKey")value=p->presentation.descriptionLocKey.c_str();
        else if(k=="artwork")value=p->presentation.artwork.c_str();
        else if(k=="unavailableReason")value=p->unavailableReason.c_str();
        else if(k=="flagship")value=p->flagship?"true":"false";
    }
    if(out)*out=CString(value);
}
void SeriesCount(IScriptable*, CStackFrame* frame, std::int32_t* out, std::int64_t) {
    frame->code++;
    std::scoped_lock lock(guard);
    if (out) *out = catalogue.SeriesCount();
}
void SeriesId(IScriptable*, CStackFrame* frame, CString* out, std::int64_t) {
    std::int32_t position{};
    RED4ext::GetParameter(frame, &position);
    frame->code++;
    std::scoped_lock lock(guard);
    const auto* series = catalogue.SeriesAt(position);
    if (out) *out = CString(series ? series->id.c_str() : "");
}
void SeriesAccent(IScriptable*, CStackFrame* frame, std::int32_t* out, std::int64_t) {
    CString id;
    RED4ext::GetParameter(frame, &id);
    frame->code++;
    std::scoped_lock lock(guard);
    const auto* series = catalogue.GetSeries(id.c_str());
    if (out) *out = series ? series->accentColor : -1;
}
void ProductIndex(IScriptable*, CStackFrame* frame, std::int32_t* out, std::int64_t) {
    std::int32_t position{};
    RED4ext::GetParameter(frame, &position);
    frame->code++;
    std::scoped_lock lock(guard);
    if (out) *out = catalogue.ProductIndex(position);
}
void SeriesField(IScriptable*, CStackFrame* frame, CString* out, std::int64_t) {
    CString id, field;
    RED4ext::GetParameter(frame, &id);
    RED4ext::GetParameter(frame, &field);
    frame->code++;
    std::scoped_lock lock(guard);
    const auto* series = catalogue.GetSeries(id.c_str());
    const std::string key = field.c_str();
    const char* value = "";
    if (series) {
        if (key == "name") value = series->presentation.name.c_str();
        else if (key == "description") value = series->presentation.description.c_str();
        else if (key == "nameLocKey") value = series->presentation.nameLocKey.c_str();
        else if (key == "descriptionLocKey") value = series->presentation.descriptionLocKey.c_str();
        else if (key == "artwork") value = series->presentation.artwork.c_str();
        else if (key == "branding") value = series->branding.c_str();
        else if (key == "brandingLocKey") value = series->brandingLocKey.c_str();
        else if (key == "version") value = series->version.c_str();
    }
    if (out) *out = CString(value);
}
void Price(IScriptable*,CStackFrame* f,std::int32_t* out,std::int64_t) {
    std::int32_t i=0; RED4ext::GetParameter(f,&i); f->code++; std::scoped_lock lock(guard); const auto* p=catalogue.At(i); if(out)*out=p?p->price:0;
}
void Iconic(IScriptable*,CStackFrame* f,bool* out,std::int64_t) {
    std::int32_t i=0; RED4ext::GetParameter(f,&i); f->code++; std::scoped_lock lock(guard); const auto* p=catalogue.At(i); if(out)*out=p&&p->iconic;
}
void Available(IScriptable*,CStackFrame* f,bool* out,std::int64_t) {
    std::int32_t i=0; RED4ext::GetParameter(f,&i); f->code++; std::scoped_lock lock(guard); const auto* p=catalogue.At(i); if(out)*out=p&&p->available;
}
void Find(IScriptable*,CStackFrame* f,CString* out,std::int64_t) {
    CString record; RED4ext::GetParameter(f,&record); f->code++; std::scoped_lock lock(guard); if(out)*out=CString(catalogue.Find(record.c_str()).c_str());
}
void Reset(IScriptable*,CStackFrame* f,bool* out,std::int64_t) {
    f->code++; std::scoped_lock lock(guard); catalogue.ResetAvailability(); if(out)*out=true;
}
void Validate(IScriptable*,CStackFrame* f,bool* out,std::int64_t) {
    std::int32_t i=0; bool valid=false; RED4ext::GetParameter(f,&i); RED4ext::GetParameter(f,&valid); f->code++;
    std::scoped_lock lock(guard); bool ok=catalogue.Validate(i,valid);
    if (ok) {
        const auto& product = *catalogue.At(i);
        if (!product.unavailableReason.empty()) {
            Log("KOV_CAPABILITY_MISSING " + product.key + ": " + product.unavailableReason, true);
        } else if (!valid) {
            Log("KOV_PRODUCT_UNAVAILABLE " + product.key + ": missing item record", true);
        }
    }
    if(out)*out=ok;
}
void Report(IScriptable*,CStackFrame* f,bool* out,std::int64_t) {
    f->code++; std::scoped_lock lock(guard); Log("KOV catalogue ready: "+std::to_string(catalogue.AvailableCount())+"/"+std::to_string(catalogue.Count())+" products resolved"); if(out)*out=true;
}
void ReportOrderStore(IScriptable*, CStackFrame* frame, bool* out, std::int64_t) {
    bool ready = false;
    std::int32_t count = 0;
    RED4ext::GetParameter(frame, &ready);
    RED4ext::GetParameter(frame, &count);
    frame->code++;
    if (ready) {
        Log("KOV order store ready: " + std::to_string(count) + " orders");
    } else {
        Log("KOV_RECOVERY_REQUIRED order storage schema or data could not be validated", true);
    }
    if (out) *out = ready;
}
void OpenCommerce(IScriptable*, CStackFrame* frame, std::int64_t* out, std::int64_t) {
    frame->code++;
    std::scoped_lock lock(guard);
    if (!out) return;
    *out = 0;
    if (lastSession == std::numeric_limits<std::int64_t>::max()) return;
    ++lastSession;
    if (quotes.Attach(lastSession)) *out = activeSession = lastSession;
}
void IsCommerceActive(IScriptable*, CStackFrame* frame, bool* out, std::int64_t) {
    std::int64_t session{};
    RED4ext::GetParameter(frame, &session);
    frame->code++;
    std::scoped_lock lock(guard);
    if (out) *out = session > 0 && session == activeSession;
}
void CloseCommerce(IScriptable*, CStackFrame* frame, bool* out, std::int64_t) {
    std::int64_t session{};
    RED4ext::GetParameter(frame, &session);
    frame->code++;
    std::scoped_lock lock(guard);
    const bool current = session > 0 && session == activeSession;
    if (current) {
        quotes.Detach();
        activeSession = 0;
    }
    if (out) *out = current;
}
void IssueQuote(IScriptable*, CStackFrame* frame, std::int64_t* out, std::int64_t) {
    std::int64_t session{};
    CString key;
    std::int32_t tier{};
    RED4ext::GetParameter(frame, &session);
    RED4ext::GetParameter(frame, &key);
    RED4ext::GetParameter(frame, &tier);
    frame->code++;
    std::scoped_lock lock(guard);
    if (out) *out = session > 0 && session == activeSession
        ? static_cast<std::int64_t>(quotes.Issue(catalogue, key.c_str(), tier).id) : 0;
}
void QuotePrice(IScriptable*, CStackFrame* frame, std::int32_t* out, std::int64_t) {
    std::int64_t session{}, id{};
    RED4ext::GetParameter(frame, &session);
    RED4ext::GetParameter(frame, &id);
    frame->code++;
    std::scoped_lock lock(guard);
    if (out) *out = quotes.Price(session, id);
}
void DiscardQuote(IScriptable*, CStackFrame* frame, bool* out, std::int64_t) {
    std::int64_t session{}, id{};
    RED4ext::GetParameter(frame, &session);
    RED4ext::GetParameter(frame, &id);
    frame->code++;
    std::scoped_lock lock(guard);
    const bool discarded = quotes.Discard(session, id);
    if (out) *out = discarded;
}
void ConsumeQuote(IScriptable*, CStackFrame* frame, CString* out, std::int64_t) {
    std::int64_t session{}, id{};
    std::int32_t funds{};
    RED4ext::GetParameter(frame, &session);
    RED4ext::GetParameter(frame, &id);
    RED4ext::GetParameter(frame, &funds);
    frame->code++;
    std::scoped_lock lock(guard);
    if (!out) return;
    const auto result = quotes.Consume(catalogue, session, id, funds);
    if (!result.quote) {
        *out = CString("");
        return;
    }
    const auto& quote = *result.quote;
    // Manifest tokens cannot contain the separators used by this private bridge.
    const auto snapshot = quote.key + "|" + quote.record + "|" + std::to_string(quote.quality) +
                          "|" + std::to_string(quote.price) + "|" + (quote.iconic ? "1" : "0");
    *out = CString(snapshot.c_str());
}
void Transition(IScriptable*, CStackFrame* frame, std::int64_t* out, std::int64_t) {
    std::int64_t packed{}, attempt{};
    std::int32_t event{};
    RED4ext::GetParameter(frame, &packed);
    RED4ext::GetParameter(frame, &event);
    RED4ext::GetParameter(frame, &attempt);
    frame->code++;
    if (out) *out = kov::AdvancePacked(packed, event, attempt);
}
void ReportCommerceRecovery(IScriptable*, CStackFrame* frame, bool* out, std::int64_t) {
    std::int64_t id{};
    RED4ext::GetParameter(frame, &id);
    frame->code++;
    Log("KOV_RECOVERY_REQUIRED uncertain effect for order " + std::to_string(id), true);
    if (out) *out = true;
}
void LogCommerce(IScriptable*, CStackFrame* frame, bool* out, std::int64_t) {
    std::int64_t id{};
    CString event;
    std::int32_t detail{};
    RED4ext::GetParameter(frame, &id);
    RED4ext::GetParameter(frame, &event);
    RED4ext::GetParameter(frame, &detail);
    frame->code++;
    Log("KOV_COMMERCE event=" + std::string(event.c_str()) + " order=" + std::to_string(id)
        + " detail=" + std::to_string(detail));
    if (out) *out = true;
}
void DevelopmentTransactions(IScriptable*, CStackFrame* frame, bool* out, std::int64_t) {
    frame->code++;
#ifdef KOV_DEVELOPMENT_TRANSACTIONS
    if (out) *out = true;
#else
    if (out) *out = false;
#endif
}
void PlanSms(IScriptable*, CStackFrame* frame, std::int32_t* out, std::int64_t) {
    bool claimed = false, active = false;
    RED4ext::GetParameter(frame, &claimed);
    RED4ext::GetParameter(frame, &active);
    frame->code++;
    if (out) *out = static_cast<std::int32_t>(kov::PlanDeliverySms(claimed, active));
}
void RegisterTypes() {}
void PostRegisterTypes() {
    auto* rtti=RED4ext::CRTTISystem::Get(); if(!rtti)return;
    using Arg=std::pair<const char*,const char*>;
    auto add=[&](const char* name,RED4ext::ScriptingFunction_t<void*> cb,const char* type,std::initializer_list<Arg> args) {
        auto* fn=RED4ext::CGlobalFunction::Create(name,name,cb);
        fn->flags=RED4ext::CBaseFunction::Flags{.isNative=true,.isStatic=true};
        fn->SetReturnType(type);
        for(const auto& [t,n]:args)fn->AddParam(t,n);
        rtti->RegisterFunction(fn);
    };
#define KOV_BIND(name,fn,type,...) add("KOV_" name,reinterpret_cast<RED4ext::ScriptingFunction_t<void*>>(&fn),type,{__VA_ARGS__})
    KOV_BIND("Version",Version,"String");
    KOV_BIND("ProductCount",Count,"Int32");
    KOV_BIND("AvailableCount",AvailableCount,"Int32");
    KOV_BIND("ProductRecord",Record,"String",{"Int32","index"},{"Int32","tier"});
    KOV_BIND("ProductField",Field,"String",{"Int32","index"},{"String","field"});
    KOV_BIND("SeriesCount",SeriesCount,"Int32");
    KOV_BIND("SeriesId",SeriesId,"String",{"Int32","position"});
    KOV_BIND("SeriesAccent",SeriesAccent,"Int32",{"String","id"});
    KOV_BIND("ProductIndex",ProductIndex,"Int32",{"Int32","position"});
    KOV_BIND("SeriesField",SeriesField,"String",{"String","id"},{"String","field"});
    KOV_BIND("ProductPrice",Price,"Int32",{"Int32","index"});
    KOV_BIND("ProductIconic",Iconic,"Bool",{"Int32","index"});
    KOV_BIND("ProductAvailable",Available,"Bool",{"Int32","index"});
    KOV_BIND("FindProduct",Find,"String",{"String","record"});
    KOV_BIND("ResetCatalogue",Reset,"Bool");
    KOV_BIND("ValidateProduct",Validate,"Bool",{"Int32","index"},{"Bool","valid"});
    KOV_BIND("ReportCatalogue",Report,"Bool");
    KOV_BIND("ReportOrderStore",ReportOrderStore,"Bool",{"Bool","ready"},{"Int32","count"});
    KOV_BIND("OpenCommerce", OpenCommerce, "Int64");
    KOV_BIND("IsCommerceActive", IsCommerceActive, "Bool", {"Int64","session"});
    KOV_BIND("CloseCommerce", CloseCommerce, "Bool", {"Int64","session"});
    KOV_BIND("IssueQuote", IssueQuote, "Int64", {"Int64","session"}, {"String","key"}, {"Int32","tier"});
    KOV_BIND("QuotePrice", QuotePrice, "Int32", {"Int64","session"}, {"Int64","id"});
    KOV_BIND("DiscardQuote", DiscardQuote, "Bool", {"Int64","session"}, {"Int64","id"});
    KOV_BIND("ConsumeQuote", ConsumeQuote, "String", {"Int64","session"}, {"Int64","id"}, {"Int32","funds"});
    KOV_BIND("Transition", Transition, "Int64", {"Int64","packed"}, {"Int32","event"}, {"Int64","attempt"});
    KOV_BIND("ReportCommerceRecovery", ReportCommerceRecovery, "Bool", {"Int64","id"});
    KOV_BIND("LogCommerce", LogCommerce, "Bool", {"Int64","id"}, {"String","event"}, {"Int32","detail"});
    KOV_BIND("DevelopmentTransactions", DevelopmentTransactions, "Bool");
    KOV_BIND("PlanDeliverySms", PlanSms, "Int32", {"Bool","claimed"}, {"Bool","active"});
#undef KOV_BIND
}
}
RED4EXT_C_EXPORT bool RED4EXT_CALL Main(RED4ext::v1::PluginHandle handle,RED4ext::v1::EMainReason reason,const RED4ext::v1::Sdk* sdk) {
    if(reason!=RED4ext::v1::EMainReason::Load)return true;
    try {
        pluginHandle=handle; api=sdk;
        auto root=Directory(); if(root.empty())return false;
        Log(std::string("KOV Core ")+kov::Version+" loading (API 1)");
        for(const auto& error:catalogue.Discover(root/L"series")) Log("KOV_REGISTRATION_FAILED " + error, true);
        Log("Discovered "+std::to_string(catalogue.Count())+" products; awaiting game record validation");
        auto* rtti=RED4ext::CRTTISystem::Get(); if(!rtti)return false;
        rtti->AddRegisterCallback(RegisterTypes);
        rtti->AddPostRegisterCallback(PostRegisterTypes);
        return true;
    } catch(const std::exception& e) { Log(e.what(),true); return false; }
}
RED4EXT_C_EXPORT void RED4EXT_CALL Query(RED4ext::v1::PluginInfo* info) {
    info->name=L"KOV Core"; info->author=L"KOV";
    info->version=RED4EXT_V1_SEMVER(0,1,0);
    info->runtime=RED4EXT_V1_RUNTIME_VERSION_LATEST;
    info->sdk=RED4EXT_V1_SDK_VERSION_CURRENT;
}
RED4EXT_C_EXPORT std::uint32_t RED4EXT_CALL Supports() { return RED4EXT_API_VERSION_1; }
