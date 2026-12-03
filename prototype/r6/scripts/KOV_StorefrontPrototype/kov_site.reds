module KOV.StorefrontPrototype

public enum PreviewView {
  Catalogue = 0,
  Detail = 1,
  Delivery = 2,
  Review = 3,
  Orders = 4,
  Collection = 5
}

public class PreviewSession extends IScriptable {
  private let host: wref<BrowserController>;
  private let demo: ref<PreviewDemo>;
  private let view: PreviewView;
  private let series: Int32;
  private let product: ref<PreviewProduct>;
  private let selectedOption: Int32;
  private let pendingOrder: Int32;
  private let shell: ref<PreviewShell>;
  private let catalogues: array<ref<PreviewScroll>>;
  private let ordersPage: ref<PreviewScroll>;
  private let detailPage: ref<PreviewScroll>;
  private let deliveryPage: ref<PreviewScroll>;
  private let transientPage: ref<PreviewScroll>;
  private let activePage: ref<PreviewScroll>;
  private let notice: String;

  public static func Address() -> String { return "NETdir://kov.storefront-preview"; }

  public func Init(host: ref<BrowserController>, artboard: ref<inkCanvas>) -> Void {
    this.host = host;
    this.demo = new PreviewDemo();
    this.demo.Init();
    this.series = -1;
    this.view = PreviewView.Catalogue;
    ArrayResize(this.catalogues, ArraySize(this.demo.series) + 1);
    this.shell = PreviewShell.Build(artboard, this.demo, this);
    this.ShowPage();
  }

  private func ActiveSeries() -> ref<PreviewSeries> {
    return this.series < 0 ? this.demo.all : this.demo.series[this.series];
  }

  private func Heading() -> String {
    switch this.view {
      case PreviewView.Detail: return this.product.series.label + "  /  " + this.product.sku;
      case PreviewView.Delivery: return "CHECKOUT  /  DELIVERY";
      case PreviewView.Review: return "CHECKOUT  /  CONFIRM";
      case PreviewView.Orders: return "DELIVERIES";
      case PreviewView.Collection: return "DELIVERIES  /  COLLECTION";
    };
    return this.ActiveSeries().label;
  }

  private func ShowPage() -> Void {
    if IsDefined(this.activePage) { this.activePage.SetVisible(false); };
    if IsDefined(this.transientPage) {
      this.transientPage.Remove();
      this.transientPage = null;
    };
    let main = this.shell.main;
    switch this.view {
      case PreviewView.Catalogue:
        let index = this.series + 1;
        if !IsDefined(this.catalogues[index]) {
          this.catalogues[index] = PreviewCatalogue.Build(main, this.demo, this.ActiveSeries(), this);
        };
        this.activePage = this.catalogues[index];
        break;
      case PreviewView.Detail:
        if !IsDefined(this.detailPage) {
          this.detailPage = PreviewDetail.Build(main, this.product, this);
        };
        this.activePage = this.detailPage;
        break;
      case PreviewView.Delivery:
        if !IsDefined(this.deliveryPage) {
          this.deliveryPage = PreviewCheckout.Build(main, this.demo, this.product, this.selectedOption, false, this);
        };
        this.activePage = this.deliveryPage;
        break;
      case PreviewView.Review:
        this.transientPage = PreviewCheckout.Build(main, this.demo, this.product, this.selectedOption, true, this);
        this.activePage = this.transientPage;
        break;
      case PreviewView.Orders:
        if !IsDefined(this.ordersPage) {
          this.ordersPage = PreviewDeliveries.Build(main, this.demo, this);
        };
        this.activePage = this.ordersPage;
        break;
      case PreviewView.Collection:
        this.transientPage = PreviewDeliveries.Confirm(main, this.demo.FindOrder(this.pendingOrder), this);
        this.activePage = this.transientPage;
        break;
    };
    this.activePage.SetVisible(true);
    this.UpdateHeader();
  }

  private func UpdateHeader() -> Void {
    this.shell.Update(this.demo, this.series, this.Heading(), this.notice);
  }

  private func Back() -> Bool {
    switch this.view {
      case PreviewView.Detail: this.view = PreviewView.Catalogue; return true;
      case PreviewView.Delivery: this.view = PreviewView.Detail; return true;
      case PreviewView.Review: this.view = PreviewView.Delivery; return true;
      case PreviewView.Collection: this.view = PreviewView.Orders; return true;
    };
    return false;
  }

