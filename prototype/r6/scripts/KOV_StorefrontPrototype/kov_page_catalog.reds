module KOV.StorefrontPrototype

public class PreviewCatalogue {
  public static func Card(parent: ref<inkCanvas>, product: ref<PreviewProduct>, index: Int32,
      x: Float, y: Float, width: Float, height: Float, compact: Bool, receiver: ref<IScriptable>) -> Void {
    let accent = product.series.accent;
    let card = PreviewInk.Frame(parent, x, y, width, height, PreviewStyle.White(), PreviewStyle.Background());
    PreviewInk.Art(card, product, 18.0, 18.0, width - 36.0, height - 140.0);
    PreviewInk.Text(card, product.name, compact ? 28 : 33, 22.0, height - 117.0,
      width - 44.0, 38.0, PreviewStyle.White(), true);
    PreviewInk.Text(card, product.sku + "  ·  Capacity " + IntToString(product.capacity), 22, 22.0, height - 79.0,
      width - 44.0, 29.0, PreviewStyle.Muted(), false);
    PreviewInk.Price(card, product, accent, 22.0, height - 50.0, width - 44.0, false);
    PreviewInk.Action(card, StringToName("product:" + IntToString(index)), receiver);
  }

  public static func Build(main: ref<inkCanvas>, demo: ref<PreviewDemo>, series: ref<PreviewSeries>,
      start: Float, receiver: ref<IScriptable>) -> ref<PreviewScroll> {
    let compact = series == demo.all;
    PreviewShell.Heading(main, compact ? series.label : series.label + " SERIES", series.description);
    let items = compact ? demo.products : series.products;
    if ArraySize(items) == 0 {
      PreviewInk.Text(main, "No products in this series.", 30, 44.0, 185.0, 1000.0, 45.0, PreviewStyle.Muted(), false);
      return null;
    };
    let cardWidth = 448.0;
    let cardHeight = compact ? 338.0 : 640.0;
    let rows = (ArraySize(items) + 2) / 3;
    let scroll = PreviewScroll.Build(main, 44.0, 162.0, 1388.0, main.GetHeight() - 186.0,
      Cast<Float>(rows) * (cardHeight + 20.0) - 20.0, start);
    let i = 0;
    while i < ArraySize(items) {
      let x = Cast<Float>(i % 3) * (cardWidth + 22.0);
      let y = Cast<Float>(i / 3) * (cardHeight + 20.0);
      PreviewCatalogue.Card(scroll.content, items[i], i, x, y, cardWidth, cardHeight, compact, receiver);
      i += 1;
    };
    scroll.ApplyPosition();
    return scroll;
  }
}
