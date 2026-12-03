module KOV.Core

public enum KOVStorefrontView {
  Catalogue = 0,
  Details = 1,
  Categories = 2,
  Orders = 3,
  Settings = 4,
  SeriesInfo = 5
}

public class KOVStorefront extends IScriptable {
  private let host: wref<BrowserController>;
  private let store: wref<KOVOrderStore>;
  private let computer: wref<Computer>;
  private let registry: ref<KOVStorefrontCatalogue>;
  private let main: wref<inkCanvas>;
  private let title: wref<inkText>;
  private let status: wref<inkText>;
  private let balance: wref<inkText>;
  private let selectedEntry: wref<inkCanvas>;
  private let rail: ref<KOVStorefrontScroll>;
  private let page: ref<KOVStorefrontScroll>;
  private let browse: ref<KOVStorefrontScroll>;
  private let view: KOVStorefrontView;
  private let series: String;
  private let flagship: Bool;
  private let category: String;
  private let matching: array<Int32>;
  private let categories: array<String>;
  private let listPage: Int32;
  private let categoryPage: Int32;
  private let orderPage: Int32;
  private let product: Int32;
  private let tier: Int32;
  private let quote: Int64;
  private let confirmDevelopment: Bool;
  private let notice: String;

  public static func ScaleFor(size: Vector2) -> Float {
    return MinF(size.X / 1080.0, size.Y / 760.0);
  }

  public func Init(host: ref<BrowserController>, root: ref<inkCanvas>, store: ref<KOVOrderStore>, computer: wref<Computer>) -> Void {
    this.host = host;
    this.store = store;
    this.computer = computer;
    this.registry = new KOVStorefrontCatalogue();
    this.registry.Load();
    this.BuildShell(root);
    this.SelectCollection("", false);
    this.Show();
  }

  public func DiscardQuote() -> Void {
    if this.quote > 0l && IsDefined(this.store) { this.store.DiscardQuote(this.quote); };
    this.quote = 0l;
  }

  private func BuildShell(root: ref<inkCanvas>) -> Void {
    let white = KOVStorefrontStyle.White();
    let bg = KOVStorefrontStyle.Background();
    let muted = KOVStorefrontStyle.Muted();
    let railWidth = ClampF(root.GetWidth() * 0.17, 220.0, 280.0);
    let mainX = railWidth + 10.0;
    let panelHeight = root.GetHeight() - 98.0;
    let brand = KOVStorefrontInk.Frame(root, 4.0, 4.0, railWidth, 84.0, white, bg);
    KOVStorefrontInk.Text(brand, "CYBERWARE", 32, 18.0, 6.0, railWidth - 36.0, 43.0, white, true);
    KOVStorefrontInk.Text(brand, "NETdir", 18, 19.0, 51.0, railWidth - 38.0, 26.0, muted, false);
    let exitX = root.GetWidth() - 112.0;
    let ordersX = exitX - 138.0;
    let headerWidth = ordersX - mainX - 6.0;
    let header = KOVStorefrontInk.Frame(root, mainX, 4.0, headerWidth, 84.0, white, bg);
    this.title = KOVStorefrontInk.Text(header, "", 28, 20.0, 8.0, headerWidth - 214.0, 39.0, white, true);
    this.status = KOVStorefrontInk.Text(header, "", 20, 20.0, 47.0, headerWidth - 214.0, 27.0, muted, false);
    this.balance = KOVStorefrontInk.Text(header, "", 31, headerWidth - 188.0, 6.0, 168.0, 39.0,
      white, true, textHorizontalAlignment.Right);
    if IsDefined(this.store) && this.store.DevelopmentAvailable() {
      KOVStorefrontInk.Button(header, "Playtest settings", n"settings", headerWidth - 188.0, 44.0, 168.0, 31.0, this);
    };
    KOVStorefrontInk.Button(root, "DELIVERIES", n"orders", ordersX, 4.0, 132.0, 84.0, this);
    KOVStorefrontInk.Button(root, "NETdir", n"exit", exitX, 4.0, 108.0, 84.0, this);

    let sidebar = KOVStorefrontInk.Frame(root, 4.0, 94.0, railWidth, panelHeight, white, bg);
    KOVStorefrontInk.Grid(sidebar);
    let count = ArraySize(this.registry.series);
    this.rail = KOVStorefrontScroll.Build(sidebar, 12.0, 12.0, railWidth - 24.0, panelHeight - 24.0,
      Cast<Float>(count + 2) * 72.0 - 8.0);
    this.RailEntry("All cyberware", "", "", 0, n"all");
    this.RailEntry("Flagships", "", "", 1, n"flagships");
    let i = 0;
    while i < count {
      let series = this.registry.series[i];
      this.RailEntry(series.name, series.branding, series.artwork, i + 2, StringToName("series:" + series.id));
      i += 1;
    };
    this.main = KOVStorefrontInk.Frame(root, mainX, 94.0, root.GetWidth() - mainX - 4.0, panelHeight, white, bg);
    KOVStorefrontInk.Grid(this.main);
  }

