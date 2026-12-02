module KOV.Core

// Session lifecycle is owned by the game; the DLL owns the catalogue.
// Only expose a product to commerce once all declared variants resolve.
public class KOVCatalogueSystem extends ScriptableSystem {
  public func OnDetach() -> Void {
    KOV_ResetCatalogue();
  }

  private func OnPlayerAttach(request: ref<PlayerAttachRequest>) {
    let i: Int32 = 0;
    let tier: Int32;
    let valid: Bool;
    let record: String;
    KOV_ResetCatalogue();
    while i < KOV_ProductCount() {
      tier = 0;
      valid = true;
      while tier < 3 {
        record = KOV_ProductRecord(i, tier);
        if !IsDefined(TweakDBInterface.GetItemRecord(TDBID.Create(record))) {
          valid = false;
        };
        tier += 1;
      };
      KOV_ValidateProduct(i, valid);
      i += 1;
    };
    KOV_ReportCatalogue();
  }
}
