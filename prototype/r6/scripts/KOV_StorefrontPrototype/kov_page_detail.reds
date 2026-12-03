module KOV.StorefrontPrototype

public class PreviewDetail {
  public static func Build(main: ref<inkCanvas>, product: ref<PreviewProduct>, receiver: ref<IScriptable>) -> Void {
    let series = product.series;
    PreviewInk.Art(main, product, 44.0, 50.0, 598.0, 570.0);
    let info = PreviewInk.Canvas(main, 690.0, 48.0, 740.0, 815.0);
    PreviewInk.Text(info, series.label + "  /  " + product.sku, 24, 0.0, 0.0, 740.0, 33.0, series.accent, true);
    PreviewInk.Text(info, product.name, 56, 0.0, 42.0, 740.0, 92.0,
      PreviewStyle.White(), true, textHorizontalAlignment.Left, true);
    PreviewInk.Text(info, product.description, 29, 0.0, 144.0, 740.0, 123.0,
      PreviewStyle.White(), false, textHorizontalAlignment.Left, true);
    let count = Min(3, Min(ArraySize(series.statLabels), ArraySize(product.stats)));
    let i = 0;
    while i < count {
      PreviewInk.Stat(info, series.statLabels[i], product.stats[i], series.accent, 292.0 + 51.0 * Cast<Float>(i), 740.0);
      i += 1;
    };
    PreviewInk.Text(info, "Capacity cost", 26, 0.0, 464.0, 320.0, 42.0, PreviewStyle.Muted(), false);
    PreviewInk.Text(info, IntToString(product.capacity), 28, 610.0, 464.0, 130.0, 42.0,
      PreviewStyle.White(), true, textHorizontalAlignment.Right);
    PreviewInk.Price(info, product, series.accent, 0.0, 542.0, 740.0, true);
    PreviewInk.Button(info, "BACK", n"back", 0.0, 677.0, 228.0, 76.0, receiver);
    PreviewInk.Button(info, "BUY", n"buy", 249.0, 677.0, 228.0, 76.0, receiver, true);
  }
}