  private func DeliveryAction(action: String, id: Int32) -> Bool {
    if !Equals(this.view, PreviewView.Orders) { return false; };
    let order = this.demo.FindOrder(id);
    if !IsDefined(order) { return false; };
    if Equals(action, "advance") && order.stage < 4 {
      order.stage += 1;
      PreviewDeliveries.UpdateStage(this.ordersPage.content, order);
      this.notice = order.stage == 4 ? "Order ready to collect" : "Delivery progress updated";
      return true;
    };
    if Equals(action, "collect") && order.stage == 4 {
      this.pendingOrder = id;
      this.view = PreviewView.Collection;
      return true;
    };
    return false;
  }

  private func Route(action: String, value: Int32) -> Bool {
    switch action {
      case "series":
        if value < -1 || value >= ArraySize(this.demo.series) { return false; };
        this.series = value;
        this.view = PreviewView.Catalogue;
        return true;
      case "product":
        if NotEquals(this.view, PreviewView.Catalogue) { return false; };
        let items = this.series < 0 ? this.demo.products : this.ActiveSeries().products;
        if value < 0 || value >= ArraySize(items) { return false; };
        if this.product != items[value] {
          if IsDefined(this.detailPage) { this.detailPage.Remove(); };
          this.detailPage = null;
          if IsDefined(this.deliveryPage) { this.deliveryPage.Remove(); };
          this.deliveryPage = null;
          this.product = items[value];
        };
        this.view = PreviewView.Detail;
        return true;
      case "back":
        return this.Back();
      case "buy":
        if NotEquals(this.view, PreviewView.Detail) { return false; };
        if IsDefined(this.deliveryPage) {
          PreviewCheckout.Select(this.deliveryPage.content, this.demo, this.product, this.selectedOption, 1);
        };
        this.selectedOption = 1;
        this.view = PreviewView.Delivery;
        return true;
      case "option":
        if NotEquals(this.view, PreviewView.Delivery) || value < 0 || value >= ArraySize(this.demo.options) { return false; };
        PreviewCheckout.Select(this.deliveryPage.content, this.demo, this.product, this.selectedOption, value);
        this.selectedOption = value;
        return true;
      case "review":
        if NotEquals(this.view, PreviewView.Delivery) || this.product.price + this.demo.options[this.selectedOption].fee > this.demo.balance {
          return false;
        };
        this.view = PreviewView.Review;
        return true;
      case "place":
        if NotEquals(this.view, PreviewView.Review) { return false; };
        let order = this.demo.Place(this.product, this.demo.options[this.selectedOption]);
        if !IsDefined(order) { return false; };
        this.view = PreviewView.Orders;
        if IsDefined(this.ordersPage) {
          PreviewDeliveries.Refresh(this.ordersPage, this.demo, this);
          this.ordersPage.Reset();
        };
        this.notice = "Test order placed  ·  #KOV-" + IntToString(order.id);
        return true;
      case "deliveries":
        this.view = PreviewView.Orders;
        return true;
      case "advance":
      case "collect":
        return this.DeliveryAction(action, value);
      case "confirm_collect":
        if NotEquals(this.view, PreviewView.Collection) || !this.demo.Collect(this.pendingOrder) { return false; };
        PreviewDeliveries.RemoveOrder(this.ordersPage.content, this.pendingOrder);
        PreviewDeliveries.Refresh(this.ordersPage, this.demo, this);
        this.pendingOrder = 0;
        this.view = PreviewView.Orders;
        this.notice = "Test delivery collected";
        return true;
    };
    return false;
  }

  protected cb func OnPreviewRelease(event: ref<inkPointerEvent>) -> Bool {
    if event.IsConsumed() || (!event.IsAction(n"click") && !event.IsAction(n"tap")) { return false; };
    let widget = event.GetCurrentTarget();
    if !IsDefined(widget) { widget = event.GetTarget(); };
    if !IsDefined(widget) { return false; };
    let action = NameToString(widget.GetName());
    if Equals(action, "exit") {
      event.Consume();
      this.host.KOVPreviewClose();
      return true;
    };
    let tokens = StrSplit(action, ":", false);
    if ArraySize(tokens) == 0 { return false; };
    let value = ArraySize(tokens) == 2 ? StringToInt(tokens[1], -2) : -2;
    let actionName = tokens[0];
    if (Equals(actionName, "series") && Equals(this.view, PreviewView.Catalogue) && value == this.series)
        || (Equals(actionName, "deliveries") && Equals(this.view, PreviewView.Orders))
        || (Equals(actionName, "option") && Equals(this.view, PreviewView.Delivery) && value == this.selectedOption) {
      event.Consume();
      return true;
    };
    let previousNotice = this.notice;
    this.notice = "";
    if !this.Route(actionName, value) {
      this.notice = previousNotice;
      return false;
    };
    event.Consume();
    if Equals(actionName, "advance") {
      this.UpdateHeader();
      return true;
    };
    if NotEquals(actionName, "option") {
      PreviewInk.Hover(event, false);
      this.ShowPage();
    };
    return true;
  }

