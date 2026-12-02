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

  public func OnRestored(saveVersion: Int32, gameVersion: Int32) -> Void {
    this.sessionReady = false;
  }

  public func OnDetach() -> Void {
    this.sessionReady = false;
  }

  private func OnPlayerAttach(request: ref<PlayerAttachRequest>) {
    this.sessionReady = this.Prepare();
    KOV_ReportOrderStore(this.sessionReady, this.OrderCount());
  }

  // Read-only status used by the game smoke procedure and future Core services.
  public final func Ready() -> Bool {
    return this.sessionReady;
  }

  public final func OrderCount() -> Int32 {
    return ArraySize(this.orders);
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
