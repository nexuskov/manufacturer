module KOV.Core

enum KOVOrderState {
  PendingPayment = 0,
  Paid = 1,
  Processing = 2,
  InTransit = 3,
  ReadyForCollection = 4,
  Collected = 5,
  Cancelled = 6,
  RefundPending = 7,
  Refunded = 8,
  RecoveryRequired = 9
}

enum KOVPaymentState {
  Uncharged = 0,
  ChargeUncertain = 1,
  Charged = 2
}

enum KOVRefundState {
  None = 0,
  Uncertain = 1,
  Refunded = 2
}

enum KOVCollectionState {
  Uncollected = 0,
  Uncertain = 1,
  Collected = 2
}

enum KOVCommerceEvent {
  BeginCharge = 0,
  ChargeConfirmed = 1,
  ChargeNotApplied = 2,
  StartProcessing = 3,
  Dispatch = 4,
  Ready = 5,
  BeginCollection = 6,
  CollectionConfirmed = 7,
  CollectionNotApplied = 8,
  Cancel = 9,
  Recover = 13
}

// Only the simulation lane is enabled. Effects return 1 for applied, -1 for
// definitely unapplied, and 0 for an unknown result.
public class KOVCommerceEffects {
  public func Budget() -> Int32 { return -1; }
  public func Charge(price: Int32) -> Int32 { return -1; }
  public func Deliver(record: TweakDBID) -> Int32 { return -1; }
}

// Private persistent fields are owned by Core. These records are never passed to series code.
public class KOVStoredOrder {
  private persistent let orderID: Int64;
  private persistent let seriesID: array<Uint8>;
  private persistent let productID: array<Uint8>;
  private persistent let purchasedRecord: array<Uint8>;
  private persistent let qualityIndex: Int32;
  private persistent let iconic: Bool;
  private persistent let price: Int32;
  private persistent let createdAt: Int64;
  private persistent let deliveryAt: Int64;
  private persistent let state: KOVOrderState;
  private persistent let payment: KOVPaymentState;
  private persistent let collection: KOVCollectionState;
  private persistent let refund: KOVRefundState;
  private persistent let recoveryCode: Int32;
  private persistent let simulated: Bool;
  private persistent let attempt: Int64;

  public static func FromQuote(wire: String, id: Int64, now: Int64) -> ref<KOVStoredOrder> {
    let parts = StrSplit(wire, "|", false);
    if ArraySize(parts) != 5 { return null; };
    let key = StrSplit(parts[0], "/", false);
    if ArraySize(key) != 2 { return null; };
    let order = new KOVStoredOrder();
    order.orderID = id;
    order.seriesID = order.Encode(key[0]);
    order.productID = order.Encode(key[1]);
    order.purchasedRecord = order.Encode(parts[1]);
    order.qualityIndex = StringToInt(parts[2], -1);
    order.price = StringToInt(parts[3], -1);
    order.iconic = Equals(parts[4], "1");
    order.createdAt = now;
    order.deliveryAt = now + 60l;
    order.simulated = true;
    if !order.IsWellFormed() { return null; };
    return order;
  }

  private final func Alphabet() -> String {
    return "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz._-";
  }

  private final func Encode(text: String) -> array<Uint8> {
    let result: array<Uint8>;
    let i: Int32 = 0;
    while i < StrLen(text) {
      let position = StrFindFirst(this.Alphabet(), StrMid(text, i, 1));
      if position < 0 { ArrayClear(result); return result; };
      // Store ASCII bytes to preserve the existing order snapshot format.
      let value = position < 10 ? position + 48 : (position < 36 ? position + 55 : position + 61);
      if position == 62 { value = 46; };
      if position == 63 { value = 95; };
      if position == 64 { value = 45; };
      ArrayPush(result, Cast<Uint8>(value));
      i += 1;
    };
    return result;
  }

  private final func Decode(bytes: array<Uint8>) -> String {
    let result: String;
    for byte in bytes {
      let value = Cast<Int32>(byte);
      let offset = value < 65 ? value - 48 : (value < 97 ? value - 55 : value - 61);
      if value == 46 { offset = 62; };
      if value == 95 { offset = 63; };
      if value == 45 { offset = 64; };
      result += StrMid(this.Alphabet(), offset, 1);
    };
    return result;
  }