  private func RailEntry(name: String, branding: String, artwork: String, row: Int32, action: CName) -> Void {
    let content = this.rail.content;
    let width = content.GetWidth();
    let chip = KOVStorefrontInk.Frame(content, 0.0, Cast<Float>(row) * 72.0, width, 64.0,
      KOVStorefrontStyle.Edge(), KOVStorefrontStyle.Soft());
    let left = row < 2 ? 14.0 : 55.0;
    if row >= 2 { KOVStorefrontArtwork.Draw(chip, artwork, 12.0, 14.0, 36.0); };
    let hasBranding = NotEquals(branding, "");
    KOVStorefrontInk.Text(chip, name, 21, left, hasBranding ? 6.0 : 0.0, width - left - 10.0,
      hasBranding ? 29.0 : 64.0, KOVStorefrontStyle.White(), true, textHorizontalAlignment.Left, !hasBranding);
    if hasBranding {
      KOVStorefrontInk.Text(chip, branding, 16, left, 36.0,
        width - left - 10.0, 21.0, KOVStorefrontStyle.Muted(), false);
    };
    KOVStorefrontInk.Action(chip, action, this);
  }

  private func SelectCollection(id: String, flagship: Bool) -> Void {
    this.series = id;
    this.flagship = flagship;
    if IsDefined(this.selectedEntry) {
      this.selectedEntry.GetWidget(n"storefront_fill").SetTintColor(KOVStorefrontStyle.Soft());
      this.selectedEntry.GetWidget(n"storefront_border").SetTintColor(KOVStorefrontStyle.Edge());
    };
    let action = Equals(id, "") ? (flagship ? n"flagships" : n"all") : StringToName("series:" + id);
    this.selectedEntry = this.rail.content.GetWidget(action) as inkCanvas;
    let series = this.registry.FindSeries(id);
    let accent = IsDefined(series) ? series.accent : KOVStorefrontStyle.White();
    this.selectedEntry.GetWidget(n"storefront_fill").SetTintColor(KOVStorefrontStyle.Mix(accent, 0.22));
    this.selectedEntry.GetWidget(n"storefront_border").SetTintColor(
      HDRColor(0.27 + accent.Red * 0.73, 0.27 + accent.Green * 0.73, 0.27 + accent.Blue * 0.73, 1.0));

    this.category = "";
    this.categories = this.registry.Categories(id, flagship);
    this.ApplyFilter();
  }

  private func ApplyFilter() -> Void {
    this.matching = this.registry.Filter(this.series, this.flagship, this.category);
    this.listPage = 0;
    this.InvalidateCatalogue();
  }

  private func InvalidateCatalogue() -> Void {
    if IsDefined(this.browse) {
      if this.page == this.browse { this.page = null; };
      this.browse.Remove();
      this.browse = null;
    };
  }

