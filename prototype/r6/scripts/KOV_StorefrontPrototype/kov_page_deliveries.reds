module KOV.StorefrontPrototype

public class PreviewDeliveries {
  public static func Progress(parent: ref<inkCanvas>, stage: Int32) -> Void {
    let labels = ["Verified", "Assembly", "In transit", "Ready"];
    let i = 0;
    while i < ArraySize(labels) {
      let x = 28.0 + Cast<Float>(i) * 335.0;
      let complete = i < stage;
      PreviewInk.Rect(parent, x, 107.0, 325.0, 39.0, complete ? PreviewStyle.White() : PreviewStyle.Track());
      PreviewInk.Text(parent, labels[i], 21, x + 12.0, 107.0, 301.0, 39.0,
        complete ? PreviewStyle.Background() : PreviewStyle.Muted(), i == stage - 1);
      i += 1;
    };
  }

  public static func Build(main: ref<inkCanvas>, demo: ref<PreviewDemo>, start: Float,
      receiver: ref<IScriptable>) -> ref<PreviewScroll> {
    PreviewShell.Heading(main, "DELIVERIES", "Track your orders here and collect them when ready.");
    if ArraySize(demo.orders) == 0 {
      PreviewInk.Text(main, "No active deliveries. Browse the catalogue to place a test order.", 30,
        44.0, 190.0, 1388.0, 48.0, PreviewStyle.Muted(), false);
      return null;
    };
    let scroll = PreviewScroll.Build(main, 44.0, 162.0, 1388.0, main.GetHeight() - 248.0,
      Cast<Float>(ArraySize(demo.orders)) * 234.0 - 14.0, start);
    let i = 0;
    while i < ArraySize(demo.orders) {
      let order = demo.orders[i];
      let id = IntToString(order.id);
      let panel = PreviewInk.Frame(scroll.content, 0.0, Cast<Float>(i) * 234.0, 1388.0, 220.0,
        PreviewStyle.White(), PreviewStyle.Background());
      PreviewInk.Text(panel, order.product.name, 33, 28.0, 15.0, 960.0, 44.0, PreviewStyle.White(), true);
      PreviewInk.Text(panel, "#KOV-" + id, 31, 1000.0, 15.0, 358.0, 44.0,
        PreviewStyle.White(), true, textHorizontalAlignment.Right);
      PreviewInk.Text(panel, order.delivery.label + "  ·  Paid " + PreviewInk.Ed(order.total),
        24, 28.0, 61.0, 1320.0, 35.0, PreviewStyle.Muted(), false);
      PreviewDeliveries.Progress(panel, order.stage);
      let ready = order.stage == 4;
      PreviewInk.Button(panel, ready ? "COLLECT" : "SKIP 1 HOUR",
        StringToName((ready ? "collect:" : "advance:") + id), 28.0, 155.0, 255.0, 52.0, receiver, ready);
      i += 1;
    };
    scroll.ApplyPosition();
    return scroll;
  }

  public static func Confirm(main: ref<inkCanvas>, order: ref<PreviewOrder>, receiver: ref<IScriptable>) -> Void {
    PreviewShell.Heading(main, "CONFIRM COLLECTION", order.product.name + "  ·  #KOV-" + IntToString(order.id));
    let panel = PreviewInk.Frame(main, 44.0, 180.0, 1388.0, 235.0, PreviewStyle.White(), PreviewStyle.Background());
    PreviewInk.Text(panel, order.delivery.label, 35, 30.0, 29.0, 1328.0, 48.0, PreviewStyle.White(), true);
    PreviewDeliveries.Progress(panel, order.stage);
    PreviewInk.Text(panel, "Collect this test delivery.", 25, 30.0, 169.0, 1328.0, 40.0, PreviewStyle.Muted(), false);
    PreviewInk.Button(main, "BACK", n"back", 44.0, 466.0, 221.0, 75.0, receiver);
    PreviewInk.Button(main, "CONFIRM COLLECTION", n"confirm_collect", 285.0, 466.0, 360.0, 75.0, receiver, true);
  }
}
