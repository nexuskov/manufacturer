module KOV.StorefrontPrototype

public class PreviewScroll extends IScriptable {
  private let area: wref<inkScrollArea>;
  private let hovered: Bool;
  private let savedPosition: Float;
  public let content: wref<inkCanvas>;

  public static func Build(parent: ref<inkCanvas>, x: Float, y: Float, width: Float,
      height: Float, contentHeight: Float) -> ref<PreviewScroll> {
    let scroll = new PreviewScroll();
    let area = new inkScrollArea();
    area.SetAnchor(inkEAnchor.TopLeft);
    area.SetMargin(x, y, 0.0, 0.0);
    area.SetSize(width, height);
    area.SetUseInternalMask(true);
    area.SetInteractive(true);
    area.SetAffectsLayoutWhenHidden(true);
    area.Reparent(parent);
    scroll.area = area;
    scroll.content = PreviewInk.Canvas(area, 0.0, 0.0, width, MaxF(height, contentHeight));
    area.RegisterToCallback(n"OnEnter", scroll, n"OnPreviewScrollEnter");
    area.RegisterToCallback(n"OnLeave", scroll, n"OnPreviewScrollLeave");
    area.RegisterToCallback(n"OnRelative", scroll, n"OnPreviewScrollRelative");
    return scroll;
  }

  public func SetVisible(visible: Bool) -> Void {
    if Equals(this.area.IsVisible(), visible) { return; };
    if !visible {
      this.savedPosition = this.area.GetVerticalScrollPosition();
      this.hovered = false;
    };
    this.area.SetVisible(visible);
    if visible { this.area.ScrollVertical(this.savedPosition); };
  }

  public func Remove() -> Void {
    this.area.UnregisterFromCallback(n"OnEnter", this, n"OnPreviewScrollEnter");
    this.area.UnregisterFromCallback(n"OnLeave", this, n"OnPreviewScrollLeave");
    this.area.UnregisterFromCallback(n"OnRelative", this, n"OnPreviewScrollRelative");
    let parent = this.area.GetParentWidget() as inkCompoundWidget;
    if IsDefined(parent) { parent.RemoveChild(this.area); };
  }

  public func Reset() -> Void {
    this.savedPosition = 0.0;
    this.area.ScrollVertical(0.0);
  }

  public func SetContentHeight(height: Float) -> Void {
    this.content.SetHeight(MaxF(this.area.GetHeight(), height));
  }

  private func OwnsPointer(target: wref<inkWidget>) -> Bool {
    if !IsDefined(target) { return this.hovered; };
    let widget = target;
    while IsDefined(widget) {
      if widget == this.area { return true; };
      widget = widget.GetParentWidget();
    };
    return false;
  }

  public func OnWheel(event: ref<inkPointerEvent>) -> Bool {
    if !this.area.IsVisible() || event.IsHandled() || event.IsConsumed()
        || !event.IsAction(n"mouse_wheel") || !this.OwnsPointer(event.GetTarget()) {
      return false;
    };
    let contentSize = this.area.GetContentSize();
    let viewportSize = this.area.GetViewportSize();
    let range = contentSize.Y - viewportSize.Y;
    if range <= 0.0 { return false; };
    let position = this.area.GetVerticalScrollPosition();
    this.area.ScrollVertical(ClampF(position - event.GetAxisData() * 112.0 / range, 0.0, 1.0));
    event.Handle();
    return true;
  }

  protected cb func OnPreviewScrollRelative(event: ref<inkPointerEvent>) -> Bool {
    return this.OnWheel(event);
  }

  protected cb func OnPreviewScrollEnter(event: ref<inkPointerEvent>) -> Bool {
    this.hovered = true;
    return false;
  }

  protected cb func OnPreviewScrollLeave(event: ref<inkPointerEvent>) -> Bool {
    this.hovered = false;
    return false;
  }
}

