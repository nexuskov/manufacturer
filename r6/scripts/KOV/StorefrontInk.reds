module KOV.Core

public class KOVStorefrontStyle {
  public static func Background() -> HDRColor { return HDRColor(0.035, 0.035, 0.043, 1.0); }
  public static func White() -> HDRColor { return HDRColor(0.98, 0.98, 0.98, 1.0); }
  public static func Muted() -> HDRColor { return HDRColor(0.63, 0.63, 0.67, 1.0); }
  public static func Soft() -> HDRColor { return HDRColor(0.094, 0.094, 0.106, 1.0); }
  public static func Edge() -> HDRColor { return HDRColor(0.322, 0.322, 0.357, 1.0); }

  public static func Mix(accent: HDRColor, amount: Float) -> HDRColor {
    let bg = KOVStorefrontStyle.Background();
    return HDRColor(bg.Red + (accent.Red - bg.Red) * amount,
      bg.Green + (accent.Green - bg.Green) * amount,
      bg.Blue + (accent.Blue - bg.Blue) * amount, 1.0);
  }
}

public class KOVStorefrontInk {
  public static func Canvas(parent: ref<inkCompoundWidget>, x: Float, y: Float, width: Float, height: Float) -> ref<inkCanvas> {
    let canvas = new inkCanvas();
    canvas.SetAnchor(inkEAnchor.TopLeft);
    canvas.SetMargin(x, y, 0.0, 0.0);
    canvas.SetSize(width, height);
    canvas.SetInteractive(false);
    canvas.Reparent(parent);
    return canvas;
  }

  public static func Rect(parent: ref<inkCompoundWidget>, x: Float, y: Float, width: Float, height: Float, color: HDRColor) -> ref<inkRectangle> {
    let rect = new inkRectangle();
    rect.SetAnchor(inkEAnchor.TopLeft);
    rect.SetMargin(x, y, 0.0, 0.0);
    rect.SetSize(width, height);
    rect.SetTintColor(color);
    rect.SetInteractive(false);
    rect.Reparent(parent);
    return rect;
  }

  public static func Text(parent: ref<inkCompoundWidget>, label: String, fontSize: Int32,
      x: Float, y: Float, width: Float, height: Float, color: HDRColor, bold: Bool,
      opt align: textHorizontalAlignment, opt wrap: Bool) -> ref<inkText> {
    let text = new inkText();
    text.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    text.SetFontStyle(bold ? n"Bold" : n"Medium");
    text.SetFontSize(fontSize);
    text.SetText(label);
    text.SetTintColor(color);
    text.SetAnchor(inkEAnchor.TopLeft);
    text.SetMargin(x, y, 0.0, 0.0);
    text.SetSize(width, height);
    text.SetFitToContent(false);
    text.textOverflowPolicy = wrap ? textOverflowPolicy.DotsEndLastLine : textOverflowPolicy.DotsEnd;
    text.SetHorizontalAlignment(align);
    text.SetVerticalAlignment(textVerticalAlignment.Center);
    if wrap { text.SetWrapping(true, width); };
    text.SetInteractive(false);
    text.Reparent(parent);
    return text;
  }

  public static func Image(parent: ref<inkCompoundWidget>, atlas: ResRef, part: CName,
      x: Float, y: Float, width: Float, height: Float, color: HDRColor) -> ref<inkImage> {
    let image = new inkImage();
    image.SetAnchor(inkEAnchor.TopLeft);
    image.SetMargin(x, y, 0.0, 0.0);
    image.SetSize(width, height);
    image.SetAtlasResource(atlas);
    image.SetTexturePart(part);
    image.SetTintColor(color);
    image.SetInteractive(false);
    image.Reparent(parent);
    return image;
  }

  public static func Shape(parent: ref<inkCanvas>, part: CName, color: HDRColor) -> ref<inkImage> {
    let image = KOVStorefrontInk.Image(parent, r"base\\gameplay\\gui\\common\\shapes\\atlas_shapes_sync.inkatlas",
      part, 0.0, 0.0, parent.GetWidth(), parent.GetHeight(), color);
    image.useNineSliceScale = true;
    return image;
  }

  public static func Frame(parent: ref<inkCompoundWidget>, x: Float, y: Float, width: Float, height: Float,
      border: HDRColor, fill: HDRColor) -> ref<inkCanvas> {
    let frame = KOVStorefrontInk.Canvas(parent, x, y, width, height);
    KOVStorefrontInk.Shape(frame, n"cell_bg", fill).SetName(n"storefront_fill");
    KOVStorefrontInk.Shape(frame, n"cell_fg", border).SetName(n"storefront_border");
    return frame;
  }