  public final func Key() -> String {
    return this.Decode(this.seriesID) + "/" + this.Decode(this.productID);
  }
  public final func Record() -> TweakDBID { return TDBID.Create(this.Decode(this.purchasedRecord)); }
  public final func Progress() -> Int32 { return EnumInt(this.state); }
  public final func IsSimulation() -> Bool { return this.simulated; }
  public final func Due() -> Int64 { return this.deliveryAt; }
  public final func ReservedCredits() -> Int32 {
    if !this.simulated || Equals(this.payment, KOVPaymentState.Uncharged)
      || Equals(this.refund, KOVRefundState.Refunded) { return 0; };
    return this.price;
  }

  public final func Apply(event: KOVCommerceEvent, completion: Bool) -> Bool {
    if !this.simulated { return false; };
    let packed = this.attempt * 10000l + Cast<Int64>(EnumInt(this.state)) * 1000l
      + Cast<Int64>(EnumInt(this.payment)) * 100l + Cast<Int64>(EnumInt(this.collection)) * 10l
      + Cast<Int64>(EnumInt(this.refund));
    let result = KOV_Transition(packed, EnumInt(event), completion ? this.attempt : 0l);
    if result < 0l { return false; };
    this.attempt = result / 10000l;
    this.state = IntEnum<KOVOrderState>(Cast<Int32>(result / 1000l % 10l));
    this.payment = IntEnum<KOVPaymentState>(Cast<Int32>(result / 100l % 10l));
    this.collection = IntEnum<KOVCollectionState>(Cast<Int32>(result / 10l % 10l));
    this.refund = IntEnum<KOVRefundState>(Cast<Int32>(result % 10l));
    if Equals(this.state, KOVOrderState.RecoveryRequired) { this.recoveryCode = 1; };
    return true;
  }

  public final func ID() -> Int64 {
    return this.orderID;
  }

  // Catalogue identities and record names use the manifest's ASCII token grammar.
  private final func IsToken(token: array<Uint8>) -> Bool {
    if ArraySize(token) == 0 || ArraySize(token) > 96 {
      return false;
    };
    for byte in token {
      let value = Cast<Int32>(byte);
      if !(value >= 48 && value <= 57) && !(value >= 65 && value <= 90)
        && !(value >= 97 && value <= 122) && value != 45 && value != 46 && value != 95 {
        return false;
      };
    };
    return true;
  }

  public final func IsWellFormed() -> Bool {
    if this.orderID <= 0l || !this.IsToken(this.seriesID) || !this.IsToken(this.productID)
      || !this.IsToken(this.purchasedRecord) || this.price <= 0 || this.price > 100000000
      || this.qualityIndex < 0 || this.qualityIndex > 2 || this.createdAt < 0l
      || this.deliveryAt < 0l || (this.deliveryAt != 0l && this.deliveryAt < this.createdAt) {
      return false;
    };

    if this.attempt < 0l || this.attempt > 922337203685476l { return false; };
    if this.simulated && (this.deliveryAt <= this.createdAt || (this.attempt == 0l
      && NotEquals(this.state, KOVOrderState.PendingPayment)
      && NotEquals(this.state, KOVOrderState.Cancelled))) { return false; };
    let state = EnumInt(this.state);
    let payment = EnumInt(this.payment);
    let collection = EnumInt(this.collection);
    let refund = EnumInt(this.refund);
    if state < 0 || state > 9 || payment < 0 || payment > 2
      || collection < 0 || collection > 2 || refund < 0 || refund > 2 {
      return false;
    };

    if Equals(this.state, KOVOrderState.RecoveryRequired) {
      return this.recoveryCode > 0;
    };
    if Equals(this.state, KOVOrderState.PendingPayment) {
      return NotEquals(this.payment, KOVPaymentState.Charged)
        && Equals(this.collection, KOVCollectionState.Uncollected)
        && Equals(this.refund, KOVRefundState.None);
    };
    if Equals(this.state, KOVOrderState.Cancelled) {
      return Equals(this.payment, KOVPaymentState.Uncharged)
        && Equals(this.collection, KOVCollectionState.Uncollected)
        && Equals(this.refund, KOVRefundState.None);
    };

    if NotEquals(this.payment, KOVPaymentState.Charged) {
      return false;
    };
    if Equals(this.state, KOVOrderState.Collected) {
      return Equals(this.collection, KOVCollectionState.Collected)
        && Equals(this.refund, KOVRefundState.None);
    };
    if Equals(this.state, KOVOrderState.ReadyForCollection) {
      return NotEquals(this.collection, KOVCollectionState.Collected)
        && Equals(this.refund, KOVRefundState.None);
    };
    if NotEquals(this.collection, KOVCollectionState.Uncollected) {
      return false;
    };
    if Equals(this.state, KOVOrderState.Refunded) {
      return Equals(this.refund, KOVRefundState.Refunded);
    };
    if Equals(this.state, KOVOrderState.RefundPending) {
      return NotEquals(this.refund, KOVRefundState.Refunded);
    };
    return Equals(this.refund, KOVRefundState.None);
  }
}

