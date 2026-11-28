# Series registration API v1

Install one JSON manifest per series in `red4ext/plugins/KOV/series/`. The file is read on game launch. Core does not execute scripts from manifests.

```json
{
  "id": "kov.aegis",
  "name": "KOV Aegis",
  "version": "0.1.0",
  "apiVersion": 1,
  "minimumCoreVersion": "0.1.0",
  "products": [
    {
      "id": "AG-05",
      "category": "Skeleton",
      "price": 45000,
      "iconic": false,
      "records": {
        "5": "Items.KOV_Aegis_Frame",
        "5+": "Items.KOV_Aegis_FramePlus",
        "5++": "Items.KOV_Aegis_FramePlusPlus"
      }
    }
  ]
}
```

Illustrative only; not included in the Core package. The series owns the actual TweakDB records, native upgrade recipes/quality progression, assets and effects. The same record may represent multiple qualities when vanilla upgrade mechanics support it. A record cannot belong to two distinct products. Product keys remain stable across quality changes (e.g. kov.aegis/AG-05). All three record references must resolve before a product is available. Resolution is not proof that native ripperdoc upgrades work: each series must validate them in game.

Categories: FrontalCortex, OperatingSystem, Arms, Face, Skeleton, Hands, NervousSystem, CirculatorySystem, IntegumentarySystem, Legs.

Core rejects incompatible API/minimum versions, duplicate IDs and cross-product record collisions, invalid prices and missing fields. Registration of a manifest is all-or-nothing. Discovery is bounded and sorted.

REDscript read API: KOV_ProductCount, KOV_AvailableCount, KOV_ProductAvailable, KOV_ProductRecord(index, tier) (tier index 0/1/2), KOV_ProductField(index, field) (key, series, seriesName, code, category), KOV_ProductPrice, KOV_ProductIconic and KOV_FindProduct(record). Only validated products should appear in commerce. Internal session validation functions are not an extension interface.