  private func Show() -> Void {
    if IsDefined(this.page) {
      if this.page == this.browse {
        this.page.SetVisible(false);
      } else {
        this.page.Remove();
      };
    };
    let series = this.registry.FindSeries(this.series);
    let heading = IsDefined(series) ? series.name : (this.flagship ? "Flagships" : "All cyberware");
    let branding = IsDefined(series) ? series.branding : "";
    switch this.view {
      case KOVStorefrontView.Catalogue:
        if !IsDefined(this.browse) {
          this.browse = this.BuildCatalogue(heading, series);
        };
        this.page = this.browse;
        this.page.SetVisible(true);
        break;
      case KOVStorefrontView.Details:
        let productSeries = this.registry.FindSeries(KOV_ProductField(this.product, "series"));
        heading = productSeries.name;
        branding = productSeries.branding;
        this.page = this.BuildDetail(productSeries);
        break;
      case KOVStorefrontView.Categories:
        this.page = this.BuildCategories();
        break;
      case KOVStorefrontView.Orders:
        heading = "Deliveries";
        branding = "";
        this.page = this.BuildOrders();
        break;
      case KOVStorefrontView.Settings:
        heading = "Playtest settings";
        branding = "";
        this.page = this.BuildSettings();
        break;
      case KOVStorefrontView.SeriesInfo:
        this.page = this.BuildSeriesInfo(series);
        break;
    };
    this.title.SetText(heading);
    this.status.SetText(Equals(this.notice, "") ? branding : this.notice);
    let funds = IsDefined(this.store) ? this.store.DisplayFunds() : -1;
    this.balance.SetText(funds >= 0 ? KOVStorefrontInk.Ed(funds) : "");
  }

  private func Page(height: Float) -> ref<KOVStorefrontScroll> {
    return KOVStorefrontScroll.Build(this.main, 20.0, 14.0, this.main.GetWidth() - 40.0,
      this.main.GetHeight() - 28.0, height);
  }

  private func FlowPage(headerHeight: Float) -> ref<KOVStorefrontScroll> {
    return KOVStorefrontScroll.BuildFlow(this.main, 20.0, 14.0, this.main.GetWidth() - 40.0,
      this.main.GetHeight() - 28.0, headerHeight);
  }

  private func Heading(parent: ref<inkCanvas>, title: String, subtitle: String) -> Void {
    let width = parent.GetWidth();
    KOVStorefrontInk.Text(parent, title, 43, 0.0, 0.0, width, 53.0, KOVStorefrontStyle.White(), true);
    KOVStorefrontInk.Text(parent, subtitle, 21, 0.0, 53.0, width, 50.0, KOVStorefrontStyle.Muted(),
      false, textHorizontalAlignment.Left, true);
  }

  private func BuildCatalogue(heading: String, series: ref<KOVStorefrontSeries>) -> ref<KOVStorefrontScroll> {
    let width = this.main.GetWidth() - 40.0;
    let gap = 14.0;
    let columns = Clamp(Cast<Int32>((width + gap) / 304.0), 1, 4);
    let cardWidth = (width - Cast<Float>(columns - 1) * gap) / Cast<Float>(columns);
    let cardHeight = ClampF(cardWidth * 0.68, 242.0, 318.0);
    let first = this.listPage * 24;
    let count = Min(24, ArraySize(this.matching) - first);
    let rows = (count + columns - 1) / columns;
    let page = this.Page(MaxF(205.0, 154.0 + Cast<Float>(rows) * (cardHeight + gap) - gap));
    let content = page.content;
    let description = IsDefined(series) ? series.description : "";
    this.Heading(content, heading, description);
    if NotEquals(description, "") {
      KOVStorefrontInk.Button(content, "Series information", n"series-info", 272.0, 104.0, 190.0, 40.0, this);
    };
    if ArraySize(this.categories) > 1 {
      let label = KOVStorefrontCatalogue.Category(this.category);
      KOVStorefrontInk.Button(content, "Category: " + label, n"categories", 0.0, 104.0, 260.0, 40.0, this);
    };
    if this.listPage > 0 {
      KOVStorefrontInk.Button(content, "Previous", n"list-prev", width - 232.0, 104.0, 110.0, 40.0, this);
    };
    if first + count < ArraySize(this.matching) {
      KOVStorefrontInk.Button(content, "Next", n"list-next", width - 110.0, 104.0, 110.0, 40.0, this);
    };
    if count == 0 {
      let message = KOV_SeriesCount() == 0 ? "No cyberware series are installed." : "No products in this selection.";
      KOVStorefrontInk.Text(content, message, 25, 0.0, 154.0, width, 45.0, KOVStorefrontStyle.Muted(), false);
    };
    let i = 0;
    while i < count {
      this.Card(content, this.matching[first + i], Cast<Float>(i % columns) * (cardWidth + gap),
        154.0 + Cast<Float>(i / columns) * (cardHeight + gap), cardWidth, cardHeight);
      i += 1;
    };
    return page;
  }

