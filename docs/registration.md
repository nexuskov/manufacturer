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

Built-in category examples: FrontalCortex, OperatingSystem, Arms, Face, Skeleton, Hands, NervousSystem, CirculatorySystem, IntegumentarySystem, Legs.

Core rejects incompatible API/minimum versions, duplicate IDs and cross-product record collisions, invalid prices and missing fields. Registration of a manifest is all-or-nothing. Discovery is bounded and sorted.

REDscript read API: KOV_ProductCount, KOV_AvailableCount, KOV_ProductAvailable, KOV_ProductRecord(index, tier) (tier index 0/1/2), KOV_ProductField(index, field) (key, series, seriesName, code, category), KOV_ProductPrice, KOV_ProductIconic and KOV_FindProduct(record). Only validated products should appear in commerce. Internal session validation functions are not an extension interface.

## Optional metadata and requirements

The [JSON schema](series-manifest-v1.schema.json) describes compatible input. Runtime validation additionally checks versions, collisions, byte limits and installed records. Files must be at most 256 KiB. Discovery limits are 128 manifests, 256 products per manifest and 4096 total products.

Series and products may provide `description`, `nameLocKey`, `descriptionLocKey`, `artwork` and `displayOrder`. Series may supply `branding`. Products may supply `name` and `flagship`. Product names default to the product ID. Other presentation strings default to empty, order defaults to zero and flagship defaults to false. Localization and artwork fields are data for a future renderer. Unknown presentation fields are ignored. Categories accept generic token identifiers, including the built-in examples above.

Declare requirements only in the defined arrays of identifiers. A nonempty series `requiredCapabilities` array currently rejects that series. Nonempty product `requiredCapabilities`, `requiredGameContent`, `availabilityRequirements` or `purchaseRestrictions` arrays keep that product unavailable until Core supports those requirements. Other products remain usable after record validation. Changing the meaning of the required manifest contract requires a new API version.

`KOV_ProductField` additionally exposes `name`, `description`, `nameLocKey`, `descriptionLocKey`, `artwork`, `flagship` (string boolean) and `unavailableReason` (unsupported requirements). `KOV_SeriesField(id, field)` exposes series `name`, `description`, `nameLocKey`, `descriptionLocKey`, `artwork`, `branding` and `version`. Keep saved references as stable keys and treat enumeration indexes as temporary.

### Storefront presentation

The storefront reads the optional series and product `artwork` as a TweakDB `UIIcon.*` record. Supply your own icon record or reference an existing one. Empty or unresolved artwork falls back to the vanilla cyberware silhouette. Series `branding` appears on the series page. Product descriptions can include specifications and cover multiple detail pages. Localized display names and descriptions fall back to their manifest strings. The storefront uses the existing quality record mappings, availability checks and price.
