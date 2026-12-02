import KOV.Core.*

@addField(BrowserController)
private let kovPanel: ref<inkVerticalPanel>;
@addField(BrowserController)
private let kovPreviousPage: wref<inkWidget>;
@addField(BrowserController)
private let kovPreviousAddress: String;
@addField(BrowserController)
private let kovShown: Bool;
@addField(BrowserController)
private let kovPage: Int32;
@addField(BrowserController)
private let kovProduct: String;
@addField(BrowserController)
private let kovSeries: String;
@addField(BrowserController)
private let kovTier: Int32;
@addField(BrowserController)
private let kovHistory: Bool;
@addField(BrowserController)
private let kovQuote: Int64;
@addField(BrowserController)
private let kovConfirmDevelopment: Bool;
@addField(BrowserController)
private let kovFeedback: String;

@wrapMethod(BrowserGameController)
protected cb func OnUninitialize() -> Bool {
  let browser = inkWidgetRef.GetController(this.m_logicControllerRef) as BrowserController;
  if IsDefined(browser) { browser.KOVClose(); };
  return wrappedMethod();
}

@wrapMethod(BrowserController)
protected cb func OnPageSpawned(widget: inkWidget, userData: IScriptable) -> Bool {
  let result = wrappedMethod(widget, userData);
  if IsDefined(this.m_currentRequestedPage)
    && Equals(this.m_currentRequestedPage.GetAddress(), "NETdir://ncity.pub") {
    let parent = widget as inkCompoundWidget;
    if IsDefined(parent) {
      let link = this.KOVRow(parent, "KOV Manufacturer", "open");
      link.SetAnchor(inkEAnchor.TopRight);
      link.SetAnchorPoint(1.0, 0.0);
      link.SetMargin(0.0, 12.0, 30.0, 0.0);
    };
  };
  return result;
}

@wrapMethod(BrowserController)
private final func LoadWebPage(const address: script_ref<String>) {
  if Equals(Deref(address), "NETdir://kov.manufacturer") {
    this.KOVOpen();
  } else {
    this.KOVClose();
    wrappedMethod(address);
  };
}

@addMethod(BrowserController)
private final func KOVStore() -> ref<KOVOrderStore> {
  let owner = this.GetOwnerGameObject();
  if !IsDefined(owner) { return null; };
  return GameInstance.GetScriptableSystemsContainer(owner.GetGame()).Get(n"KOV.Core.KOVOrderStore") as KOVOrderStore;
}

@addMethod(BrowserController)
private final func KOVRow(parent: ref<inkCompoundWidget>, label: String, action: String) -> ref<inkText> {
  let row = new inkText();
  row.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
  row.SetFontSize(28);
  row.SetText(label);
  row.SetFitToContent(true);
  row.SetWrapping(true, 760.0);
  row.SetMargin(0.0, 4.0, 0.0, 4.0);
  row.Reparent(parent);
  if NotEquals(action, "") {
    row.SetName(StringToName(action));
    row.SetTintColor(HDRColor(0.31, 0.90, 0.87, 1.0));
    row.SetInteractive(true);
    row.RegisterToCallback(n"OnRelease", this, n"OnKOVLinkReleased");
  };
  return row;
}

@addMethod(BrowserController)
private final func KOVOpen() -> Void {
  if this.kovShown || !IsDefined(this.m_currentPage) || IsDefined(this.m_webPageSpawnRequest) { return; };
  let parent = inkWidgetRef.Get(this.m_pageContentRoot) as inkCompoundWidget;
  if !IsDefined(parent) { return; };
  this.kovPreviousPage = this.m_currentPage;
  this.kovPreviousAddress = this.m_currentRequestedPage.GetAddress();
  this.kovPreviousPage.SetVisible(false);
  this.kovPanel = new inkVerticalPanel();
  this.kovPanel.SetAnchor(inkEAnchor.TopLeft);
  this.kovPanel.SetFitToContent(true);
  this.kovPanel.SetMargin(44.0, 28.0, 0.0, 0.0);
  this.kovPanel.Reparent(parent);
  this.kovShown = true;
  inkTextRef.SetText(this.m_addressText, "NETdir://kov.manufacturer");
  this.KOVRender();
}

@addMethod(BrowserController)
public final func KOVClose() -> Void {
  if !this.kovShown { return; };
  this.KOVDiscard();
  let parent = this.kovPanel.GetParentWidget() as inkCompoundWidget;
  if IsDefined(parent) { parent.RemoveChild(this.kovPanel); };
  if IsDefined(this.kovPreviousPage) { this.kovPreviousPage.SetVisible(true); };
  inkTextRef.SetText(this.m_addressText, this.kovPreviousAddress);
  this.kovPanel = null;
  this.kovPreviousPage = null;
  this.kovShown = false;
  this.kovSeries = "";
  this.kovProduct = "";
  this.kovFeedback = "";
  this.kovPage = 0;
  this.kovTier = 0;
  this.kovHistory = false;
  this.kovConfirmDevelopment = false;
}