  private func Card(parent: ref<inkCanvas>, index: Int32, x: Float, y: Float, width: Float, height: Float) -> Void {
    let series = this.registry.FindSeries(KOV_ProductField(index, "series"));
    let card = KOVStorefrontInk.Frame(parent, x, y, width, height, KOVStorefrontStyle.Edge(), KOVStorefrontStyle.Soft());
    let artHeight = height - 122.0;
    let art = KOVStorefrontInk.Frame(card, 12.0, 12.0, width - 24.0, artHeight,
      KOVStorefrontStyle.Edge(), KOVStorefrontStyle.Mix(series.accent, 0.10));
    let size = artHeight - 16.0;
    KOVStorefrontArtwork.Draw(art, KOV_ProductField(index, "artwork"), (art.GetWidth() - size) * 0.5,
      8.0, size, series.artwork);
    if Equals(KOV_ProductField(index, "flagship"), "true") {
      KOVStorefrontInk.Text(card, "FLAGSHIP", 17, 20.0, 17.0, width - 40.0, 24.0, KOVStorefrontStyle.White(), true);
    };
    KOVStorefrontInk.Rect(card, 14.0, artHeight + 20.0, 3.0, 33.0, series.accent);
    KOVStorefrontInk.Text(card, KOVStorefrontCatalogue.Title(index), 25,
      24.0, artHeight + 15.0, width - 38.0, 52.0, KOVStorefrontStyle.White(), true, textHorizontalAlignment.Left, true);
    let category = KOVStorefrontCatalogue.Category(KOV_ProductField(index, "category"));
    let label = Equals(this.series, "") ? series.name + "  ·  " + category : category;
    KOVStorefrontInk.Text(card, label, 18, 24.0, artHeight + 67.0, width - 38.0, 22.0,
      KOVStorefrontStyle.Muted(), false);
    let available = KOV_ProductAvailable(index);
    let iconic = KOV_ProductIconic(index);
    KOVStorefrontInk.Text(card, available ? KOVStorefrontCatalogue.Quality(iconic, 0) : "Unavailable", 18,
      16.0, height - 33.0, width - 146.0, 28.0, KOVStorefrontStyle.Muted(), false);
    if available {
      KOVStorefrontInk.Text(card, KOVStorefrontInk.Ed(KOV_ProductPrice(index)), 25,
        width - 142.0, height - 37.0, 126.0, 35.0, KOVStorefrontStyle.White(), true, textHorizontalAlignment.Right);
    };
    KOVStorefrontInk.Action(card, StringToName("product:" + IntToString(index)), this);
  }

