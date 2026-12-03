module KOV.StorefrontPrototype

public class PreviewDetail {
  public static func Build(main: ref<inkCanvas>, product: ref<PreviewProduct>, receiver: ref<IScriptable>) -> ref<PreviewScroll> {
    let scroll = PreviewShell.Page(main, 387.0);
    let page = scroll.content;
    let series = product.series;
    let artworkWidth = ClampF(page.GetWidth() * 0.40, 260.0, 540.0);
    let infoWidth = page.GetWidth() - artworkWidth - 20.0;
    PreviewInk.Art(page, product, 0.0, 0.0, artworkWidth, 386.0);
    let info = PreviewInk.Canvas(page, artworkWidth + 20.0, 0.0, infoWidth, 387.0);
    PreviewInk.Text(info, series.label + "  /  " + product.sku, 21, 0.0, 0.0, infoWidth, 30.0, series.accent, true);
    PreviewInk.Text(info, product.name, 42, 0.0, 31.0, infoWidth, 70.0,
      PreviewStyle.White(), true, textHorizontalAlignment.Left, true);
    PreviewInk.Text(info, product.description, 24, 0.0, 104.0, infoWidth, 58.0,
      PreviewStyle.White(), false, textHorizontalAlignment.Left, true);
    let count = Min(3, Min(ArraySize(series.statLabels), ArraySize(product.stats)));
    let i = 0;
    while i < count {
      PreviewInk.Stat(info, series.statLabels[i], product.stats[i], series.accent, 165.0 + 34.0 * Cast<Float>(i), infoWidth);
      i += 1;
    };
    PreviewInk.Text(info, "Capacity cost", 22, 0.0, 266.0, infoWidth - 48.0, 32.0, PreviewStyle.Muted(), false);
    PreviewInk.Text(info, IntToString(product.capacity), 24, infoWidth - 48.0, 266.0, 48.0, 32.0,
      PreviewStyle.White(), true, textHorizontalAlignment.Right);
    PreviewInk.Price(info, product, series.accent, 0.0, 296.0, infoWidth, true);
    PreviewInk.Button(info, "BACK", n"back", 0.0, 338.0, 136.0, 48.0, receiver);
    PreviewInk.Button(info, "BUY", n"buy", 148.0, 338.0, 148.0, 48.0, receiver, true);
    return scroll;
  }
}