  public static func Action(frame: ref<inkCanvas>, action: CName, receiver: ref<IScriptable>, opt callback: CName) -> Void {
    let hover = KOVStorefrontInk.Shape(frame, n"cell_bg", KOVStorefrontStyle.White());
    hover.SetName(n"storefront_hover");
    hover.SetOpacity(0.1);
    hover.SetVisible(false);
    frame.ReorderChild(hover, 1);
    frame.SetName(action);
    frame.SetInteractive(true);
    frame.SetSupportFocus(true);
    frame.RegisterToCallback(n"OnRelease", receiver, IsNameValid(callback) ? callback : n"OnStorefrontRelease");
    frame.RegisterToCallback(n"OnHoverOver", receiver, n"OnStorefrontHover");
    frame.RegisterToCallback(n"OnHoverOut", receiver, n"OnStorefrontHoverOut");
  }

  public static func Hover(event: ref<inkPointerEvent>, hovered: Bool) -> Bool {
    let frame = event.GetCurrentTarget() as inkCanvas;
    if !IsDefined(frame) { frame = event.GetTarget() as inkCanvas; };
    if !IsDefined(frame) { return false; };
    let overlay = frame.GetWidget(n"storefront_hover") as inkImage;
    if !IsDefined(overlay) { return false; };
    overlay.SetVisible(hovered);
    return true;
  }

  public static func Button(parent: ref<inkCompoundWidget>, label: String, action: CName, x: Float, y: Float,
      width: Float, height: Float, receiver: ref<IScriptable>, opt primary: Bool) -> ref<inkCanvas> {
    let edge = KOVStorefrontStyle.White();
    let button = KOVStorefrontInk.Frame(parent, x, y, width, height, edge, primary ? edge : KOVStorefrontStyle.Soft());
    let color = primary ? KOVStorefrontStyle.Background() : KOVStorefrontStyle.White();
    KOVStorefrontInk.Text(button, label, 22, 0.0, 0.0, width, height, color, true, textHorizontalAlignment.Center)
      .SetName(n"storefront_button_label");
    KOVStorefrontInk.Action(button, action, receiver);
    if primary { button.GetWidget(n"storefront_hover").SetTintColor(KOVStorefrontStyle.Background()); };
    return button;
  }

  public static func Grid(parent: ref<inkCanvas>) -> Void {
    let width = parent.GetWidth();
    let height = parent.GetHeight();
    let color = KOVStorefrontStyle.Mix(KOVStorefrontStyle.White(), 0.025);
    let pos = 20.0;
    while pos < width - 18.0 {
      KOVStorefrontInk.Rect(parent, pos, 18.0, 1.0, height - 36.0, color);
      pos += 32.0;
    };
    pos = 20.0;
    while pos < height - 18.0 {
      KOVStorefrontInk.Rect(parent, 18.0, pos, width - 36.0, 1.0, color);
      pos += 32.0;
    };
  }

  public static func Ed(amount: Int32) -> String {
    let raw = IntToString(amount);
    let result = "";
    let length = StrLen(raw);
    let i = 0;
    while i < length {
      if i > 0 && (length - i) % 3 == 0 { result += ","; };
      result += StrMid(raw, i, 1);
      i += 1;
    };
    return "€$ " + result;
  }
}

public class KOVStorefrontScroll extends IScriptable {
  private let area: wref<inkScrollArea>;
  private let hovered: Bool;
  private let savedPosition: Float;
  private let flow: wref<inkVerticalPanel>;
  public let content: wref<inkCanvas>;

  public static func Build(parent: ref<inkCanvas>, x: Float, y: Float, width: Float,
      height: Float, contentHeight: Float) -> ref<KOVStorefrontScroll> {
    let scroll = KOVStorefrontScroll.Viewport(parent, x, y, width, height);
    scroll.content = KOVStorefrontInk.Canvas(scroll.area, 0.0, 0.0, width, MaxF(height, contentHeight));
    return scroll;
  }

  public static func BuildFlow(parent: ref<inkCanvas>, x: Float, y: Float, width: Float,
      height: Float, headerHeight: Float) -> ref<KOVStorefrontScroll> {
    let scroll = KOVStorefrontScroll.Viewport(parent, x, y, width, height);
    let flow = new inkVerticalPanel();
    flow.SetWidth(width);
    flow.SetFitToContent(true);
    flow.Reparent(scroll.area);
    scroll.flow = flow;
    let header = new inkCanvas();
    header.SetSize(width, headerHeight);
    header.Reparent(flow);
    scroll.content = header;
    return scroll;
  }

  public func AppendDescription(description: String) -> Void {
    if Equals(description, "") { return; };
    let width = this.content.GetWidth();
    let text = KOVStorefrontInk.Text(this.flow, description, 24, 0.0, 0.0, width, 0.0,
      KOVStorefrontStyle.White(), false, textHorizontalAlignment.Left, true);
    text.textOverflowPolicy = textOverflowPolicy.None;
    text.SetVerticalAlignment(textVerticalAlignment.Top);
    text.SetFitToContent(true);
  }