public class KOVOrderStore extends ScriptableSystem {
  private persistent let schemaVersion: Int32;
  private persistent let nextOrderID: Int64;
  private persistent let orders: array<ref<KOVStoredOrder>>;
  private let sessionReady: Bool;
  private let session: Int64;
  private let busy: Bool;

  public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
    this.CloseSession();
  }

  public func OnDetach() -> Void {
    this.CloseSession();
  }

  private func OnPlayerAttach(request: ref<PlayerAttachRequest>) {
    this.CloseSession();
    this.sessionReady = this.Prepare();
    if this.sessionReady {
      for order in this.orders {
        if order.Apply(KOVCommerceEvent.Recover, false) {
          KOV_ReportCommerceRecovery(order.ID());
        } else if order.Progress() == 0 {
          order.Apply(KOVCommerceEvent.Cancel, false);
        };
      };
      this.session = KOV_OpenCommerce();
    };
    KOV_ReportOrderStore(this.sessionReady, this.OrderCount());
  }

  // Read-only status used by the game smoke procedure and future Core services.
  public final func Ready() -> Bool {
    return this.sessionReady;
  }

  public final func OrderCount() -> Int32 {
    return ArraySize(this.orders);
  }

  private final func CloseSession() -> Void {
    if this.session > 0l { KOV_CloseCommerce(this.session); };
    this.session = 0l;
    this.sessionReady = false;
    this.busy = false;
  }

  public final func Quote(key: String, tier: Int32) -> Int64 {
    return KOV_IssueQuote(this.session, key, tier);
  }

  public final func QuotePrice(id: Int64) -> Int32 {
    return KOV_QuotePrice(this.session, id);
  }

  public final func DiscardQuote(id: Int64) -> Void {
    KOV_DiscardQuote(this.session, id);
  }

  public final func Credits(effects: ref<KOVCommerceEffects>) -> Int32 {
    if !KOV_IsCommerceActive(this.session) || !IsDefined(effects) { return -1; };
    let balance = effects.Budget();
    if balance < 0 { return -1; };
    for order in this.orders {
      let reserved = order.ReservedCredits();
      if reserved > balance { return 0; };
      balance -= reserved;
    };
    return balance;
  }

  public final func Checkout(id: Int64, effects: ref<KOVCommerceEffects>) -> Bool {
    if this.busy || !KOV_IsCommerceActive(this.session) || !IsDefined(effects) { return false; };
    this.busy = true;
    let result = this.PlaceOrder(id, effects);
    this.busy = false;
    return result;
  }

  private final func PlaceOrder(id: Int64, effects: ref<KOVCommerceEffects>) -> Bool {
    let now = this.Now();
    if now < 0l || this.nextOrderID >= 9223372036854775807l { return false; };
    let funds = this.Credits(effects);
    if funds < 0 { return false; };
    let wire = KOV_ConsumeQuote(this.session, id, funds);
    let order = KOVStoredOrder.FromQuote(wire, this.nextOrderID, now);
    if !IsDefined(order) || !order.Apply(KOVCommerceEvent.BeginCharge, false) { return false; };
    ArrayPush(this.orders, order);
    this.nextOrderID += 1l;

    let effect = effects.Charge(order.ReservedCredits());
    if effect == 1 {
      order.Apply(KOVCommerceEvent.ChargeConfirmed, true);
      this.Schedule(order, now);
      return true;
    };
    if effect == -1 {
      order.Apply(KOVCommerceEvent.ChargeNotApplied, true);
      order.Apply(KOVCommerceEvent.Cancel, false);
    } else {
      this.Recover(order);
    };
    return false;
  }

  private final func Schedule(order: ref<KOVStoredOrder>, now: Int64) -> Void {
    if order.Progress() == 1 { order.Apply(KOVCommerceEvent.StartProcessing, false); };
    if order.Progress() == 2 { order.Apply(KOVCommerceEvent.Dispatch, false); };
    if order.Progress() == 3 && now >= order.Due() { order.Apply(KOVCommerceEvent.Ready, false); };
  }

  private final func Recover(order: ref<KOVStoredOrder>) -> Void {
    if order.Apply(KOVCommerceEvent.Recover, false) { KOV_ReportCommerceRecovery(order.ID()); };
  }

  private final func SimulationOrder(index: Int32) -> ref<KOVStoredOrder> {
    if !KOV_IsCommerceActive(this.session) || index < 0 || index >= ArraySize(this.orders) { return null; };
    let order = this.orders[index];
    return order.IsSimulation() ? order : null;
  }

  public final func OrderLabel(index: Int32) -> String {
    let order = this.SimulationOrder(index);
    return IsDefined(order) ? order.Key() : "";
  }

  public final func DeliveryStatus(index: Int32) -> Int32 {
    let order = this.SimulationOrder(index);
    if !IsDefined(order) { return -1; };
    let now = this.Now();
    if !this.busy && now >= 0l { this.Schedule(order, now); };
    return order.Progress();
  }

  public final func Collect(index: Int32, effects: ref<KOVCommerceEffects>) -> Bool {
    if this.busy || !IsDefined(effects) || this.DeliveryStatus(index) != 4 { return false; };
    let order = this.SimulationOrder(index);
    let record = order.Record();
    if !IsDefined(TweakDBInterface.GetItemRecord(record)) { return false; };
    if !order.Apply(KOVCommerceEvent.BeginCollection, false) { return false; };
    this.busy = true;
    let effect = effects.Deliver(record);
    if effect == 1 {
      order.Apply(KOVCommerceEvent.CollectionConfirmed, true);
    } else {
      if effect == -1 {
        order.Apply(KOVCommerceEvent.CollectionNotApplied, true);
      } else {
        this.Recover(order);
      };
    };
    this.busy = false;
    return effect == 1;
  }

  private final func Now() -> Int64 {
    let clock = GameInstance.GetTimeSystem(this.GetGameInstance());
    if !IsDefined(clock) { return -1l; };
    let seconds = clock.GetGameTimeStamp();
    if seconds < 0.0 || seconds >= 1000000000000.0 { return -1l; };
    return Cast<Int64>(seconds);
  }

  private final func Prepare() -> Bool {
    // Version zero represents an untouched save. Unknown versions and invalid
    // records are preserved verbatim so an update can recover them.
    if this.schemaVersion == 0 {
      if this.nextOrderID != 0l || ArraySize(this.orders) != 0 {
        return false;
      };
      this.nextOrderID = 1l;
      this.schemaVersion = 1;
    };

    if this.schemaVersion != 1 || this.nextOrderID <= 0l {
      return false;
    };

    let previous: Int64 = 0l;
    for order in this.orders {
      if !IsDefined(order) || !order.IsWellFormed() || order.ID() <= previous {
        return false;
      };
      previous = order.ID();
    };
    return previous < this.nextOrderID;
  }
}
