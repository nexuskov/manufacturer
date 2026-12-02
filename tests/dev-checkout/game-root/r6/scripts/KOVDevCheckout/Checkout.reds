module KOV.DevCheckout

// Development-only save data. These receipts cannot be redeemed for game items.
public class KOVDevParcel {
  private persistent let product: CName;
  private persistent let record: TweakDBID;
  private persistent let cost: Int32;
  private persistent let readyAt: Int64;
  private persistent let collected: Bool;

  public static func Create(key: String, item: String, price: Int32, due: Int64) -> ref<KOVDevParcel> {
    let parcel = new KOVDevParcel();
    parcel.product = StringToName(key);
    parcel.record = TDBID.Create(item);
    parcel.cost = price;
    parcel.readyAt = due;
    return parcel;
  }

  public final func Price() -> Int32 {
    return this.cost;
  }

  public final func Label() -> String {
    return NameToString(this.product);
  }

  public final func Valid() -> Bool {
    return this.cost > 0 && this.cost <= 500 && this.readyAt > 0l
      && NotEquals(this.product, n"None") && TDBID.IsValid(this.record);
  }

  // 0 is in transit, 1 is ready, 2 is collected.
  public final func Status(now: Int64) -> Int32 {
    if this.collected { return 2; };
    if now >= this.readyAt { return 1; };
    return 0;
  }

  public final func Collect(now: Int64) -> Bool {
    if this.Status(now) != 1 { return false; };
    this.collected = true;
    return true;
  }
}

public class KOVDevCheckoutSystem extends ScriptableSystem {
  private persistent let parcels: array<ref<KOVDevParcel>>;
  private let attached: Bool;
  private let quoteKey: String;
  private let quoteRecord: String;
  private let quotePrice: Int32;
  private let quoteTier: Int32;

  private func OnPlayerAttach(request: ref<PlayerAttachRequest>) {
    this.ClearQuote();
    this.attached = true;
    this.attached = this.Credits() >= 0;
  }

  public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
    this.attached = false;
    this.ClearQuote();
  }

  public func OnDetach() -> Void {
    this.attached = false;
    this.ClearQuote();
  }

  public final func Credits() -> Int32 {
    if !this.attached || ArraySize(this.parcels) > 500 { return -1; };
    let balance: Int32 = 500;
    for parcel in this.parcels {
      if !IsDefined(parcel) || !parcel.Valid() { return -1; };
      balance -= parcel.Price();
      if balance < 0 { return -1; };
    };
    return balance;
  }

  public final func ProductCount() -> Int32 {
    return this.attached ? KOV_ProductCount() : 0;
  }

  public final func ProductKey(index: Int32) -> String {
    if !this.attached || !KOV_ProductAvailable(index) { return ""; };
    return KOV_ProductField(index, "key");
  }

  public final func ProductName(index: Int32) -> String {
    return KOV_ProductField(index, "name");
  }

  public final func PrepareQuote(key: String, tier: Int32) -> Int32 {
    this.ClearQuote();
    if !this.attached || Equals(key, "") || tier < 0 || tier > 2 { return 0; };
    let index = this.Find(key);
    if index < 0 { return 0; };
    let record = KOV_ProductRecord(index, tier);
    let price = KOV_ProductPrice(index);
    if price <= 0 || Equals(record, "") { return 0; };
    this.quoteKey = key;
    this.quoteRecord = record;
    this.quotePrice = price;
    this.quoteTier = tier;
    return price;
  }

  public final func QuotedPrice() -> Int32 {
    return this.quotePrice;
  }

  public final func ClearQuote() -> Void {
    this.quoteKey = "";
    this.quoteRecord = "";
    this.quotePrice = 0;
    this.quoteTier = 0;
  }

  public final func Checkout() -> Bool {
    if !this.attached || this.quotePrice <= 0 { return false; };
    let key = this.quoteKey;
    let record = this.quoteRecord;
    let price = this.quotePrice;
    let tier = this.quoteTier;
    this.ClearQuote();

    let index = this.Find(key);
    let now = this.Now();
    if index < 0 || now < 0l || price > this.Credits() || price != KOV_ProductPrice(index)
      || NotEquals(record, KOV_ProductRecord(index, tier)) {
      return false;
    };
    if !IsDefined(TweakDBInterface.GetItemRecord(TDBID.Create(record))) { return false; };
    ArrayPush(this.parcels, KOVDevParcel.Create(key, record, price, now + 60l));
    return true;
  }

  public final func ParcelCount() -> Int32 {
    return this.attached ? ArraySize(this.parcels) : 0;
  }

  public final func ParcelLabel(index: Int32) -> String {
    if index < 0 || index >= this.ParcelCount() { return ""; };
    return this.parcels[index].Label();
  }

  public final func ParcelStatus(index: Int32) -> Int32 {
    let now = this.Now();
    if now < 0l || index < 0 || index >= this.ParcelCount() { return -1; };
    return this.parcels[index].Status(now);
  }

  public final func Collect(index: Int32) -> Bool {
    let now = this.Now();
    if now < 0l || index < 0 || index >= this.ParcelCount() { return false; };
    return this.parcels[index].Collect(now);
  }

  private final func Find(key: String) -> Int32 {
    let index: Int32 = 0;
    while index < KOV_ProductCount() {
      if KOV_ProductAvailable(index) && Equals(key, KOV_ProductField(index, "key")) {
        return index;
      };
      index += 1;
    };
    return -1;
  }

  private final func Now() -> Int64 {
    let clock = GameInstance.GetTimeSystem(this.GetGameInstance());
    if !IsDefined(clock) { return -1l; };
    let seconds = clock.GetGameTimeStamp();
    if seconds < 0.0 || seconds >= 1000000000000.0 { return -1l; };
    return Cast<Int64>(seconds);
  }
}
