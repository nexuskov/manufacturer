module KOV.StorefrontPrototype

public class PreviewStyle {
  public static func Background() -> HDRColor { return HDRColor(0.035, 0.035, 0.043, 1.0); }
  public static func White() -> HDRColor { return HDRColor(0.98, 0.98, 0.98, 1.0); }
  public static func Muted() -> HDRColor { return HDRColor(0.63, 0.63, 0.67, 1.0); }
  public static func Soft() -> HDRColor { return HDRColor(0.094, 0.094, 0.106, 1.0); }
  public static func Track() -> HDRColor { return HDRColor(0.153, 0.153, 0.165, 1.0); }
  public static func Edge() -> HDRColor { return HDRColor(0.322, 0.322, 0.357, 1.0); }

  public static func Mix(accent: HDRColor, amount: Float) -> HDRColor {
    let bg = PreviewStyle.Background();
    return HDRColor(bg.Red + (accent.Red - bg.Red) * amount,
      bg.Green + (accent.Green - bg.Green) * amount,
      bg.Blue + (accent.Blue - bg.Blue) * amount, 1.0);
  }
}

public class PreviewInk {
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

  public static func ArtworkAtlas() -> ResRef {
    return r"kov_storefront_prototype\\storefront.inkatlas";
  }

  public static func Shape(parent: ref<inkCanvas>, part: CName, color: HDRColor) -> ref<inkImage> {
    let image = PreviewInk.Image(parent, r"base\\gameplay\\gui\\common\\shapes\\atlas_shapes_sync.inkatlas",
      part, 0.0, 0.0, parent.GetWidth(), parent.GetHeight(), color);
    image.useNineSliceScale = true;
    return image;
  }

  public static func Frame(parent: ref<inkCompoundWidget>, x: Float, y: Float, width: Float, height: Float,
      border: HDRColor, fill: HDRColor) -> ref<inkCanvas> {
    let frame = PreviewInk.Canvas(parent, x, y, width, height);
    PreviewInk.Shape(frame, n"cell_bg", fill);
    PreviewInk.Shape(frame, n"cell_fg", border);
    return frame;
  }

  public static func Action(frame: ref<inkCanvas>, action: CName, receiver: ref<IScriptable>, opt callback: CName) -> Void {
    let hover = PreviewInk.Shape(frame, n"cell_bg", PreviewStyle.White());
    hover.SetName(n"preview_hover");
    hover.SetOpacity(0.055);
    hover.SetVisible(false);
    frame.ReorderChild(hover, 1);
    frame.SetName(action);
    frame.SetInteractive(true);
    frame.RegisterToCallback(n"OnRelease", receiver, IsNameValid(callback) ? callback : n"OnPreviewRelease");
    frame.RegisterToCallback(n"OnHoverOver", receiver, n"OnPreviewHover");
    frame.RegisterToCallback(n"OnHoverOut", receiver, n"OnPreviewHoverOut");
  }

  public static func Hover(event: ref<inkPointerEvent>, hovered: Bool) -> Bool {
    let frame = event.GetCurrentTarget() as inkCanvas;
    if !IsDefined(frame) { frame = event.GetTarget() as inkCanvas; };
    if !IsDefined(frame) { return false; };
    let overlay = frame.GetWidget(n"preview_hover") as inkImage;
    if !IsDefined(overlay) { return false; };
    overlay.SetVisible(hovered);
    return true;
  }

  public static func Button(parent: ref<inkCompoundWidget>, label: String, action: CName, x: Float, y: Float,
      width: Float, height: Float, receiver: ref<IScriptable>, opt primary: Bool, opt disabled: Bool) -> ref<inkCanvas> {
    let edge = disabled ? PreviewStyle.Edge() : PreviewStyle.White();
    let solid = primary && !disabled;
    let button = PreviewInk.Frame(parent, x, y, width, height, edge, solid ? edge : PreviewStyle.Soft());
    let color = solid ? PreviewStyle.Background() : (disabled ? PreviewStyle.Muted() : PreviewStyle.White());
    PreviewInk.Text(button, label, 26, 0.0, 0.0, width, height, color, true, textHorizontalAlignment.Center);
    if !disabled { PreviewInk.Action(button, action, receiver); };
    return button;
  }

  public static func Art(parent: ref<inkCompoundWidget>, product: ref<PreviewProduct>, x: Float, y: Float,
      width: Float, height: Float) -> Void {
    let panel = PreviewInk.Frame(parent, x, y, width, height, PreviewStyle.Edge(), PreviewStyle.Soft());
    if !IsNameValid(product.artPart) {
      PreviewInk.Text(panel, product.sku, 34, 0.0, 0.0, width, height, PreviewStyle.White(), true, textHorizontalAlignment.Center);
      return;
    };
    let artWidth = MinF(width - 18.0, (height - 18.0) * 4.0 / 3.0);
    let artHeight = artWidth * 0.75;
    PreviewInk.Image(panel, product.artAtlas, product.artPart, (width - artWidth) * 0.5,
      (height - artHeight) * 0.5, artWidth, artHeight, PreviewStyle.White());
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

  public static func Price(parent: ref<inkCompoundWidget>, product: ref<PreviewProduct>, accent: HDRColor,
      x: Float, y: Float, width: Float, large: Bool) -> Void {
    let height = large ? 64.0 : 44.0;
    if product.was > product.price {
      let percent = 100 - Cast<Int32>(Cast<Float>(product.price) * 100.0 / Cast<Float>(product.was));
      PreviewInk.Rect(parent, x, y + 9.0, 67.0, height - 18.0, accent);
      PreviewInk.Text(parent, "-" + IntToString(percent) + "%", large ? 23 : 19, x, y, 67.0, height,
        PreviewStyle.Background(), true, textHorizontalAlignment.Center);
      PreviewInk.Text(parent, PreviewInk.Ed(product.was), 21, x + 80.0, y, 105.0, height, PreviewStyle.Muted(), false);
      PreviewInk.Rect(parent, x + 80.0, y + height * 0.5, 95.0, 1.0, PreviewStyle.Muted());
    };
    PreviewInk.Text(parent, PreviewInk.Ed(product.price), large ? 51 : 33, x + 187.0, y, width - 187.0,
      height, PreviewStyle.White(), true, textHorizontalAlignment.Right);
  }

  public static func Stat(parent: ref<inkCompoundWidget>, label: String, value: Int32, color: HDRColor,
      y: Float, width: Float) -> Void {
    PreviewInk.Text(parent, label, 25, 0.0, y, 200.0, 34.0, PreviewStyle.Muted(), false);
    let barWidth = width - 272.0;
    PreviewInk.Rect(parent, 206.0, y + 12.0, barWidth, 10.0, PreviewStyle.Track());
    PreviewInk.Rect(parent, 206.0, y + 12.0, barWidth * Cast<Float>(Clamp(value, 0, 100)) / 100.0, 10.0, color);
    PreviewInk.Text(parent, IntToString(value), 25, width - 60.0, y, 60.0, 34.0,
      PreviewStyle.White(), true, textHorizontalAlignment.Right);
  }

  public static func Notice(parent: ref<inkCompoundWidget>, message: String) -> Void {
    let panel = PreviewInk.Frame(parent, 866.0, parent.GetHeight() - 70.0, 570.0, 58.0, PreviewStyle.White(), PreviewStyle.Soft());
    PreviewInk.Text(panel, message, 24, 16.0, 0.0, 538.0, 58.0, PreviewStyle.White(), true, textHorizontalAlignment.Center);
  }
}
