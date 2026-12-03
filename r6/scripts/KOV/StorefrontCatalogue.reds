module KOV.Core

public class KOVStorefrontSeries {
  public let id: String;
  public let name: String;
  public let branding: String;
  public let description: String;
  public let artwork: String;
  public let accent: HDRColor;

  public static func Read(id: String) -> ref<KOVStorefrontSeries> {
    let series = new KOVStorefrontSeries();
    series.id = id;
    series.name = KOVStorefrontCatalogue.Localized(KOV_SeriesField(id, "nameLocKey"), KOV_SeriesField(id, "name"));
    series.branding = KOVStorefrontCatalogue.Localized(KOV_SeriesField(id, "brandingLocKey"), KOV_SeriesField(id, "branding"));
    series.description = KOVStorefrontCatalogue.Localized(KOV_SeriesField(id, "descriptionLocKey"), KOV_SeriesField(id, "description"));
    series.artwork = KOV_SeriesField(id, "artwork");
    let color = KOV_SeriesAccent(id);
    series.accent = color < 0 ? KOVStorefrontStyle.White() : HDRColor(
      Cast<Float>(color / 65536) / 255.0, Cast<Float>(color / 256 % 256) / 255.0, Cast<Float>(color % 256) / 255.0, 1.0);
    return series;
  }
}

public struct KOVStorefrontProduct {
  public let index: Int32;
  public let series: String;
  public let category: String;
  public let flagship: Bool;
}

public class KOVStorefrontCatalogue {
  public let series: array<ref<KOVStorefrontSeries>>;
  public let products: array<KOVStorefrontProduct>;

  public func Load() -> Void {
    let i = 0;
    let count = KOV_SeriesCount();
    while i < count {
      ArrayPush(this.series, KOVStorefrontSeries.Read(KOV_SeriesId(i)));
      i += 1;
    };
    i = 0;
    count = KOV_ProductCount();
    while i < count {
      let product: KOVStorefrontProduct;
      product.index = KOV_ProductIndex(i);
      product.series = KOV_ProductField(product.index, "series");
      product.category = KOV_ProductField(product.index, "category");
      product.flagship = Equals(KOV_ProductField(product.index, "flagship"), "true");
      ArrayPush(this.products, product);
      i += 1;
    };
  }

  public func FindSeries(id: String) -> ref<KOVStorefrontSeries> {
    for series in this.series {
      if Equals(series.id, id) { return series; };
    };
    return null;
  }

  public func Filter(series: String, flagship: Bool, category: String) -> array<Int32> {
    let indices: array<Int32>;
    for product in this.products {
      if (Equals(series, "") || Equals(series, product.series)) && (!flagship || product.flagship)
          && (Equals(category, "") || Equals(category, product.category)) {
        ArrayPush(indices, product.index);
      };
    };
    return indices;
  }

  public func Categories(series: String, flagship: Bool) -> array<String> {
    let categories: array<String> = [""];
    let seen = new inkStringMap();
    for product in this.products {
      if (Equals(series, "") || Equals(series, product.series)) && (!flagship || product.flagship)
          && !seen.KeyExist(product.category) {
        seen.Insert(product.category, 1u);
        ArrayPush(categories, product.category);
      };
    };
    return categories;
  }

  public static func Localized(key: String, fallback: String) -> String {
    if Equals(key, "") { return fallback; };
    let value = GetLocalizedText(key);
    return Equals(value, "") || Equals(value, key) ? fallback : value;
  }

  public static func Title(index: Int32) -> String {
    return KOVStorefrontCatalogue.Localized(KOV_ProductField(index, "nameLocKey"), KOV_ProductField(index, "name"));
  }

  public static func Category(id: String) -> String {
    if Equals(id, "") { return KOVStorefrontCatalogue.Localized("Mod-KOV-Category-All", "All categories"); };
    return KOVStorefrontCatalogue.Localized("Mod-KOV-Category-" + id, id);
  }

  public static func Quality(iconic: Bool, tier: Int32) -> String {
    let name = iconic ? "Iconic" : "Legendary";
    let key = tier == 0 ? "" : (tier == 1 ? "Plus" : "PlusPlus");
    let suffix = tier == 0 ? "" : (tier == 1 ? "+" : "++");
    return KOVStorefrontCatalogue.Localized("Mod-KOV-Quality-" + name + key, name + suffix);
  }
}
