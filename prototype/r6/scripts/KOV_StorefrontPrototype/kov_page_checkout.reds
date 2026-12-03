module KOV.StorefrontPrototype

public class PreviewCheckout {
  public static func Option(page: ref<inkCanvas>, option: ref<PreviewDelivery>, index: Int32, selected: Bool,
      color: HDRColor, receiver: ref<IScriptable>) -> Void {
    let width = page.GetWidth();
    let frame = PreviewInk.Frame(page, 0.0, 92.0 + Cast<Float>(index) * 72.0, width, 64.0,
      PreviewStyle.Edge(), PreviewStyle.Soft());
    PreviewCheckout.TintOption(frame, color, selected);
    PreviewInk.Text(frame, option.label, 27, 16.0, 0.0, width - 302.0, 64.0, PreviewStyle.White(), true);
    PreviewInk.Text(frame, option.eta, 22, width - 270.0, 0.0, 132.0, 64.0, PreviewStyle.Muted(), false);
    PreviewInk.Text(frame, option.fee == 0 ? "FREE" : PreviewInk.Ed(option.fee), 26, width - 125.0, 0.0, 109.0,
      64.0, PreviewStyle.White(), true, textHorizontalAlignment.Right);
    PreviewInk.Action(frame, StringToName("option:" + IntToString(index)), receiver);
  }

  public static func Build(main: ref<inkCanvas>, demo: ref<PreviewDemo>, product: ref<PreviewProduct>,
      selected: Int32, review: Bool, receiver: ref<IScriptable>) -> ref<PreviewScroll> {
    let option = demo.options[selected];
    let subtitle = product.name + "  ·  " + product.sku;
    let footerY = review ? 272.0 : 92.0 + Cast<Float>(ArraySize(demo.options)) * 72.0 + 6.0;
    let scroll = PreviewShell.Page(main, footerY + 114.0);
    let page = scroll.content;
    let width = page.GetWidth();
    if review {
      PreviewShell.Heading(page, "CONFIRM ORDER", subtitle);
      let summary = PreviewInk.Frame(page, 0.0, 92.0, width, 164.0, PreviewStyle.Edge(), PreviewStyle.Soft());
      PreviewInk.Text(summary, option.label, 29, 18.0, 12.0, width - 36.0, 39.0, PreviewStyle.White(), true);
      PreviewInk.Text(summary, option.eta, 22, 18.0, 52.0, width - 36.0, 28.0, PreviewStyle.Muted(), false);
      PreviewInk.Text(summary, "Product " + PreviewInk.Ed(product.price) + "   ·   Delivery " + PreviewInk.Ed(option.fee),
        25, 18.0, 84.0, width - 36.0, 33.0, PreviewStyle.White(), false);
      PreviewInk.Text(summary, "Payment uses the simulated balance above.", 21, 18.0, 119.0, width - 36.0, 29.0,
        PreviewStyle.Muted(), false);
    } else {
      PreviewShell.Heading(page, "CHOOSE DELIVERY LOCATION", subtitle);
      let index = 0;
      while index < ArraySize(demo.options) {
        PreviewCheckout.Option(page, demo.options[index], index, index == selected, product.series.accent, receiver);
        index += 1;
      };
    };
    PreviewInk.Text(page, "TOTAL", 22, 0.0, footerY, 75.0, 45.0, PreviewStyle.Muted(), true);
    PreviewInk.Text(page, "", 39, 80.0, footerY, 213.0, 45.0, PreviewStyle.White(), true).SetName(n"checkout_total");
    PreviewInk.Text(page, "Insufficient simulated balance", 23, 300.0, footerY, width - 300.0, 45.0,
      product.series.accent, true).SetName(n"checkout_unaffordable");
    PreviewInk.Button(page, "BACK", n"back", 0.0, footerY + 56.0, 136.0, 48.0, receiver);
    PreviewInk.Button(page, review ? "PLACE TEST ORDER" : "REVIEW ORDER", review ? n"place" : n"review",
      148.0, footerY + 56.0, 236.0, 48.0, receiver, true);
    PreviewCheckout.UpdateTotal(page, product.price + option.fee, demo.balance, review);
    return scroll;
  }

  private static func TintOption(frame: ref<inkCanvas>, accent: HDRColor, selected: Bool) -> Void {
    frame.GetWidget(n"preview_fill").SetTintColor(selected ? PreviewStyle.Mix(accent, 0.22) : PreviewStyle.Soft());
    frame.GetWidget(n"preview_border").SetTintColor(selected ? accent : PreviewStyle.Edge());
  }

  public static func Select(page: ref<inkCanvas>, demo: ref<PreviewDemo>, product: ref<PreviewProduct>,
      previous: Int32, selected: Int32) -> Void {
    if previous != selected {
      let oldOption = page.GetWidget(StringToName("option:" + IntToString(previous))) as inkCanvas;
      let newOption = page.GetWidget(StringToName("option:" + IntToString(selected))) as inkCanvas;
      PreviewCheckout.TintOption(oldOption, product.series.accent, false);
      PreviewCheckout.TintOption(newOption, product.series.accent, true);
    };
    PreviewCheckout.UpdateTotal(page, product.price + demo.options[selected].fee, demo.balance, false);
  }

  private static func UpdateTotal(page: ref<inkCanvas>, total: Int32, balance: Int32, review: Bool) -> Void {
    let affordable = total <= balance;
    (page.GetWidget(n"checkout_total") as inkText).SetText(PreviewInk.Ed(total));
    page.GetWidget(n"checkout_unaffordable").SetVisible(!affordable);
    let button = page.GetWidget(review ? n"place" : n"review") as inkCanvas;
    button.SetInteractive(affordable);
    button.GetWidget(n"preview_fill").SetTintColor(affordable ? PreviewStyle.White() : PreviewStyle.Soft());
    button.GetWidget(n"preview_border").SetTintColor(affordable ? PreviewStyle.White() : PreviewStyle.Edge());
    button.GetWidget(n"preview_button_label").SetTintColor(affordable ? PreviewStyle.Background() : PreviewStyle.Muted());
  }
}
