#include "catalogue.hpp"
#include <cstdlib>
#include <iostream>
#include <fstream>
#define CHECK(x) do { if(!(x)) { std::cerr << "Failed: " << #x << " line " << __LINE__ << '\n'; return 1; } } while(false)
int main() {
    using nlohmann::json;
    auto m=json::parse(R"({"id":"kov.aegis","name":"Aegis","version":"1.0.0","apiVersion":1,"minimumCoreVersion":"0.1.0","products":[{"id":"AG-05","category":"Skeleton","iconic":false,"price":45000,"records":{"5":"Items.KOV_Frame","5+":"Items.KOV_FramePlus","5++":"Items.KOV_FramePlusPlus"}}]})");
    kov::Catalogue c; std::string e;
    CHECK(c.Count()==0); CHECK(c.At(-1)==nullptr); CHECK(c.Register(m,e)); CHECK(c.Count()==1);
    CHECK(c.AvailableCount()==0); CHECK(c.Find("Items.KOV_Frame").empty());
    CHECK(c.Validate(0,true)); CHECK(c.AvailableCount()==1);
    CHECK(c.Find("Items.KOV_Frame")=="kov.aegis/AG-05");
    CHECK(c.Find("Items.KOV_FramePlus")=="kov.aegis/AG-05");
    CHECK(c.Find("Items.KOV_FramePlusPlus")=="kov.aegis/AG-05");
    CHECK(!c.Register(m,e)); CHECK(c.Count()==1);
    auto bad=m; bad["id"]="kov.other"; CHECK(!c.Register(bad,e));
    bad["products"][0]["records"]={{"5","Items.Other"},{"5+","Items.Other"},{"5++","Items.Other"}};
    bad["minimumCoreVersion"]="1.0.0"; CHECK(!c.Register(bad,e));
    bad["minimumCoreVersion"]="0.1.0"; bad["products"][0]["price"]=-1; CHECK(!c.Register(bad,e));
    bad["products"][0]["price"]=500; bad["products"][0]["iconic"]=true;
    auto duplicate=bad["products"][0]; bad["products"].push_back(duplicate);
    CHECK(!c.Register(bad,e)); CHECK(c.Count()==1);
    bad["products"].erase(1); CHECK(c.Register(bad,e)); CHECK(c.Count()==2);
    CHECK(c.At(1)->iconic); CHECK(c.Validate(1,true)); CHECK(c.Find("Items.Other")=="kov.other/AG-05");
    CHECK(!c.Validate(99,true)); c.ResetAvailability(); CHECK(c.AvailableCount()==0);
    auto future = m;
    future["id"] = "kov.future";
    future["branding"] = "Future Works";
    future["requiredCapabilities"] = {"unrecognized"};
    CHECK(!c.Register(future, e));
    CHECK(c.GetSeries("kov.future") == nullptr);
    future.erase("requiredCapabilities");
    auto& products = future["products"];
    products[0]["category"] = "FutureSlot";
    products[0]["records"] = {{"5", "Items.Future"}, {"5+", "Items.Future"}, {"5++", "Items.Future"}};
    products[0]["name"] = "Prototype";
    products[0]["flagship"] = true;
    products[0]["displayOrder"] = 10u;
    products[0]["unknownPresentationField"] = "ignored";
    auto restricted = products[0];
    restricted["id"] = "restricted";
    restricted.erase("name");
    restricted["displayOrder"] = -1;
    restricted["requiredGameContent"] = {"unrecognized"};
    restricted["records"] = {{"5", "Items.Restricted"}, {"5+", "Items.Restricted"}, {"5++", "Items.Restricted"}};
    products.push_back(restricted);
    products[0]["price"] = UINT64_MAX;
    CHECK(!c.Register(future, e));
    CHECK(c.Count() == 2);
    products[0]["price"] = 42;
    CHECK(c.Register(future, e));
    CHECK(c.GetSeries("kov.future")->branding == "Future Works");
    CHECK(c.At(2)->flagship);
    CHECK(c.At(2)->presentation.name == "Prototype");
    CHECK(c.At(2)->presentation.displayOrder == 10);
    CHECK(c.At(3)->presentation.name == "restricted");
    const std::vector<std::string> ordered{"kov.future/restricted", "kov.future/AG-05"};
    CHECK(c.List("kov.future", "FutureSlot") == ordered);
    CHECK(c.List("kov.future", "Arms").empty());
    CHECK(c.Validate(2, true));
    CHECK(c.Validate(3, true));
    CHECK(c.At(2)->available);
    CHECK(!c.At(3)->available);
    CHECK(c.Find("Items.Restricted").empty());
    CHECK(c.Validate(2, false));
    CHECK(c.Find("Items.Future").empty());
    return 0;
}