public class PreviewShell extends IScriptable {
  public let rail: ref<PreviewScroll>;
  public let main: wref<inkCanvas>;
  private let pathLabel: wref<inkText>;
  private let statusLabel: wref<inkText>;
  private let balanceLabel: wref<inkText>;
  private let orderCount: wref<inkText>;
  private let entries: array<wref<inkCanvas>>;
  private let selectedSeries: Int32;

  public static func ScaleFor(size: Vector2) -> Float {
    // Preserve readable type and a minimum layout width, while shorter pages scroll.
    return MinF(size.X / 1080.0, size.Y / 760.0);
  }

  public static func Build(root: ref<inkCanvas>, demo: ref<PreviewDemo>, receiver: ref<IScriptable>) -> ref<PreviewShell> {
    let shell = new PreviewShell();
    let railWidth = ClampF(root.GetWidth() * 0.17, 220.0, 280.0);
    let mainX = railWidth + 10.0;
    let panelHeight = root.GetHeight() - 98.0;
    shell.Header(root, mainX, railWidth, receiver);
    shell.BuildRail(root, railWidth, panelHeight, demo, receiver);
    shell.main = PreviewInk.Frame(root, mainX, 94.0, root.GetWidth() - mainX - 4.0, panelHeight,
      PreviewStyle.White(), PreviewStyle.Background());
    PreviewShell.Grid(shell.main);
    return shell;
  }

  private static func Grid(parent: ref<inkCanvas>) -> Void {
    let width = parent.GetWidth();
    let height = parent.GetHeight();
    let color = PreviewStyle.Mix(PreviewStyle.White(), 0.025);
    let pos = 20.0;
    while pos < width - 18.0 {
      PreviewInk.Rect(parent, pos, 18.0, 1.0, height - 36.0, color);
      pos += 32.0;
    };
    pos = 20.0;
    while pos < height - 18.0 {
      PreviewInk.Rect(parent, 18.0, pos, width - 36.0, 1.0, color);
      pos += 32.0;
    };
  }

  private func Header(root: ref<inkCanvas>, mainX: Float, railWidth: Float, receiver: ref<IScriptable>) -> Void {
    let white = PreviewStyle.White();
    let bg = PreviewStyle.Background();
    let brand = PreviewInk.Frame(root, 4.0, 4.0, railWidth, 84.0, white, bg);
    PreviewInk.Text(brand, "KOV", 49, 18.0, 3.0, railWidth - 36.0, 54.0, white, true);
    PreviewInk.Text(brand, "M A N U F A C T U R E R", 15, 20.0, 55.0, railWidth - 40.0, 20.0,
      PreviewStyle.Muted(), true);
    let exitX = root.GetWidth() - 112.0;
    let deliveriesX = exitX - 138.0;
    let headerWidth = deliveriesX - mainX - 6.0;
    let header = PreviewInk.Frame(root, mainX, 4.0, headerWidth, 84.0, white, bg);
    this.pathLabel = PreviewInk.Text(header, "", 25, 20.0, 9.0, headerWidth - 224.0, 35.0, white, true);
    this.statusLabel = PreviewInk.Text(header, "", 19, 20.0, 45.0, headerWidth - 224.0, 25.0,
      PreviewStyle.Muted(), false);
    this.balanceLabel = PreviewInk.Text(header, "", 39, headerWidth - 196.0, 6.0, 176.0, 47.0,
      white, true, textHorizontalAlignment.Right);
    PreviewInk.Text(header, "SIMULATED BALANCE", 15, headerWidth - 196.0, 54.0, 176.0, 20.0,
      PreviewStyle.Muted(), true, textHorizontalAlignment.Right);
    let deliveries = PreviewInk.Frame(root, deliveriesX, 4.0, 132.0, 84.0, white, bg);
    PreviewInk.Text(deliveries, "DELIVERIES", 18, 0.0, 8.0, 132.0, 25.0, white, true, textHorizontalAlignment.Center);
    this.orderCount = PreviewInk.Text(deliveries, "", 36, 0.0, 32.0, 132.0, 42.0,
      white, true, textHorizontalAlignment.Center);
    PreviewInk.Action(deliveries, n"deliveries", receiver);
    PreviewInk.Button(root, "NETdir", n"exit", exitX, 4.0, 108.0, 84.0, receiver);
  }

