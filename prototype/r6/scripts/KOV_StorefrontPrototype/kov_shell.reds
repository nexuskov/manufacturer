module KOV.StorefrontPrototype

public class PreviewScroll extends IScriptable {
  private let area: ref<inkScrollArea>;
  private let pos: Float;
  private let range: Float;
  public let content: ref<inkCanvas>;

  public static func Build(parent: ref<inkCanvas>, x: Float, y: Float, width: Float,
      height: Float, contentHeight: Float, start: Float) -> ref<PreviewScroll> {
    let scroll = new PreviewScroll();
    scroll.range = MaxF(0.0, contentHeight - height);
    scroll.area = new inkScrollArea();
    scroll.area.SetAnchor(inkEAnchor.TopLeft);
    scroll.area.SetMargin(x, y, 0.0, 0.0);
    scroll.area.SetSize(width, height);
    scroll.area.SetUseInternalMask(true);
    scroll.area.SetInteractive(scroll.range > 0.0);
    scroll.area.Reparent(parent);
    scroll.content = PreviewInk.Canvas(scroll.area, 0.0, 0.0, width, MaxF(height, contentHeight));
    if scroll.range > 0.0 {
      scroll.area.RegisterToCallback(n"OnAxis", scroll, n"OnPreviewScrollAxis");
      scroll.area.RegisterToCallback(n"OnRelative", scroll, n"OnPreviewScrollAxis");
      scroll.pos = ClampF(start, 0.0, scroll.range);
    };
    return scroll;
  }

  public func Position() -> Float { return this.pos; }

  public func ApplyPosition() -> Void {
    if this.range > 0.0 { this.area.ScrollVertical(this.pos / this.range); };
  }

  private func Move(delta: Float) -> Void {
    if this.range <= 0.0 { return; };
    this.pos = ClampF(this.pos + delta, 0.0, this.range);
    this.ApplyPosition();
  }

  public func ScrollAtPointer(event: ref<inkPointerEvent>) -> Bool {
    if !event.IsAction(n"mouse_wheel") || event.IsConsumed() || event.IsHandled() || this.range <= 0.0 { return false; };
    let target = event.GetTarget();
    while IsDefined(target) {
      if target == this.area { return this.OnPreviewScrollAxis(event); };
      target = target.GetParentWidget();
    };
    // Relative input may reach the browser with no pane or card as its target.
    let point = WidgetUtils.GlobalToLocal(this.area, event.GetScreenSpacePosition());
    let size = this.area.GetSize();
    if point.X < 0.0 || point.Y < 0.0 || point.X >= size.X || point.Y >= size.Y { return false; };
    return this.OnPreviewScrollAxis(event);
  }

  protected cb func OnPreviewScrollAxis(event: ref<inkPointerEvent>) -> Bool {
    if !event.IsAction(n"mouse_wheel") || event.IsConsumed() || event.IsHandled() || this.range <= 0.0 { return false; };
    let delta = event.GetAxisData();
    if Equals(delta, 0.0) { return false; };
    this.Move(-140.0 * delta);
    event.Consume();
    return true;
  }
}

public class PreviewShell {
  public static func Width() -> Float { return 2048.0; }
  public static func Height() -> Float { return 1000.0; }

  public static func Grid(parent: ref<inkCanvas>) -> Void {
    // Inset the grid so it stays inside the atlas' chamfered corners.
    let width = parent.GetWidth();
    let height = parent.GetHeight();
    let line = PreviewStyle.Mix(PreviewStyle.White(), 0.035);
    let pos = 24.0;
    while pos < width - 18.0 {
      PreviewInk.Rect(parent, pos, 23.0, 1.0, height - 46.0, line);
      pos += 24.0;
    };
    pos = 24.0;
    while pos < height - 18.0 {
      PreviewInk.Rect(parent, 23.0, pos, width - 46.0, 1.0, line);
      pos += 24.0;
    };
  }

  public static func SeriesEntry(parent: ref<inkCanvas>, y: Float, series: ref<PreviewSeries>,
      selected: Bool, action: CName, receiver: ref<IScriptable>) -> Void {
    let accent = series.accent;
    let card = PreviewInk.Frame(parent, 0.0, y, 390.0, 104.0,
      selected ? accent : PreviewStyle.White(), selected ? PreviewStyle.Mix(accent, 0.22) : PreviewStyle.Background());
    if IsNameValid(series.iconPart) {
      PreviewInk.Image(card, series.iconAtlas, series.iconPart, 22.0, 29.0, 46.0, 46.0, accent);
    };
    PreviewInk.Text(card, series.label, 32, 90.0, 13.0, 276.0, 43.0, PreviewStyle.White(), true);
    PreviewInk.Text(card, series.tag, 21, 90.0, 59.0, 276.0, 28.0, PreviewStyle.Muted(), false);
    PreviewInk.Action(card, action, receiver);
  }

