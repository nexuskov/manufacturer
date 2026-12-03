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

Series and products may provide `description`, `nameLocKey`, `descriptionLocKey`, `artwork` and `displayOrder`. Series may also supply `branding`, `brandingLocKey` and `accentColor`. Products may supply `name` and `flagship`. Product names default to the product ID. Other presentation strings default to empty, order defaults to zero and flagship defaults to false. A manifest can declare a series with an empty `products` array. Existing nonempty manifests need no changes. Categories accept generic token identifiers, including the built-in examples above.

Declare requirements only in the defined arrays of identifiers. A nonempty series `requiredCapabilities` array currently rejects that series. Nonempty product `requiredCapabilities`, `requiredGameContent`, `availabilityRequirements` or `purchaseRestrictions` arrays keep that product unavailable until Core supports those requirements. Other products remain usable after record validation. Changing the meaning of the required manifest contract requires a new API version.

`KOV_ProductField` additionally exposes `name`, `description`, `nameLocKey`, `descriptionLocKey`, `artwork`, `flagship` (string boolean) and `unavailableReason` (unsupported requirements). `KOV_SeriesField(id, field)` exposes series `name`, `description`, `nameLocKey`, `descriptionLocKey`, `artwork`, `branding`, `brandingLocKey` and `version`. Enumerate the sorted directory with `KOV_SeriesCount()` and `KOV_SeriesId(position)`. Use `KOV_ProductIndex(position)` to map a sorted position to the original product index. Invalid positions return an empty series ID or `-1` for a product index. `KOV_SeriesAccent(id)` returns a packed RGB value, with `-1` selecting the default accent. Store stable series IDs and product keys in saved references.

### Storefront presentation

- Set `accentColor` to a hex color such as `#367AC4`. The storefront uses it for the selected series, the card accent and artwork panel. Older manifests or invalid colors use a neutral accent.
- The storefront resolves `nameLocKey`, `descriptionLocKey` and `brandingLocKey` through game localization and falls back to the corresponding manifest text. Category labels may use `Mod-KOV-Category-<category>`, with the category identifier as fallback. Supply localization in the series installation.
- Supply optional `artwork` as a TweakDB `UIIcon.*` record with a valid atlas path and texture part. The series icon appears in the rail. A product without a valid icon record can use its series icon. An unresolved texture uses the vanilla placeholder.
- Lower `displayOrder` values appear first. Ties use the series ID or stable product key, so load order does not affect the display. `flagship: true` adds a card badge and includes the product in the Flagships view.
- The detail page exposes all three existing record positions as Legendary, Legendary+ and Legendary++, or Iconic, Iconic+ and Iconic++ when the manifest sets `iconic: true`. The optional quality localization keys are `Mod-KOV-Quality-Legendary`, `Mod-KOV-Quality-Iconic`, and the corresponding keys ending in `Plus` and `PlusPlus`. These choices use the existing registry price and quote contract. Unavailable products remain browsable and show a reason on their detail page.

After installing or removing a series, restart the game for automatic manifest discovery. Open the Core storefront from the native NETdir directory. An earlier standalone storefront preview can be uninstalled using its own README to remove its separate directory entry.