  private func BuildCategories() -> ref<KOVStorefrontScroll> {
    let width = this.main.GetWidth() - 40.0;
    let columns = Max(1, Cast<Int32>((width + 10.0) / 250.0));
    let count = ArraySize(this.categories);
    let first = this.categoryPage * 36;
    let shown = Min(36, count - first);
    let rows = (shown + columns - 1) / columns;
    let page = this.Page(112.0 + Cast<Float>(rows) * 58.0);
    let content = page.content;
    let cell = (width - Cast<Float>(columns - 1) * 10.0) / Cast<Float>(columns);
    this.Heading(content, "Categories", "");
    KOVStorefrontInk.Button(content, "BACK", n"back", 0.0, 58.0, 120.0, 42.0, this);
    if this.categoryPage > 0 {
      KOVStorefrontInk.Button(content, "Previous", n"category-more:-1", width - 232.0, 58.0, 110.0, 42.0, this);
    };
    if first + shown < count {
      KOVStorefrontInk.Button(content, "Next", n"category-more:1", width - 110.0, 58.0, 110.0, 42.0, this);
    };
    let i = 0;
    while i < shown {
      let category = this.categories[first + i];
      KOVStorefrontInk.Button(content, KOVStorefrontCatalogue.Category(category),
        StringToName("category:" + IntToString(first + i)), Cast<Float>(i % columns) * (cell + 10.0),
        112.0 + Cast<Float>(i / columns) * 58.0, cell, 48.0, this, Equals(this.category, category));
      i += 1;
    };
    return page;
  }

  private func BuildDetail(series: ref<KOVStorefrontSeries>) -> ref<KOVStorefrontScroll> {
    let scroll = this.FlowPage(336.0);
    let page = scroll.content;
    let width = page.GetWidth();
    let artWidth = ClampF(width * 0.39, 260.0, 495.0);
    let art = KOVStorefrontInk.Frame(page, 0.0, 0.0, artWidth, 322.0,
      KOVStorefrontStyle.Edge(), KOVStorefrontStyle.Mix(series.accent, 0.12));
    let size = MinF(artWidth - 24.0, 298.0);
    KOVStorefrontArtwork.Draw(art, KOV_ProductField(this.product, "artwork"),
      (artWidth - size) * 0.5, (322.0 - size) * 0.5, size, series.artwork);
    let infoWidth = width - artWidth - 20.0;
    let info = KOVStorefrontInk.Canvas(page, artWidth + 20.0, 0.0, infoWidth, 322.0);
    let metadata = KOVStorefrontCatalogue.Category(KOV_ProductField(this.product, "category")) + "  /  "
      + KOV_ProductField(this.product, "code");
    if Equals(KOV_ProductField(this.product, "flagship"), "true") { metadata += "  ·  Flagship"; };
    KOVStorefrontInk.Rect(info, 0.0, 7.0, 3.0, 23.0, series.accent);
    KOVStorefrontInk.Text(info, metadata, 21, 12.0, 0.0, infoWidth - 12.0, 36.0,
      KOVStorefrontStyle.Muted(), true);
    KOVStorefrontInk.Text(info, KOVStorefrontCatalogue.Title(this.product), 38, 0.0, 36.0, infoWidth, 90.0,
      KOVStorefrontStyle.White(), true, textHorizontalAlignment.Left, true);
    let tierWidth = (infoWidth - 12.0) / 3.0;
    let iconic = KOV_ProductIconic(this.product);
    let tier = 0;
    while tier < 3 {
      KOVStorefrontInk.Button(info, KOVStorefrontCatalogue.Quality(iconic, tier),
        StringToName("tier:" + IntToString(tier)), (tierWidth + 6.0) * Cast<Float>(tier), 130.0, tierWidth, 43.0,
        this, tier == this.tier);
      tier += 1;
    };
    this.DetailPurchase(info);
    KOVStorefrontInk.Button(info, "BACK", n"back", 0.0, 268.0, 120.0, 44.0, this);
    let description = KOVStorefrontCatalogue.Localized(KOV_ProductField(this.product, "descriptionLocKey"),
      KOV_ProductField(this.product, "description"));
    scroll.AppendDescription(description);
    return scroll;
  }

