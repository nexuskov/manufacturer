module KOV.StorefrontPrototype

public class PreviewCatalogue {
  public static func Card(parent: ref<inkCanvas>, product: ref<PreviewProduct>, index: Int32,
      x: Float, y: Float, width: Float, height: Float, receiver: ref<IScriptable>) -> Void {
    let accent = product.series.accent;
    let card = PreviewInk.Frame(parent, x, y, width, height, PreviewStyle.Edge(), PreviewStyle.Soft());
    let artHeight = height - 122.0;
    PreviewInk.Art(card, product, 12.0, 12.0, width - 24.0, artHeight);
    PreviewInk.Rect(card, 14.0, artHeight + 20.0, 3.0, 27.0, accent);
    PreviewInk.Text(card, product.name, 26, 24.0, artHeight + 17.0, width - 38.0, 34.0, PreviewStyle.White(), true);
    PreviewInk.Text(card, product.sku + "  ·  Capacity " + IntToString(product.capacity), 19, 24.0,
      artHeight + 51.0, width - 38.0, 24.0, PreviewStyle.Muted(), false);
    PreviewInk.Price(card, product, accent, 14.0, height - 42.0, width - 28.0, false);
    PreviewInk.Action(card, StringToName("product:" + IntToString(index)), receiver);
  }

  public static func Build(main: ref<inkCanvas>, demo: ref<PreviewDemo>, series: ref<PreviewSeries>,
      receiver: ref<IScriptable>) -> ref<PreviewScroll> {
    let isAll = series == demo.all;
    let items = isAll ? demo.products : series.products;
    let width = PreviewShell.PageWidth(main);
    let gap = 14.0;
    let columns = Clamp(Cast<Int32>((width + gap) / (290.0 + gap)), 1, 4);
    let cardWidth = (width - Cast<Float>(columns - 1) * gap) / Cast<Float>(columns);
    let cardHeight = ClampF(cardWidth * 0.68, 242.0, 318.0);
    let rows = (ArraySize(items) + columns - 1) / columns;
    let scroll = PreviewShell.Page(main, 92.0 + Cast<Float>(rows) * (cardHeight + gap) - gap);
    let content = scroll.content;
    PreviewShell.Heading(content, isAll ? series.label : series.label + " SERIES", series.description);
    if ArraySize(items) == 0 {
      PreviewInk.Text(content, "No products in this series.", 26, 0.0, 94.0, width, 40.0, PreviewStyle.Muted(), false);
    };
    let i = 0;
    while i < ArraySize(items) {
      let x = Cast<Float>(i % columns) * (cardWidth + gap);
      let y = 92.0 + Cast<Float>(i / columns) * (cardHeight + gap);
      PreviewCatalogue.Card(content, items[i], i, x, y, cardWidth, cardHeight, receiver);
      i += 1;
    };
    return scroll;
  }
}
