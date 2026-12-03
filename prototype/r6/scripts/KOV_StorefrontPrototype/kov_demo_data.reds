module KOV.StorefrontPrototype

public class PreviewSeries {
  public let id: String;
  public let label: String;
  public let tag: String;
  public let description: String;
  public let accent: HDRColor;
  public let iconAtlas: ResRef;
  public let iconPart: CName;
  public let statLabels: array<String>;
  public let products: array<ref<PreviewProduct>>;

  public static func Make(id: String, label: String, tag: String, description: String, accent: HDRColor,
      statLabels: array<String>) -> ref<PreviewSeries> {
    let series = new PreviewSeries();
    series.id = id;
    series.label = label;
    series.tag = tag;
    series.description = description;
    series.accent = accent;
    series.iconAtlas = PreviewInk.ArtworkAtlas();
    series.iconPart = StringToName("series_" + id);
    series.statLabels = statLabels;
    return series;
  }

  public func Add(product: ref<PreviewProduct>) -> Void {
    ArrayPush(this.products, product);
  }
}

public class PreviewProduct {
  public let name: String;
  public let sku: String;
  public let description: String;
  public let price: Int32;
  public let was: Int32;
  public let capacity: Int32;
  public let stats: array<Int32>;
  public let artAtlas: ResRef;
  public let artPart: CName;
  public let series: wref<PreviewSeries>;

  public static func Make(series: ref<PreviewSeries>, name: String, sku: String, desc: String,
      price: Int32, was: Int32, capacity: Int32, stats: array<Int32>) -> ref<PreviewProduct> {
    let product = new PreviewProduct();
    product.series = series;
    product.name = name;
    product.sku = sku;
    product.description = desc;
    product.price = price;
    product.was = was;
    product.capacity = capacity;
    product.stats = stats;
    product.artAtlas = PreviewInk.ArtworkAtlas();
    product.artPart = StringToName(sku);
    return product;
  }
}

public class PreviewDelivery {
  public let label: String;
  public let eta: String;
  public let fee: Int32;
  public let stages: Int32;

  public static func Make(label: String, eta: String, fee: Int32, stages: Int32) -> ref<PreviewDelivery> {
    let option = new PreviewDelivery();
    option.label = label;
    option.eta = eta;
    option.fee = fee;
    option.stages = stages;
    return option;
  }
}

public class PreviewOrder {
  public let id: Int32;
  public let product: ref<PreviewProduct>;
  public let delivery: ref<PreviewDelivery>;
  public let total: Int32;
  public let stage: Int32;
}

// These values belong to the browser preview instance and have no save binding.
public class PreviewDemo {
  public let series: array<ref<PreviewSeries>>;
  public let all: ref<PreviewSeries>;
  public let products: array<ref<PreviewProduct>>;
  public let options: array<ref<PreviewDelivery>>;
  public let orders: array<ref<PreviewOrder>>;
  public let balance: Int32;
  private let nextOrder: Int32;

  public func Init() -> Void {
    this.balance = 332357;
    this.nextOrder = 1001;
    this.all = PreviewSeries.Make("ALL", "ALL CYBERWARE", "Every product",
      "Explore every piece of KOV cyberware.", PreviewStyle.White(), []);
    this.AddSeries();
    for series in this.series {
      for product in series.products {
        ArrayPush(this.products, product);
      };
    };
    this.options = [
      PreviewDelivery.Make("H10 Megablock · Priority drone", "About 1 hour", 600, 3),
      PreviewDelivery.Make("H10 Megablock · Express courier", "About 6 hours", 150, 2),
      PreviewDelivery.Make("H10 Megablock · Depot pickup", "Ready tomorrow", 0, 1)
    ];
  }

  public func Place(product: ref<PreviewProduct>, option: ref<PreviewDelivery>) -> ref<PreviewOrder> {
    if !IsDefined(product) || !IsDefined(option) { return null; };
    let total = product.price + option.fee;
    if total > this.balance { return null; };
    let order = new PreviewOrder();
    order.id = this.nextOrder;
    order.product = product;
    order.delivery = option;
    order.total = total;
    order.stage = option.stages;
    this.nextOrder += 1;
    this.balance -= total;
    ArrayInsert(this.orders, 0, order);
    return order;
  }

