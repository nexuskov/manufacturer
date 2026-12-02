module KOV.DevCheckout

import KOV.Core.*

public class KOVDevEffects extends KOVCommerceEffects {
  private let unknownCharge: Bool;

  public func Budget() -> Int32 { return 500; }

  public func Charge(price: Int32) -> Int32 {
    if this.unknownCharge {
      this.unknownCharge = false;
      return 0;
    };
    return 1;
  }

  public func Deliver(record: TweakDBID) -> Int32 { return 1; }

  public final func SetUnknownCharge(value: Bool) -> Void {
    this.unknownCharge = value;
  }
}

// Provides the effect adapter and read-only catalogue access to the CET UI.
public class KOVDevCheckoutSystem extends ScriptableSystem {
  private let effects: ref<KOVDevEffects>;

  public final func Effects() -> ref<KOVDevEffects> {
    if !IsDefined(this.effects) { this.effects = new KOVDevEffects(); };
    return this.effects;
  }

  public final func ProductCount() -> Int32 { return KOV_ProductCount(); }
  public final func ProductKey(index: Int32) -> String {
    return KOV_ProductAvailable(index) ? KOV_ProductField(index, "key") : "";
  }
  public final func ProductName(index: Int32) -> String {
    return KOV_ProductField(index, "name");
  }
}