  private func DetailPurchase(info: ref<inkCanvas>) -> Void {
    let width = info.GetWidth();
    if !KOV_ProductAvailable(this.product) {
      let reason = KOV_ProductField(this.product, "unavailableReason");
      if Equals(reason, "") { reason = "Required game records are unavailable."; };
      KOVStorefrontInk.Text(info, "Unavailable · " + reason, 24, 0.0, 181.0, width, 70.0,
        KOVStorefrontStyle.Muted(), true, textHorizontalAlignment.Left, true);
      return;
    };
    let price = KOV_ProductPrice(this.product);
    let quoted = IsDefined(this.store) ? this.store.QuotePrice(this.quote) : 0;
    let amount = quoted > 0 ? quoted : price;
    let label = (quoted > 0 ? "Order total  " : "") + KOVStorefrontInk.Ed(amount);
    KOVStorefrontInk.Text(info, label, 33, 0.0, 183.0, width, 43.0, KOVStorefrontStyle.White(), true);
    if !IsDefined(this.store) || !this.store.Ready() {
      KOVStorefrontInk.Text(info, "Checkout is unavailable in this session.", 21, 0.0, 225.0, width, 36.0,
        KOVStorefrontStyle.Muted(), false);
      return;
    };
    if quoted <= 0 {
      KOVStorefrontInk.Button(info, "REVIEW ORDER", n"quote", 132.0, 268.0, 220.0, 44.0, this, true);
      return;
    };
    let canConfirm = this.store.LiveEnabled() && this.store.DisplayFunds() >= quoted;
    if canConfirm {
      KOVStorefrontInk.Button(info, "CONFIRM PURCHASE", n"checkout", 132.0, 268.0, 182.0, 44.0, this, true);
    } else {
      let message = this.store.LiveEnabled() ? "Insufficient funds or balance unavailable." : "Transactions are disabled.";
      KOVStorefrontInk.Text(info, message, 22, 0.0, 225.0, width, 34.0, KOVStorefrontStyle.Muted(), false);
    };
    KOVStorefrontInk.Button(info, "CANCEL QUOTE", n"cancel-quote", canConfirm ? 326.0 : 132.0,
      268.0, 132.0, 44.0, this);
  }

  private func BuildSeriesInfo(series: ref<KOVStorefrontSeries>) -> ref<KOVStorefrontScroll> {
    let scroll = this.FlowPage(154.0);
    let page = scroll.content;
    this.Heading(page, series.name, series.branding);
    KOVStorefrontInk.Button(page, "BACK", n"back", 0.0, 104.0, 120.0, 44.0, this);
    scroll.AppendDescription(series.description);
    return scroll;
  }

  private func BuildOrders() -> ref<KOVStorefrontScroll> {
    let count = IsDefined(this.store) && this.store.Ready() ? this.store.OrderCount() : 0;
    let first = this.orderPage * 12;
    let shown = Min(12, count - first);
    let page = this.Page(112.0 + MaxF(85.0, Cast<Float>(shown) * 118.0));
    let content = page.content;
    let width = content.GetWidth();
    this.Heading(content, "DELIVERIES", "");
    KOVStorefrontInk.Button(content, "BACK", n"back", 0.0, 58.0, 120.0, 42.0, this);
    KOVStorefrontInk.Button(content, "Refresh", n"refresh", 132.0, 58.0, 120.0, 42.0, this);
    if this.orderPage > 0 {
      KOVStorefrontInk.Button(content, "Previous", n"orders-prev", width - 232.0, 58.0, 110.0, 42.0, this);
    };
    if first + shown < count {
      KOVStorefrontInk.Button(content, "Next", n"orders-next", width - 110.0, 58.0, 110.0, 42.0, this);
    };
    if count == 0 {
      let message = IsDefined(this.store) && this.store.Ready() ? "There are no orders in this save."
        : "Order history is unavailable in this session.";
      KOVStorefrontInk.Text(content, message, 25, 0.0, 112.0, width, 44.0, KOVStorefrontStyle.Muted(), false);
    };
    let i = 0;
    let states = ["Pending payment", "Paid", "Processing", "In transit", "Ready to collect", "Collected",
      "Cancelled", "Refund pending", "Refunded", "Recovery required"];
    while i < shown {
      let index = first + i;
      let status = this.store.HistoryStatus(index);
      let label = status >= 0 && status < ArraySize(states) ? states[status] : "Unavailable";
      let row = KOVStorefrontInk.Frame(content, 0.0, 112.0 + Cast<Float>(i) * 118.0, width, 106.0,
        KOVStorefrontStyle.Edge(), KOVStorefrontStyle.Soft());
      KOVStorefrontInk.Text(row, this.store.HistoryLabel(index), 28, 16.0, 5.0, width - 192.0, 42.0,
        KOVStorefrontStyle.White(), true);
      KOVStorefrontInk.Text(row, this.store.HistoryPayment(index) + "  ·  " + label, 21, 16.0, 46.0,
        width - 192.0, 30.0, KOVStorefrontStyle.Muted(), false);
      if status == 9 {
        KOVStorefrontInk.Text(row, "Effect unconfirmed. This order will not retry automatically.", 18, 16.0, 76.0,
          width - 32.0, 24.0, KOVStorefrontStyle.Muted(), false);
      };
      if status == 4 && this.store.LiveEnabled() && this.store.IsLiveOrder(index) {
        KOVStorefrontInk.Button(row, "COLLECT", StringToName("collect:" + IntToString(index)), width - 160.0, 26.0,
          144.0, 48.0, this, true);
      };
      i += 1;
    };
    return page;
  }