  public func FindOrder(id: Int32) -> ref<PreviewOrder> {
    for order in this.orders {
      if order.id == id { return order; };
    };
    return null;
  }

  public func Collect(id: Int32) -> Bool {
    let order = this.FindOrder(id);
    return IsDefined(order) && order.stage == 4 && ArrayRemove(this.orders, order);
  }

  private func AddSeries() -> Void {
    let aegis = PreviewSeries.Make("AEGIS", "AEGIS", "Defense",
      "Armor and damage mitigation. Built to keep you standing.", HDRColor(0.9608, 0.6196, 0.0431, 1.0), ["Armor", "Shock absorb", "Durability"]);
    aegis.Add(PreviewProduct.Make(aegis, "Bulwark Dermal Weave", "AG-101",
      "Subdermal plating that spreads impact across the whole frame.", 34500, 69000, 12, [88, 64, 72]));
    aegis.Add(PreviewProduct.Make(aegis, "Ablative Lattice", "AG-114",
      "Sacrificial mesh that burns away so your organs do not.", 21800, 0, 8, [72, 80, 55]));
    aegis.Add(PreviewProduct.Make(aegis, "Kinetic Sink", "AG-130",
      "Stores incoming force and bleeds it off as heat.", 48200, 96400, 16, [91, 70, 84]));
    ArrayPush(this.series, aegis);
    let vanguard = PreviewSeries.Make("VANGUARD", "VANGUARD", "Offense",
      "Force output and weapon handling for people who start fights.", HDRColor(0.2314, 0.5098, 0.9647, 1.0), ["Power", "Response", "Recoil control"]);
    vanguard.Add(PreviewProduct.Make(vanguard, "Ravager Actuators", "VG-201",
      "Reinforced forearm drive. Hits harder than the thing you are hitting.", 39500, 79000, 14, [90, 66, 60]));
    vanguard.Add(PreviewProduct.Make(vanguard, "Breach Servo", "VG-215",
      "Door, wall, jaw. Short burst torque on demand.", 27600, 0, 10, [78, 74, 58]));
    vanguard.Add(PreviewProduct.Make(vanguard, "Overclock Tendons", "VG-233",
      "Faster draw, faster swing, faster regret.", 52800, 0, 15, [70, 95, 82]));
    ArrayPush(this.series, vanguard);
    let spectre = PreviewSeries.Make("SPECTRE", "SPECTRE", "Stealth",
      "Signature suppression. Be somewhere without being seen there.", HDRColor(0.5451, 0.3608, 0.9647, 1.0), ["Concealment", "Noise damping", "Heat mask"]);
    spectre.Add(PreviewProduct.Make(spectre, "Veil Cloak Mesh", "SP-301",
      "Bends light and thermal signature across most scanners.", 58900, 117800, 18, [92, 60, 88]));
    spectre.Add(PreviewProduct.Make(spectre, "Silent Step", "SP-312",
      "Gait dampers that make you a rumor in the hallway.", 19900, 0, 6, [60, 94, 50]));
    spectre.Add(PreviewProduct.Make(spectre, "Ghostline Optics", "SP-327",
      "Low-glow vision that does not flag you to cameras.", 33100, 0, 9, [68, 70, 90]));
    ArrayPush(this.series, spectre);
    let synapse = PreviewSeries.Make("SYNAPSE", "SYNAPSE", "Neural",
      "Processing, memory and signal. Think faster than the room.", HDRColor(0.0627, 0.7255, 0.5059, 1.0), ["Processing", "Memory", "Signal range"]);
    synapse.Add(PreviewProduct.Make(synapse, "Cortex Splice", "SY-401",
      "Parallel thought threads. Two decisions at once, one headache.", 44700, 89400, 13, [86, 78, 52]));
    synapse.Add(PreviewProduct.Make(synapse, "Thread Cache", "SY-418",
      "Short-term memory expansion with instant recall.", 23400, 0, 7, [58, 92, 46]));
    synapse.Add(PreviewProduct.Make(synapse, "Lattice Link", "SY-429",
      "Wide-band relay that keeps your quickhacks in range.", 37900, 0, 11, [74, 66, 94]));
    ArrayPush(this.series, synapse);
  }
}