  private static func Viewport(parent: ref<inkCanvas>, x: Float, y: Float, width: Float,
      height: Float) -> ref<KOVStorefrontScroll> {
    let scroll = new KOVStorefrontScroll();
    let area = new inkScrollArea();
    area.SetAnchor(inkEAnchor.TopLeft);
    area.SetMargin(x, y, 0.0, 0.0);
    area.SetSize(width, height);
    area.SetUseInternalMask(true);
    area.SetInteractive(true);
    area.SetAffectsLayoutWhenHidden(true);
    area.Reparent(parent);
    scroll.area = area;
    area.RegisterToCallback(n"OnEnter", scroll, n"OnKOVStorefrontScrollEnter");
    area.RegisterToCallback(n"OnLeave", scroll, n"OnKOVStorefrontScrollLeave");
    area.RegisterToCallback(n"OnRelative", scroll, n"OnKOVStorefrontScrollRelative");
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
    this.area.UnregisterFromCallback(n"OnEnter", this, n"OnKOVStorefrontScrollEnter");
    this.area.UnregisterFromCallback(n"OnLeave", this, n"OnKOVStorefrontScrollLeave");
    this.area.UnregisterFromCallback(n"OnRelative", this, n"OnKOVStorefrontScrollRelative");
    let parent = this.area.GetParentWidget() as inkCompoundWidget;
    if IsDefined(parent) { parent.RemoveChild(this.area); };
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

  protected cb func OnKOVStorefrontScrollRelative(event: ref<inkPointerEvent>) -> Bool {
    return this.OnWheel(event);
  }

  protected cb func OnKOVStorefrontScrollEnter(event: ref<inkPointerEvent>) -> Bool {
    this.hovered = true;
    return false;
  }

  protected cb func OnKOVStorefrontScrollLeave(event: ref<inkPointerEvent>) -> Bool {
    this.hovered = false;
    return false;
  }
}

public class KOVStorefrontArtwork extends inkLogicController {
  private let image: wref<inkImage>;
  private let placeholder: wref<inkImage>;
  private let fallback: TweakDBID;

  public static func Draw(parent: ref<inkCompoundWidget>, artwork: String,
      x: Float, y: Float, size: Float, opt fallback: String) -> Void {
    // The vanilla tech glyph remains visible until an installed icon resolves.
    let inset = size * 0.21;
    let placeholder = KOVStorefrontInk.Image(parent, r"base\\gameplay\\gui\\common\\icons\\attributes_icons.inkatlas",
      n"ico_tech", x + inset, y + inset, size - inset * 2.0, size - inset * 2.0, KOVStorefrontStyle.Muted());
    let icon = KOVStorefrontArtwork.Icon(artwork);
    let seriesIcon = KOVStorefrontArtwork.Icon(fallback);
    if !IsDefined(icon) { icon = seriesIcon; };
    if !IsDefined(icon) { return; };
    let image = new inkImage();
    image.SetAnchor(inkEAnchor.TopLeft);
    image.SetMargin(x, y, 0.0, 0.0);
    image.SetSize(size, size);
    image.SetInteractive(false);
    image.SetVisible(false);
    image.Reparent(parent);
    let controller = new KOVStorefrontArtwork();
    controller.image = image;
    controller.placeholder = placeholder;
    if IsDefined(seriesIcon) && icon.GetID() != seriesIcon.GetID() {
      controller.fallback = seriesIcon.GetID();
    };
    image.AttachController(controller);
    controller.Request(icon.GetID());
  }

  private func Request(id: TweakDBID) -> Void {
    let request = new UIIconReference();
    request.iconID = id;
    this.image.RequestSetImage(request, this, n"OnStorefrontArtworkLoaded");
  }

  private static func Icon(artwork: String) -> ref<UIIcon_Record> {
    if Equals(artwork, "") { return null; };
    let icon = TweakDBInterface.GetUIIconRecord(TDBID.Create(artwork));
    if IsDefined(icon) && ResRef.IsValid(icon.AtlasResourcePath()) && IsNameValid(icon.AtlasPartName()) {
      return icon;
    };
    return null;
  }

  protected cb func OnStorefrontArtworkLoaded(event: ref<iconAtlasCallbackData>) -> Bool {
    if !IsDefined(this.image) { return false; };
    if Equals(event.loadResult, inkIconResult.Success) {
      this.placeholder.SetVisible(false);
      this.image.SetVisible(true);
      return true;
    };
    if TDBID.IsValid(this.fallback) {
      let id = this.fallback;
      let none: TweakDBID;
      this.fallback = none;
      this.Request(id);
    };
    return true;
  }
}