  private func BuildSettings() -> ref<KOVStorefrontScroll> {
    let scroll = this.Page(224.0);
    let page = scroll.content;
    let enabled = IsDefined(this.store) && this.store.LiveEnabled();
    this.Heading(page, "Playtest settings", "Live transactions change eddies and inventory. Use a disposable save.");
    KOVStorefrontInk.Button(page, "BACK", n"back", 0.0, 112.0, 120.0, 48.0, this);
    if IsDefined(this.store) && this.store.DevelopmentAvailable() {
      let label = enabled ? "Disable real effects" : (this.confirmDevelopment ? "Confirm live effects" : "Enable development transactions");
      let action = enabled ? n"disarm" : (this.confirmDevelopment ? n"arm" : n"request-arm");
      KOVStorefrontInk.Button(page, label, action, 132.0, 112.0, 310.0, 48.0, this);
    };
    return scroll;
  }

  private func Route(action: String, argument: String) -> Bool {
    let value = StringToInt(argument, -1);
    switch action {
      case "all":
      case "flagships":
      case "series":
        let id = Equals(action, "series") ? argument : "";
        let flagship = Equals(action, "flagships");
        if Equals(this.view, KOVStorefrontView.Catalogue) && Equals(this.series, id) && Equals(this.flagship, flagship) {
          return false;
        };
        this.DiscardQuote();
        if NotEquals(this.series, id) || !Equals(this.flagship, flagship) {
          this.SelectCollection(id, flagship);
        };
        this.view = KOVStorefrontView.Catalogue;
        return true;
      case "categories":
        this.categoryPage = 0;
        this.view = KOVStorefrontView.Categories;
        return true;
      case "category-more":
        this.categoryPage += value;
        return true;
      case "category":
        if value < 0 || value >= ArraySize(this.categories) { return false; };
        let category = this.categories[value];
        if NotEquals(this.category, category) {
          this.category = category;
          this.ApplyFilter();
        };
        this.view = KOVStorefrontView.Catalogue;
        return true;
      case "list-prev":
      case "list-next":
        this.listPage += Equals(action, "list-prev") ? -1 : 1;
        this.InvalidateCatalogue();
        return true;
      case "product":
        if !Equals(this.view, KOVStorefrontView.Catalogue) || !ArrayContains(this.matching, value) { return false; };
        this.product = value;
        this.tier = 0;
        this.view = KOVStorefrontView.Details;
        return true;
      case "series-info":
        this.view = KOVStorefrontView.SeriesInfo;
        return true;
      case "tier":
        if !Equals(this.view, KOVStorefrontView.Details) || value < 0 || value >= 3 || value == this.tier { return false; };
        this.DiscardQuote();
        this.tier = value;
        return true;
      case "quote":
        if !Equals(this.view, KOVStorefrontView.Details) || !IsDefined(this.store) || !KOV_ProductAvailable(this.product) {
          return false;
        };
        this.DiscardQuote();
        this.quote = this.store.Quote(KOV_ProductField(this.product, "key"), this.tier);
        if this.quote <= 0l { this.notice = "The quote could not be issued."; };
        return true;
      case "cancel-quote":
        this.DiscardQuote();
        return true;
      case "checkout":
        if !Equals(this.view, KOVStorefrontView.Details) || !IsDefined(this.store) || this.quote <= 0l { return false; };
        this.notice = this.store.CheckoutLive(this.quote, this.computer) ? "Order placed." : "Checkout could not be completed.";
        this.DiscardQuote();
        return true;
      case "orders":
        if Equals(this.view, KOVStorefrontView.Orders) { return false; };
        this.DiscardQuote();
        this.orderPage = 0;
        this.view = KOVStorefrontView.Orders;
        return true;
      case "orders-prev":
      case "orders-next":
        this.orderPage += Equals(action, "orders-prev") ? -1 : 1;
        return true;
      case "refresh":
        return Equals(this.view, KOVStorefrontView.Orders);
      case "collect":
        if !Equals(this.view, KOVStorefrontView.Orders) || !IsDefined(this.store) { return false; };
        this.notice = this.store.CollectLive(value, this.computer) ? "Item collected." : "Collection could not be completed.";
        return true;
      case "settings":
        if Equals(this.view, KOVStorefrontView.Settings) { return false; };
        this.DiscardQuote();
        this.confirmDevelopment = false;
        this.view = KOVStorefrontView.Settings;
        return true;
      case "request-arm":
        this.confirmDevelopment = true;
        return true;
      case "arm":
        if !this.confirmDevelopment || !IsDefined(this.store) { return false; };
        this.confirmDevelopment = false;
        this.notice = this.store.SetDevelopmentArmed(true, this.computer) ? "Development transactions armed."
          : "Could not arm. Check player state and journal registration.";
        return true;
      case "disarm":
        if !IsDefined(this.store) { return false; };
        this.store.SetDevelopmentArmed(false);
        this.confirmDevelopment = false;
        this.DiscardQuote();
        return true;
      case "back":
        this.DiscardQuote();
        this.view = KOVStorefrontView.Catalogue;
        return true;
    };
    return false;
  }