@addMethod(BrowserController)
private final func KOVDiscard() -> Void {
  let store = this.KOVStore();
  if IsDefined(store) && this.kovQuote > 0l { store.DiscardQuote(this.kovQuote); };
  this.kovQuote = 0l;
}

@addMethod(BrowserController)
private final func KOVLocalized(key: String, fallback: String) -> String {
  if Equals(key, "") { return fallback; };
  let translated = GetLocalizedText(key);
  return Equals(translated, "") || Equals(translated, key) ? fallback : translated;
}

@addMethod(BrowserController)
private final func KOVRender() -> Void {
  let panel = this.kovPanel;
  if !IsDefined(panel) { return; };
  panel.RemoveAllChildren();
  this.KOVRow(panel, "KOV Manufacturer", "");
  this.KOVRow(panel, this.KOVLocalized("Mod-KOV-Manufacturer-Catalogue", "Catalogue"), "catalogue");
  this.KOVRow(panel, this.KOVLocalized("Mod-KOV-Manufacturer-OrderHistory", "Order history"), "history");
  this.KOVRow(panel, "Return to NETdir", "close");
  if NotEquals(this.kovFeedback, "") { this.KOVRow(panel, this.kovFeedback, ""); };
  let store = this.KOVStore();
  if IsDefined(store) && store.DevelopmentAvailable() {
    if store.LiveEnabled() {
      this.KOVRow(panel, "Development transactions enabled", "");
      this.KOVRow(panel, "Disable real effects", "disarm");
    } else {
      if this.kovConfirmDevelopment {
        this.KOVRow(panel, "Purchases and collection change eddies and inventory. Use a disposable save.", "");
        this.KOVRow(panel, "Confirm: enable real effects on this disposable save", "arm");
      } else {
        this.KOVRow(panel, "Enable development transactions", "request-arm");
      };
    };
  };
  if this.kovHistory {
    this.KOVRenderHistory(store);
    return;
  };
  if NotEquals(this.kovProduct, "") {
    this.KOVRenderProduct(store);
    return;
  };

  let index: Int32 = 0;
  let row: Int32 = 0;
  let seen: array<String>;
  if NotEquals(this.kovSeries, "") {
    this.KOVRow(panel, this.KOVLocalized(KOV_SeriesField(this.kovSeries, "nameLocKey"),
      KOV_SeriesField(this.kovSeries, "name")), "");
    this.KOVRow(panel, this.KOVLocalized(KOV_SeriesField(this.kovSeries, "descriptionLocKey"),
      KOV_SeriesField(this.kovSeries, "description")), "");
  };
  while index < KOV_ProductCount() {
    let series = KOV_ProductField(index, "series");
    if Equals(this.kovSeries, "") {
      if !ArrayContains(seen, series) {
        ArrayPush(seen, series);
        if row >= this.kovPage * 6 && row < (this.kovPage + 1) * 6 {
          this.KOVRow(panel, KOV_SeriesField(series, "name"), "series:" + series);
        };
        row += 1;
      };
    } else {
      if Equals(series, this.kovSeries) {
        if row >= this.kovPage * 6 && row < (this.kovPage + 1) * 6 {
          this.KOVRow(panel, KOV_ProductField(index, "name"), "product:" + KOV_ProductField(index, "key"));
        };
        row += 1;
      };
    };
    index += 1;
  };
  if row == 0 { this.KOVRow(panel, "No series or products are available.", ""); };
  this.KOVPagination(row);
}

@addMethod(BrowserController)
private final func KOVPagination(count: Int32) -> Void {
  if this.kovPage > 0 { this.KOVRow(this.kovPanel, "Previous page", "previous"); };
  if count > (this.kovPage + 1) * 6 { this.KOVRow(this.kovPanel, "Next page", "next"); };
}

@addMethod(BrowserController)
private final func KOVRenderProduct(store: ref<KOVOrderStore>) -> Void {
  let index: Int32 = 0;
  while index < KOV_ProductCount() {
    if Equals(this.kovProduct, KOV_ProductField(index, "key")) {
      this.KOVRow(this.kovPanel, this.KOVLocalized(KOV_ProductField(index, "nameLocKey"),
        KOV_ProductField(index, "name")), "");
      this.KOVRow(this.kovPanel, this.KOVLocalized(KOV_ProductField(index, "descriptionLocKey"),
        KOV_ProductField(index, "description")), "");
      this.KOVRow(this.kovPanel, KOV_ProductField(index, "category") + " | " + IntToString(KOV_ProductPrice(index)) + " eddies", "");
      let quality = this.kovTier == 0 ? "Tier 5" : (this.kovTier == 1 ? "Tier 5+" : "Tier 5++");
      this.KOVRow(this.kovPanel, quality + " (change)", "tier");
      if IsDefined(store) && KOV_ProductAvailable(index) {
        this.KOVRow(this.kovPanel, "Request quote", "quote");
        if this.kovQuote > 0l && store.QuotePrice(this.kovQuote) > 0 {
          this.KOVRow(this.kovPanel, "Quote: " + IntToString(store.QuotePrice(this.kovQuote)) + " eddies", "");
          if store.LiveEnabled() {
            this.KOVRow(this.kovPanel, "Confirm purchase", "checkout");
          } else {
            this.KOVRow(this.kovPanel, "Live checkout is locked. Development builds support explicit opt-in.", "");
          };
        };
      } else {
        this.KOVRow(this.kovPanel, "Currently unavailable.", "");
      };
      return;
    };
    index += 1;
  };
  this.KOVRow(this.kovPanel, "Product is no longer registered.", "");
}

