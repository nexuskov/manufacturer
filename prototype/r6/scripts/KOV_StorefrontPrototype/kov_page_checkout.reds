module KOV.StorefrontPrototype

public class PreviewCheckout {
  public static func Option(main: ref<inkCanvas>, option: ref<PreviewDelivery>, index: Int32, selected: Bool,
      color: HDRColor, receiver: ref<IScriptable>) -> Void {
    let frame = PreviewInk.Frame(main, 44.0, 172.0 + Cast<Float>(index) * 124.0, 1388.0, 104.0,
      selected ? color : PreviewStyle.White(), selected ? PreviewStyle.Mix(color, 0.22) : PreviewStyle.Background());
    PreviewInk.Text(frame, option.label, 32, 30.0, 0.0, 820.0, 100.0, PreviewStyle.White(), true);
    PreviewInk.Text(frame, option.eta, 26, 853.0, 0.0, 247.0, 100.0, PreviewStyle.Muted(), false);
    PreviewInk.Text(frame, option.fee == 0 ? "FREE" : PreviewInk.Ed(option.fee), 32, 1104.0, 0.0, 253.0,
      100.0, PreviewStyle.White(), true, textHorizontalAlignment.Right);
    PreviewInk.Action(frame, StringToName("option:" + IntToString(index)), receiver);
  }

  public static func Build(main: ref<inkCanvas>, demo: ref<PreviewDemo>, product: ref<PreviewProduct>,
      selected: Int32, review: Bool, receiver: ref<IScriptable>) -> Void {
    let option = demo.options[selected];
    let total = product.price + option.fee;
    let affordable = total <= demo.balance;
    let subtitle = product.name + "  ·  " + product.sku;
    if review {
      PreviewShell.Heading(main, "CONFIRM ORDER", subtitle);
      let summary = PreviewInk.Frame(main, 44.0, 180.0, 1388.0, 298.0, PreviewStyle.White(), PreviewStyle.Background());
      PreviewInk.Text(summary, option.label, 37, 34.0, 31.0, 1316.0, 56.0, PreviewStyle.White(), true);
      PreviewInk.Text(summary, option.eta, 27, 35.0, 99.0, 1316.0, 39.0, PreviewStyle.Muted(), false);
      PreviewInk.Text(summary, "Product " + PreviewInk.Ed(product.price) + "   ·   Delivery " + PreviewInk.Ed(option.fee),
        30, 35.0, 164.0, 1316.0, 43.0, PreviewStyle.White(), false);
      PreviewInk.Text(summary, "Payment uses the simulated balance above.", 24, 35.0, 218.0, 1316.0, 39.0,
        PreviewStyle.Muted(), false);
    } else {
      PreviewShell.Heading(main, "CHOOSE DELIVERY LOCATION", subtitle);
      let index = 0;
      while index < ArraySize(demo.options) {
        PreviewCheckout.Option(main, demo.options[index], index, index == selected, product.series.accent, receiver);
        index += 1;
      };
    };
    PreviewInk.Text(main, "TOTAL", 28, 44.0, 589.0, 131.0, 62.0, PreviewStyle.Muted(), true);
    PreviewInk.Text(main, PreviewInk.Ed(total), 52, 181.0, 589.0, 355.0, 62.0, PreviewStyle.White(), true);
    if !affordable {
      PreviewInk.Text(main, "Insufficient simulated balance", 28, 540.0, 589.0, 820.0, 62.0,
        product.series.accent, true);
    };
    PreviewInk.Button(main, "BACK", n"back", 44.0, 710.0, 223.0, 76.0, receiver);
    PreviewInk.Button(main, review ? "PLACE TEST ORDER" : "REVIEW ORDER", review ? n"place" : n"review",
      287.0, 710.0, 350.0, 76.0, receiver, true, !affordable);
  }
}