  protected cb func OnStorefrontRelease(event: ref<inkPointerEvent>) -> Bool {
    if event.IsConsumed() || (!event.IsAction(n"click") && !event.IsAction(n"tap")) { return false; };
    let target = event.GetCurrentTarget();
    if !IsDefined(target) { target = event.GetTarget(); };
    if !IsDefined(target) { return false; };
    let action = NameToString(target.GetName());
    event.Consume();
    if Equals(action, "exit") {
      this.host.KOVClose();
      return true;
    };
    let parts = StrSplit(action, ":", false);
    if ArraySize(parts) == 0 { return false; };
    let notice = this.notice;
    this.notice = "";
    if this.Route(parts[0], ArraySize(parts) > 1 ? parts[1] : "") {
      KOVStorefrontInk.Hover(event, false);
      this.Show();
    } else {
      this.notice = notice;
    };
    return true;
  }

  protected cb func OnStorefrontWheel(event: ref<inkPointerEvent>) -> Bool {
    if this.rail.OnWheel(event) { return true; };
    return IsDefined(this.page) && this.page.OnWheel(event);
  }

  protected cb func OnStorefrontHover(event: ref<inkPointerEvent>) -> Bool { return KOVStorefrontInk.Hover(event, true); }
  protected cb func OnStorefrontHoverOut(event: ref<inkPointerEvent>) -> Bool { return KOVStorefrontInk.Hover(event, false); }
}