@addMethod(BrowserController)
private final func KOVRenderHistory(store: ref<KOVOrderStore>) -> Void {
  if !IsDefined(store) || !store.Ready() {
    this.KOVRow(this.kovPanel, "Order history is unavailable in this session.", "");
    return;
  };
  let count = store.OrderCount();
  if count == 0 { this.KOVRow(this.kovPanel, "There are no orders in this save.", ""); };
  let i = this.kovPage * 6;
  while i < count && i < (this.kovPage + 1) * 6 {
    let labels: array<String> = ["Pending payment", "Paid", "Processing", "In transit",
      "Ready to collect", "Collected", "Cancelled", "Refund pending", "Refunded", "Recovery required"];
    let status = store.HistoryStatus(i);
    let label = status >= 0 && status < ArraySize(labels) ? labels[status] : "Unavailable";
    this.KOVRow(this.kovPanel, store.HistoryLabel(i) + " | " + label, "");
    if status == 9 { this.KOVRow(this.kovPanel, "Effect unconfirmed. This order will not retry automatically.", ""); };
    if status == 4 && store.LiveEnabled() && store.IsLiveOrder(i) {
      this.KOVRow(this.kovPanel, "Collect", "collect:" + IntToString(i));
    };
    i += 1;
  };
  this.KOVRow(this.kovPanel, "Refresh orders", "refresh");
  this.KOVPagination(count);
}

@addMethod(BrowserController)
private cb func OnKOVLinkReleased(event: ref<inkPointerEvent>) -> Bool {
  if !event.IsAction(n"click") && !event.IsAction(n"tap") { return false; };
  let target = event.GetCurrentTarget();
  if !IsDefined(target) { return false; };
  let action = NameToString(target.GetName());
  if Equals(action, "open") {
    this.LoadWebPage("NETdir://kov.manufacturer");
    return true;
  };
  if !this.kovShown { return false; };
  if Equals(action, "close") { this.KOVClose(); return true; };
  this.kovFeedback = "";
  let store = this.KOVStore();
  let parts = StrSplit(action, ":", false);
  if ArraySize(parts) == 0 { return false; };
  switch parts[0] {
    case "request-arm":
      this.kovConfirmDevelopment = true;
      break;
    case "arm":
      if this.kovConfirmDevelopment && IsDefined(store) {
        this.kovFeedback = store.SetDevelopmentArmed(true) ? "Development transactions armed for this session."
          : "Could not arm. Check player state and ArchiveXL journal registration.";
      };
      this.kovConfirmDevelopment = false;
      break;
    case "disarm":
      if IsDefined(store) { store.SetDevelopmentArmed(false); };
      this.kovConfirmDevelopment = false;
      this.KOVDiscard();
      break;
    case "catalogue":
      this.KOVDiscard();
      this.kovSeries = "";
      this.kovProduct = "";
      this.kovHistory = false;
      this.kovPage = 0;
      break;
    case "history":
      this.KOVDiscard();
      this.kovHistory = true;
      this.kovPage = 0;
      break;
    case "series":
      if ArraySize(parts) != 2 { return false; };
      this.kovSeries = parts[1];
      this.kovPage = 0;
      break;
    case "product":
      if ArraySize(parts) != 2 { return false; };
      this.KOVDiscard();
      this.kovProduct = parts[1];
      this.kovTier = 0;
      break;
    case "previous":
      if this.kovPage > 0 { this.kovPage -= 1; };
      break;
    case "next":
      this.kovPage += 1;
      break;
    case "tier":
      this.KOVDiscard();
      this.kovTier = (this.kovTier + 1) % 3;
      break;
    case "quote":
      this.KOVDiscard();
      if IsDefined(store) { this.kovQuote = store.Quote(this.kovProduct, this.kovTier); };
      if this.kovQuote <= 0l { this.kovFeedback = "The quote could not be issued."; };
      break;
    case "checkout":
      if IsDefined(store) {
        this.kovFeedback = store.CheckoutLive(this.kovQuote) ? "Order placed." : "Checkout could not be completed. Check order history.";
      };
      this.KOVDiscard();
      break;
    case "collect":
      if ArraySize(parts) != 2 { return false; };
      if IsDefined(store) {
        this.kovFeedback = store.CollectLive(StringToInt(parts[1], -1)) ? "Item collected." : "Collection could not be completed. Check order history.";
      };
      break;
  };
  this.KOVRender();
  return true;
}