  private func BuildRail(root: ref<inkCanvas>, width: Float, height: Float, demo: ref<PreviewDemo>,
      receiver: ref<IScriptable>) -> Void {
    let frame = PreviewInk.Frame(root, 4.0, 94.0, width, height, PreviewStyle.White(), PreviewStyle.Background());
    PreviewShell.Grid(frame);
    this.rail = PreviewScroll.Build(frame, 12.0, 12.0, width - 24.0, height - 24.0,
      Cast<Float>(ArraySize(demo.series) + 1) * 72.0 - 8.0);
    this.AddEntry(demo.all, -1, receiver);
    let i = 0;
    while i < ArraySize(demo.series) {
      this.AddEntry(demo.series[i], i, receiver);
      i += 1;
    };
    this.selectedSeries = -1;
    this.TintEntry(this.entries[0], demo.all.accent, true);
  }

  private func AddEntry(series: ref<PreviewSeries>, index: Int32, receiver: ref<IScriptable>) -> Void {
    let width = this.rail.content.GetWidth();
    let card = PreviewInk.Frame(this.rail.content, 0.0, Cast<Float>(index + 1) * 72.0, width, 64.0,
      PreviewStyle.Edge(), PreviewStyle.Background());
    if IsNameValid(series.iconPart) {
      PreviewInk.Image(card, series.iconAtlas, series.iconPart, 12.0, 16.0, 32.0, 32.0, series.accent);
    };
    PreviewInk.Text(card, series.label, 23, 54.0, 7.0, width - 64.0, 26.0, PreviewStyle.White(), true);
    PreviewInk.Text(card, series.tag, 17, 54.0, 33.0, width - 64.0, 22.0, PreviewStyle.Muted(), false);
    PreviewInk.Action(card, StringToName("series:" + IntToString(index)), receiver);
    ArrayPush(this.entries, card);
  }

  private func TintEntry(card: ref<inkCanvas>, accent: HDRColor, selected: Bool) -> Void {
    card.GetWidget(n"preview_fill").SetTintColor(selected ? PreviewStyle.Mix(accent, 0.22) : PreviewStyle.Background());
    card.GetWidget(n"preview_border").SetTintColor(selected ? accent : PreviewStyle.Edge());
  }

  public func Update(demo: ref<PreviewDemo>, series: Int32, path: String, notice: String) -> Void {
    this.pathLabel.SetText(path);
    this.statusLabel.SetText(Equals(notice, "") ? "NETdir  /  Storefront preview" : notice);
    this.balanceLabel.SetText(PreviewInk.Ed(demo.balance));
    this.orderCount.SetText(IntToString(ArraySize(demo.orders)));
    if this.selectedSeries != series {
      this.TintEntry(this.entries[this.selectedSeries + 1], PreviewStyle.White(), false);
      let accent = series < 0 ? demo.all.accent : demo.series[series].accent;
      this.TintEntry(this.entries[series + 1], accent, true);
      this.selectedSeries = series;
    };
  }

  public static func PageWidth(main: ref<inkCanvas>) -> Float { return main.GetWidth() - 40.0; }

  public static func Page(main: ref<inkCanvas>, height: Float) -> ref<PreviewScroll> {
    return PreviewScroll.Build(main, 20.0, 14.0, PreviewShell.PageWidth(main), main.GetHeight() - 28.0, height);
  }

  public static func Heading(page: ref<inkCanvas>, title: String, subtitle: String) -> Void {
    let width = page.GetWidth();
    PreviewInk.Text(page, title, 44, 0.0, 0.0, width, 49.0, PreviewStyle.White(), true);
    PreviewInk.Text(page, subtitle, 22, 0.0, 49.0, width, 36.0,
      PreviewStyle.Muted(), false, textHorizontalAlignment.Left, true);
  }
}