  protected cb func OnPreviewWheel(event: ref<inkPointerEvent>) -> Bool {
    if this.shell.rail.OnWheel(event) { return true; };
    return this.activePage.OnWheel(event);
  }

  protected cb func OnPreviewHover(event: ref<inkPointerEvent>) -> Bool { return PreviewInk.Hover(event, true); }
  protected cb func OnPreviewHoverOut(event: ref<inkPointerEvent>) -> Bool { return PreviewInk.Hover(event, false); }
}

@addField(BrowserController)
private let kovPreviewRoot: ref<inkCanvas>;

@addField(BrowserController)
private let kovPreviewLauncher: ref<inkCanvas>;

@addField(BrowserController)
private let kovPreviewSession: ref<PreviewSession>;

@addField(BrowserController)
private let kovPreviewHiddenWidgets: array<wref<inkWidget>>;

@addField(BrowserController)
private let kovPreviewPreviousAddress: String;

@wrapMethod(BrowserController)
private final func LoadWebPage(const address: script_ref<String>) {
  if Equals(Deref(address), PreviewSession.Address()) {
    this.KOVPreviewOpen();
    return;
  };
  this.KOVPreviewClose();
  this.KOVPreviewRemoveLauncher();
  wrappedMethod(address);
  // Opening the same directory twice can skip the asynchronous spawn callback.
  if Equals(Deref(address), "NETdir://ncity.pub") { this.KOVPreviewOfferLauncher(); };
}

@wrapMethod(BrowserController)
protected cb func OnPageSpawned(widget: ref<inkWidget>, userData: ref<IScriptable>) -> Bool {
  let result = wrappedMethod(widget, userData);
  this.KOVPreviewOfferLauncher();
  return result;
}

@wrapMethod(BrowserGameController)
protected cb func OnUninitialize() -> Bool {
  let browser = inkWidgetRef.GetController(this.m_logicControllerRef) as BrowserController;
  if IsDefined(browser) {
    browser.KOVPreviewClose();
    browser.KOVPreviewRemoveLauncher();
  };
  return wrappedMethod();
}

@addMethod(BrowserController)
private final func KOVPreviewOfferLauncher() -> Void {
  if IsDefined(this.kovPreviewSession) || IsDefined(this.kovPreviewLauncher) || this.KOVPreviewHasFrameworkEntry()
      || !IsDefined(this.m_currentPage) || IsDefined(this.m_webPageSpawnRequest)
      || !IsDefined(this.m_currentRequestedPage) || NotEquals(this.m_currentRequestedPage.GetAddress(), "NETdir://ncity.pub") {
    return;
  };
  let parent = inkWidgetRef.Get(this.m_pageContentRoot) as inkCompoundWidget;
  if !IsDefined(parent) { return; };
  let launcher = PreviewInk.Frame(parent, 0.0, 0.0, 372.0, 68.0, PreviewStyle.White(), PreviewStyle.Soft());
  launcher.SetName(n"kov_preview_launcher");
  launcher.SetAnchor(inkEAnchor.TopRight);
  launcher.SetAnchorPoint(1.0, 0.0);
  launcher.SetMargin(0.0, 14.0, 22.0, 0.0);
  PreviewInk.Text(launcher, "KOV STOREFRONT PREVIEW", 30, 0.0, 0.0, 372.0, 68.0, PreviewStyle.White(), true,
    textHorizontalAlignment.Center);
  PreviewInk.Action(launcher, n"kov_preview_launcher", this, n"OnKOVPreviewLaunch");
  this.kovPreviewLauncher = launcher;
}

