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
  private persistent let live: Bool;
  private persistent let deliveryNotified: Bool;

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
    order.live = true;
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
  public final func IsLive() -> Bool { return this.live; }
  public final func Due() -> Int64 { return this.deliveryAt; }
  public final func DeliveryNotified() -> Bool { return this.deliveryNotified; }
  public final func MarkDeliveryNotified() -> Void { this.deliveryNotified = true; }
  public final func PaymentLabel() -> String {
    if Equals(this.refund, KOVRefundState.Refunded) { return "Refunded"; };
    if Equals(this.payment, KOVPaymentState.Charged) { return this.simulated ? "Test payment" : "Paid"; };
    if Equals(this.payment, KOVPaymentState.ChargeUncertain) { return "Payment unconfirmed"; };
    return "Unpaid";
  }
  public final func Price() -> Int32 { return this.price; }

  public final func Apply(event: KOVCommerceEvent, completion: Bool) -> Bool {
    if !this.simulated && !this.live { return false; };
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
    if this.simulated && this.live { return false; };
    if (this.simulated || this.live) && (this.deliveryAt <= this.createdAt || (this.attempt == 0l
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

public class KOVDeliveryTick extends DelayCallback {
  public let store: wref<KOVOrderStore>;
  public let session: Int64;

  public func Call() -> Void {
    if IsDefined(this.store) { this.store.TickDelivery(this.session); };
  }
}

public class KOVOrderStore extends ScriptableSystem {
  private persistent let schemaVersion: Int32;
  private persistent let nextOrderID: Int64;
  private persistent let orders: array<ref<KOVStoredOrder>>;
  private let sessionReady: Bool;
  private let session: Int64;
  private let busy: Bool;
  private let developmentArmed: Bool;
  private let deliveryQueued: Bool;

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
      this.TickDelivery(this.session);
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
    this.developmentArmed = false;
    this.busy = false;
    this.deliveryQueued = false;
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

  public final func DevelopmentAvailable() -> Bool {
    return KOV_DevelopmentTransactions() && this.sessionReady && KOV_IsCommerceActive(this.session);
  }

  public final func SetDevelopmentArmed(enable: Bool, opt computer: wref<Computer>) -> Bool {
    if !enable {
      this.developmentArmed = false;
      KOV_LogCommerce(0l, "development_disarmed", 0);
      return true;
    };
    if !KOV_DevelopmentTransactions() {
      KOV_LogCommerce(0l, "development_arm_rejected:build_capability_disabled", 0);
      return false;
    };
    if !this.sessionReady {
      KOV_LogCommerce(0l, "development_arm_rejected:order_store_not_ready", 0);
      return false;
    };
    if !KOV_IsCommerceActive(this.session) {
      KOV_LogCommerce(0l, "development_arm_rejected:inactive_commerce_session", 0);
      return false;
    };
    if this.busy {
      KOV_LogCommerce(0l, "development_arm_rejected:transaction_busy", 0);
      return false;
    };
    let game = this.GetGameInstance();
    if !this.HasDeliveryMessage("development_arm") || !IsDefined(this.EffectPlayer(game, computer, "development_arm")) {
      return false;
    };
    if !IsDefined(GameInstance.GetTransactionSystem(game)) {
      KOV_LogCommerce(0l, "development_arm_rejected:transaction_system_missing", 0);
      return false;
    };
    this.developmentArmed = true;
    KOV_LogCommerce(0l, "development_armed", 0);
    this.QueueDelivery();
    return true;
  }

  public final func LiveEnabled() -> Bool {
    return this.developmentArmed && this.DevelopmentAvailable();
  }

  private final func EffectPlayer(game: GameInstance, opt computer: wref<Computer>,
    opt diagnostic: String) -> ref<PlayerPuppet> {
    let players = GameInstance.GetPlayerSystem(game);
    let scripts = GameInstance.GetScriptableSystemsContainer(game);
    if !IsDefined(players) || !IsDefined(scripts) {
      this.LogEffectRejection(diagnostic, !IsDefined(players) ? "player_system_missing" : "script_systems_missing", 0);
      return null;
    };
    let player = players.GetLocalPlayerMainGameObject() as PlayerPuppet;
    if !IsDefined(player) {
      this.LogEffectRejection(diagnostic, "local_player_missing", 0);
      return null;
    };
    let tier = PlayerPuppet.GetSceneTier(player);
    if player.IsDead() {
      this.LogEffectRejection(diagnostic, "player_dead", tier);
      return null;
    };
    if player.IsInCombat() {
      this.LogEffectRejection(diagnostic, "player_in_combat", tier);
      return null;
    };
    let bd = scripts.Get(n"BraindanceSystem") as BraindanceSystem;
    if IsDefined(bd) && bd.GetIsInBraindance() {
      this.LogEffectRejection(diagnostic, "player_in_braindance", tier);
      return null;
    };
    if tier > 1 {
      let state = player.GetPlayerStateMachineBlackboard();
      // Tier 2 can include a local device interaction. Permit only the active
      // physical computer supplying this storefront request, at reach distance.
      if tier != 2 || !IsDefined(computer) || !IsDefined(state)
        || !state.GetBool(GetAllBlackboardDefs().PlayerStateMachine.IsInteractingWithDevice)
        || Vector4.Distance(player.GetWorldPosition(), computer.GetWorldPosition()) > 4.0 {
        this.LogEffectRejection(diagnostic, "restricted_scene_tier", tier);
        return null;
      };
    };
    return player;
  }

  private final func LogEffectRejection(stage: String, reason: String, detail: Int32) -> Void {
    if NotEquals(stage, "") { KOV_LogCommerce(0l, stage + "_rejected:" + reason, detail); };
  }

  public final func DisplayFunds() -> Int32 {
    if !this.sessionReady || !KOV_IsCommerceActive(this.session) { return -1; };
    let game = this.GetGameInstance();
    let players = GameInstance.GetPlayerSystem(game);
    let transactions = GameInstance.GetTransactionSystem(game);
    if !IsDefined(players) || !IsDefined(transactions) { return -1; };
    let player = players.GetLocalPlayerMainGameObject();
    return IsDefined(player) ? transactions.GetItemQuantity(player, MarketSystem.Money()) : -1;
  }

  private final func Funds(game: GameInstance, computer: wref<Computer>) -> Int32 {
    if !this.LiveEnabled() { return -1; };
    let player = this.EffectPlayer(game, computer, "payment");
    let system = GameInstance.GetTransactionSystem(game);
    return IsDefined(player) && IsDefined(system) ? system.GetItemQuantity(player, MarketSystem.Money()) : -1;
  }

  private final func Charge(game: GameInstance, orderID: Int64, price: Int32, computer: wref<Computer>) -> Int32 {
    let before = this.Funds(game, computer);
    if price <= 0 || before < price { return -1; };
    let player = this.EffectPlayer(game, computer, "payment");
    let system = GameInstance.GetTransactionSystem(game);
    if !IsDefined(player) || !IsDefined(system) { return -1; };
    KOV_LogCommerce(orderID, "payment_balance_before", before);
    let applied = system.RemoveItemByTDBID(player, t"Items.money", price);
    let after = system.GetItemQuantity(player, MarketSystem.Money());
    KOV_LogCommerce(orderID, "payment_balance_after", after);
    if applied && after == before - price { return 1; };
    return 0;
  }

  private final func Deliver(game: GameInstance, orderID: Int64, record: TweakDBID, computer: wref<Computer>) -> Int32 {
    if !this.LiveEnabled() { return -1; };
    let player = this.EffectPlayer(game, computer, "collection");
    let system = GameInstance.GetTransactionSystem(game);
    if !IsDefined(player) || !IsDefined(system) || !IsDefined(TweakDBInterface.GetItemRecord(record)) {
      return -1;
    };
    let item = ItemID.FromTDBID(record);
    let before = system.GetItemQuantity(player, item);
    KOV_LogCommerce(orderID, "collection_quantity_before", before);
    let applied = system.GiveItemByTDBID(player, record, 1);
    let after = system.GetItemQuantity(player, item);
    KOV_LogCommerce(orderID, "collection_quantity_after", after);
    if applied && after > before && after - before == 1 { return 1; };
    return 0;
  }

  public final func CheckoutLive(id: Int64, opt computer: wref<Computer>) -> Bool {
    if this.busy || !this.LiveEnabled() { return false; };
    this.busy = true;
    let result = this.PlaceOrder(id, computer);
    this.busy = false;
    if result { this.QueueDelivery(); };
    return result;
  }

  private final func PlaceOrder(id: Int64, computer: wref<Computer>) -> Bool {
    let now = this.Now();
    if now < 0l || this.nextOrderID >= 9223372036854775807l { return false; };
    let funds = this.Funds(this.GetGameInstance(), computer);
    if funds < 0 || !this.HasDeliveryMessage("payment") {
      KOV_LogCommerce(0l, "payment_preflight_rejected", funds);
      return false;
    };
    let wire = KOV_ConsumeQuote(this.session, id, funds);
    if Equals(wire, "") { KOV_LogCommerce(0l, "quote_rejected", 0); return false; };
    let order = KOVStoredOrder.FromQuote(wire, this.nextOrderID, now);
    if !IsDefined(order) || !order.Apply(KOVCommerceEvent.BeginCharge, false) { return false; };
    ArrayPush(this.orders, order);
    this.nextOrderID += 1l;

    KOV_LogCommerce(order.ID(), "payment_intent", order.Price());
    let effect = this.Charge(this.GetGameInstance(), order.ID(), order.Price(), computer);
    KOV_LogCommerce(order.ID(), "payment_result", effect);
    if effect == 1 {
      if !order.Apply(KOVCommerceEvent.ChargeConfirmed, true) {
        this.Recover(order);
        return false;
      };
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
    if order.Progress() == 2 && order.Apply(KOVCommerceEvent.Dispatch, false) {
      KOV_LogCommerce(order.ID(), "delivery_dispatched", 60);
    };
    if order.Progress() == 3 && now >= order.Due() && order.Apply(KOVCommerceEvent.Ready, false) {
      KOV_LogCommerce(order.ID(), "delivery_ready", 0);
    };
  }

  private final func Recover(order: ref<KOVStoredOrder>) -> Void {
    if order.Apply(KOVCommerceEvent.Recover, false) { KOV_ReportCommerceRecovery(order.ID()); };
  }

  private final func HistoryOrder(index: Int32) -> ref<KOVStoredOrder> {
    if !KOV_IsCommerceActive(this.session) || index < 0 || index >= ArraySize(this.orders) { return null; };
    return this.orders[index];
  }

  public final func HistoryLabel(index: Int32) -> String {
    let order = this.HistoryOrder(index);
    return IsDefined(order) ? s"#\(order.ID()) \(order.Key()) | \(order.Price()) eddies" : "";
  }

  public final func HistoryPayment(index: Int32) -> String {
    let order = this.HistoryOrder(index);
    return IsDefined(order) ? order.PaymentLabel() : "";
  }

  public final func IsLiveOrder(index: Int32) -> Bool {
    let order = this.HistoryOrder(index);
    return IsDefined(order) && order.IsLive();
  }

  public final func HistoryStatus(index: Int32) -> Int32 {
    let order = this.HistoryOrder(index);
    if !IsDefined(order) { return -1; };
    let now = this.Now();
    if !this.busy && now >= 0l { this.Schedule(order, now); };
    return order.Progress();
  }

  public final func CollectLive(index: Int32, opt computer: wref<Computer>) -> Bool {
    if this.busy || !this.LiveEnabled() || !this.IsLiveOrder(index)
      || this.HistoryStatus(index) != 4 { return false; };
    let order = this.HistoryOrder(index);
    let record = order.Record();
    if !IsDefined(TweakDBInterface.GetItemRecord(record)) {
      KOV_LogCommerce(order.ID(), "collection_record_missing", 0);
      return false;
    };
    if !order.Apply(KOVCommerceEvent.BeginCollection, false) { return false; };
    this.busy = true;
    KOV_LogCommerce(order.ID(), "collection_intent", 1);
    let effect = this.Deliver(this.GetGameInstance(), order.ID(), record, computer);
    KOV_LogCommerce(order.ID(), "collection_result", effect);
    let collected = effect == 1 && order.Apply(KOVCommerceEvent.CollectionConfirmed, true);
    if effect == 1 {
      if !collected { this.Recover(order); };
    } else {
      if effect == -1 {
        order.Apply(KOVCommerceEvent.CollectionNotApplied, true);
      } else {
        this.Recover(order);
      };
    };
    this.busy = false;
    return collected;
  }

  private final func QueueDelivery() -> Void {
    if this.deliveryQueued || !KOV_IsCommerceActive(this.session) { return; };
    let delays = GameInstance.GetDelaySystem(this.GetGameInstance());
    if !IsDefined(delays) { return; };
    let callback = new KOVDeliveryTick();
    callback.store = this;
    callback.session = this.session;
    this.deliveryQueued = true;
    delays.DelayCallback(callback, 5.0);
  }

  public final func TickDelivery(session: Int64) -> Void {
    if session != this.session || !KOV_IsCommerceActive(session) { return; };
    this.deliveryQueued = false;
    let now = this.Now();
    let pending = this.busy || now < 0l;
    if !pending {
      for order in this.orders {
        // Historical simulation records are readable, but never send live notifications.
        if order.IsLive() {
          this.Schedule(order, now);
          let status = order.Progress();
          if status >= 1 && status <= 3 {
            pending = true;
          } else {
            if status == 4 && !order.DeliveryNotified() && !this.NotifyDelivery(order) {
              pending = true;
            };
          };
        };
      };
    };
    if pending { this.QueueDelivery(); };
  }

  private final func HasDeliveryMessage(stage: String) -> Bool {
    let journal = GameInstance.GetJournalManager(this.GetGameInstance());
    if !IsDefined(journal) {
      this.LogEffectRejection(stage, "journal_manager_missing", 0);
      return false;
    };
    let contactPath = "contacts/kov_manufacturer";
    let threadPath = contactPath + "/deliveries";
    let messagePath = threadPath + "/ready";
    let contact = journal.GetEntryByString(contactPath, "gameJournalContact") as JournalContact;
    let thread = journal.GetEntryByString(threadPath, "gameJournalPhoneConversation") as JournalPhoneConversation;
    let message = journal.GetEntryByString(messagePath, "gameJournalPhoneMessage") as JournalPhoneMessage;
    if !IsDefined(contact) { this.LogEffectRejection(stage, "journal_missing:gameJournalContact:" + contactPath, 0); };
    if !IsDefined(thread) { this.LogEffectRejection(stage, "journal_missing:gameJournalPhoneConversation:" + threadPath, 0); };
    if !IsDefined(message) { this.LogEffectRejection(stage, "journal_missing:gameJournalPhoneMessage:" + messagePath, 0); };
    // These are exact typed paths used for notification. An inactive entry's
    // reverse parent lookup is not needed to establish its presence.
    return IsDefined(contact) && IsDefined(thread) && IsDefined(message);
  }

  private final func NotifyDelivery(order: ref<KOVStoredOrder>) -> Bool {
    let game = this.GetGameInstance();
    if !this.DevelopmentAvailable() || !IsDefined(this.EffectPlayer(game)) { return false; };
    let journal = GameInstance.GetJournalManager(game);
    if !IsDefined(journal) { return false; };
    let contactPath = "contacts/kov_manufacturer";
    let threadPath = contactPath + "/deliveries";
    let messagePath = threadPath + "/ready";
    let contact = journal.GetEntryByString(contactPath, "gameJournalContact");
    let thread = journal.GetEntryByString(threadPath, "gameJournalPhoneConversation");
    let message = journal.GetEntryByString(messagePath, "gameJournalPhoneMessage");
    if !IsDefined(contact) || !IsDefined(thread) || !IsDefined(message) { return false; };
    if NotEquals(journal.GetEntryState(contact), gameJournalEntryState.Active) {
      journal.ChangeEntryState(contactPath, "gameJournalContact", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
    };
    if NotEquals(journal.GetEntryState(thread), gameJournalEntryState.Active) {
      journal.ChangeEntryState(threadPath, "gameJournalPhoneConversation", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
    };
    if NotEquals(journal.GetEntryState(contact), gameJournalEntryState.Active)
      || NotEquals(journal.GetEntryState(thread), gameJournalEntryState.Active) { return false; };

    // Claim before changing the shared journal entry. If the result is ambiguous,
    // the order remains ready in NETdir and we never replay this order's SMS.
    let action = KOV_PlanDeliverySms(order.DeliveryNotified(),
      Equals(journal.GetEntryState(message), gameJournalEntryState.Active));
    if action == 0 { return true; };
    order.MarkDeliveryNotified();
    if action == 2
      && !journal.ChangeEntryState(messagePath, "gameJournalPhoneMessage", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify) {
      KOV_LogCommerce(order.ID(), "sms_reset_failed", 0);
      return true;
    };
    journal.SetEntryVisited(message, false);
    let notified = journal.ChangeEntryState(messagePath, "gameJournalPhoneMessage", gameJournalEntryState.Active, JournalNotifyOption.Notify);
    KOV_LogCommerce(order.ID(), notified ? "sms_requested" : "sms_result_unknown", action);
    return true;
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