  public static func Header(root: ref<inkCanvas>, demo: ref<PreviewDemo>, path: String, receiver: ref<IScriptable>) -> Void {
    let white = PreviewStyle.White();
    let bg = PreviewStyle.Background();
    PreviewInk.Rect(root, 0.0, 0.0, root.GetWidth(), root.GetHeight(), bg);
    let brand = PreviewInk.Frame(root, 4.0, 4.0, 432.0, 114.0, white, bg);
    PreviewInk.Text(brand, "KOV", 65, 30.0, 7.0, 350.0, 67.0, white, true);
    PreviewInk.Text(brand, "M A N U F A C T U R E R", 19, 34.0, 77.0, 320.0, 26.0, PreviewStyle.Muted(), true);
    let extraWidth = root.GetWidth() - 1920.0;
    let header = PreviewInk.Frame(root, 440.0, 4.0, 1138.0 + extraWidth, 114.0, white, bg);
    PreviewInk.Text(header, path, 27, 38.0, 17.0, 685.0, 44.0, white, true);
    PreviewInk.Text(header, "NETdir  /  Storefront preview", 22, 38.0, 66.0, 685.0, 27.0, PreviewStyle.Muted(), false);
    PreviewInk.Text(header, PreviewInk.Ed(demo.balance), 51, 738.0 + extraWidth, 14.0, 358.0, 62.0, white, true, textHorizontalAlignment.Right);
    PreviewInk.Text(header, "SIMULATED BALANCE", 18, 738.0 + extraWidth, 78.0, 358.0, 23.0,
      PreviewStyle.Muted(), true, textHorizontalAlignment.Right);
    let deliveries = PreviewInk.Frame(root, 1582.0 + extraWidth, 4.0, 179.0, 114.0, white, bg);
    PreviewInk.Text(deliveries, "DELIVERIES", 21, 0.0, 13.0, 179.0, 31.0, white, true, textHorizontalAlignment.Center);
    PreviewInk.Text(deliveries, IntToString(ArraySize(demo.orders)), 49, 0.0, 44.0, 179.0, 56.0,
      white, true, textHorizontalAlignment.Center);
    PreviewInk.Action(deliveries, n"deliveries", receiver);
    PreviewInk.Button(root, "NETdir", n"exit", 1765.0 + extraWidth, 4.0, 151.0, 114.0, receiver);
  }

  public static func Rail(root: ref<inkCanvas>, demo: ref<PreviewDemo>, series: Int32,
      start: Float, receiver: ref<IScriptable>) -> ref<PreviewScroll> {
    let rail = PreviewInk.Frame(root, 4.0, 122.0, 432.0, root.GetHeight() - 126.0, PreviewStyle.White(), PreviewStyle.Background());
    PreviewShell.Grid(rail);
    let height = Cast<Float>(ArraySize(demo.series) + 1) * 120.0 - 16.0;
    let scroll = PreviewScroll.Build(rail, 21.0, 22.0, 390.0, rail.GetHeight() - 44.0, height, start);
    PreviewShell.SeriesEntry(scroll.content, 0.0, demo.all, series == -1, n"series:-1", receiver);
    let i = 0;
    while i < ArraySize(demo.series) {
      PreviewShell.SeriesEntry(scroll.content, 120.0 * Cast<Float>(i + 1), demo.series[i],
        series == i, StringToName("series:" + IntToString(i)), receiver);
      i += 1;
    };
    scroll.ApplyPosition();
    return scroll;
  }

  public static func Main(root: ref<inkCanvas>) -> ref<inkCanvas> {
    let main = PreviewInk.Frame(root, 440.0, 122.0, root.GetWidth() - 444.0, root.GetHeight() - 126.0,
      PreviewStyle.White(), PreviewStyle.Background());
    PreviewShell.Grid(main);
    // Keep the accepted page and card geometry inside the wider shell.
    return PreviewInk.Canvas(main, (main.GetWidth() - 1476.0) * 0.5, 0.0, 1476.0, main.GetHeight());
  }

  public static func Heading(main: ref<inkCanvas>, title: String, subtitle: String) -> Void {
    PreviewInk.Text(main, title, 60, 42.0, 24.0, 1392.0, 76.0, PreviewStyle.White(), true);
    PreviewInk.Text(main, subtitle, 26, 44.0, 101.0, 1390.0, 48.0,
      PreviewStyle.Muted(), false, textHorizontalAlignment.Left, true);
  }
}