@addMethod(BrowserController)
public final func KOVPreviewRemoveLauncher() -> Void {
  if !IsDefined(this.kovPreviewLauncher) { return; };
  let parent = this.kovPreviewLauncher.GetParentWidget() as inkCompoundWidget;
  if IsDefined(parent) { parent.RemoveChild(this.kovPreviewLauncher); };
  this.kovPreviewLauncher = null;
}

@addMethod(BrowserController)
private cb func OnKOVPreviewLaunch(event: ref<inkPointerEvent>) -> Bool {
  if !event.IsAction(n"click") && !event.IsAction(n"tap") { return false; };
  event.Consume();
  this.LoadWebPage(PreviewSession.Address());
  return true;
}

@addMethod(BrowserController)
private cb func OnPreviewHover(event: ref<inkPointerEvent>) -> Bool { return PreviewInk.Hover(event, true); }

@addMethod(BrowserController)
private cb func OnPreviewHoverOut(event: ref<inkPointerEvent>) -> Bool { return PreviewInk.Hover(event, false); }

@addMethod(BrowserController)
private final func KOVPreviewOpen() -> Void {
  if IsDefined(this.kovPreviewSession) || !IsDefined(this.m_currentPage) || IsDefined(this.m_webPageSpawnRequest)
      || !IsDefined(this.m_currentRequestedPage) || NotEquals(this.m_currentRequestedPage.GetAddress(), "NETdir://ncity.pub") {
    return;
  };
  let parent = inkWidgetRef.Get(this.m_pageContentRoot) as inkCompoundWidget;
  if !IsDefined(parent) { return; };
  let size = parent.GetSize();
  if size.X <= 1.0 || size.Y <= 1.0 { size = parent.GetDesiredSize(); };
  if size.X <= 1.0 || size.Y <= 1.0 { size = this.m_currentPage.GetSize(); };
  if size.X <= 1.0 || size.Y <= 1.0 {
    ScriptLogWarning("[KOV Storefront Preview] Browser content viewport has no usable size.");
    return;
  };
  let scale = PreviewShell.ScaleFor(size);
  this.kovPreviewPreviousAddress = this.m_currentRequestedPage.GetAddress();
  let childIndex = 0;
  while childIndex < parent.GetNumChildren() {
    let child = parent.GetWidgetByIndex(childIndex);
    if IsDefined(child) && child.IsVisible() {
      ArrayPush(this.kovPreviewHiddenWidgets, child);
      child.SetVisible(false);
    };
    childIndex += 1;
  };
  let root = PreviewInk.Canvas(parent, 0.0, 0.0, size.X, size.Y);
  root.SetAnchor(inkEAnchor.Fill);
  this.kovPreviewRoot = root;
  let bg = PreviewInk.Rect(root, 0.0, 0.0, size.X, size.Y, PreviewStyle.Background());
  bg.SetAnchor(inkEAnchor.Fill);
  // Derive both axes from the measured viewport and apply a uniform Ink scale.
  let artboard = PreviewInk.Canvas(root, 0.0, 0.0, size.X / scale, size.Y / scale);
  artboard.SetRenderTransformPivot(Vector2(0.0, 0.0));
  artboard.SetScale(Vector2(scale, scale));
  inkTextRef.SetText(this.m_addressText, PreviewSession.Address());
  this.kovPreviewSession = new PreviewSession();
  this.kovPreviewSession.Init(this, artboard);
  this.RegisterToGlobalInputCallback(n"OnPostOnRelative", this.kovPreviewSession, n"OnPreviewWheel");
}

@addMethod(BrowserController)
public final func KOVPreviewClose() -> Void {
  if !IsDefined(this.kovPreviewRoot) { return; };
  if IsDefined(this.kovPreviewSession) {
    this.UnregisterFromGlobalInputCallback(n"OnPostOnRelative", this.kovPreviewSession, n"OnPreviewWheel");
  };
  let parent = this.kovPreviewRoot.GetParentWidget() as inkCompoundWidget;
  if IsDefined(parent) { parent.RemoveChild(this.kovPreviewRoot); };
  for widget in this.kovPreviewHiddenWidgets {
    if IsDefined(widget) && widget.GetParentWidget() == parent { widget.SetVisible(true); };
  };
  ArrayClear(this.kovPreviewHiddenWidgets);
  inkTextRef.SetText(this.m_addressText, this.kovPreviewPreviousAddress);
  this.kovPreviewRoot = null;
  this.kovPreviewPreviousAddress = "";
  this.kovPreviewSession = null;
}

