// Native functions registered by KOV.dll. Install both together.
native func KOV_Version() -> String;
native func KOV_ProductCount() -> Int32;
native func KOV_AvailableCount() -> Int32;
native func KOV_ProductRecord(index: Int32, tier: Int32) -> String;
native func KOV_ProductField(index: Int32, field: String) -> String;
native func KOV_SeriesField(id: String, field: String) -> String;
native func KOV_ProductPrice(index: Int32) -> Int32;
native func KOV_ProductIconic(index: Int32) -> Bool;
native func KOV_ProductAvailable(index: Int32) -> Bool;
native func KOV_FindProduct(record: String) -> String;
native func KOV_ResetCatalogue() -> Bool;
native func KOV_ValidateProduct(index: Int32, valid: Bool) -> Bool;
native func KOV_ReportCatalogue() -> Bool;
native func KOV_ReportOrderStore(ready: Bool, count: Int32) -> Bool;
