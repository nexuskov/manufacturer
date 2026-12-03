module KOV.StorefrontPrototype

public class PreviewDeliveries {
  public static func Progress(parent: ref<inkCanvas>, stage: Int32, y: Float) -> Void {
    let labels = ["Verified", "Assembly", "In transit", "Ready"];
    let stepWidth = (parent.GetWidth() - 54.0) / 4.0;
    let i = 0;
    while i < ArraySize(labels) {
      let x = 18.0 + Cast<Float>(i) * (stepWidth + 6.0);
      PreviewInk.Rect(parent, x, y, stepWidth, 30.0, PreviewStyle.Track())
        .SetName(StringToName("stage_track_" + IntToString(i)));
      PreviewInk.Text(parent, labels[i], 19, x + 8.0, y, stepWidth - 16.0, 30.0, PreviewStyle.Muted(), false)
        .SetName(StringToName("stage_label_" + IntToString(i)));
      i += 1;
    };
    PreviewDeliveries.TintProgress(parent, stage);
  }

  private static func TintProgress(parent: ref<inkCanvas>, stage: Int32) -> Void {
    let i = 0;
    while i < 4 {
      let complete = i < stage;
      let index = IntToString(i);
      parent.GetWidget(StringToName("stage_track_" + index)).SetTintColor(complete ? PreviewStyle.White() : PreviewStyle.Track());
      let label = parent.GetWidget(StringToName("stage_label_" + index)) as inkText;
      label.SetTintColor(complete ? PreviewStyle.Background() : PreviewStyle.Muted());
      label.SetFontStyle(i == stage - 1 ? n"Bold" : n"Medium");
      i += 1;
    };
  }

  public static func Build(main: ref<inkCanvas>, demo: ref<PreviewDemo>, receiver: ref<IScriptable>) -> ref<PreviewScroll> {
    let scroll = PreviewShell.Page(main, 144.0);
    let page = scroll.content;
    PreviewShell.Heading(page, "DELIVERIES", "Track your orders here and collect them when ready.");
    let empty = PreviewInk.Text(page, "No active deliveries. Browse the catalogue to place a test order.", 25,
      0.0, 94.0, page.GetWidth(), 42.0, PreviewStyle.Muted(), false);
    empty.SetName(n"empty_orders");
    PreviewDeliveries.Refresh(scroll, demo, receiver);
    return scroll;
  }

  private static func RowName(id: Int32) -> CName {
    return StringToName("order_" + IntToString(id));
  }

  public static func RemoveOrder(page: ref<inkCanvas>, id: Int32) -> Void {
    let row = page.GetWidget(PreviewDeliveries.RowName(id));
    if IsDefined(row) { page.RemoveChild(row); };
  }

  public static func Refresh(scroll: ref<PreviewScroll>, demo: ref<PreviewDemo>, receiver: ref<IScriptable>) -> Void {
    let page = scroll.content;
    let count = ArraySize(demo.orders);
    page.GetWidget(n"empty_orders").SetVisible(count == 0);
    scroll.SetContentHeight(MaxF(144.0, 82.0 + Cast<Float>(count) * 184.0));
    let i = 0;
    while i < count {
      let order = demo.orders[i];
      let y = 92.0 + Cast<Float>(i) * 184.0;
      let row = page.GetWidget(PreviewDeliveries.RowName(order.id));
      if IsDefined(row) {
        row.SetMargin(0.0, y, 0.0, 0.0);
      } else {
        PreviewDeliveries.Row(page, order, y, receiver);
      };
      i += 1;
    };
  }

  public static func UpdateStage(page: ref<inkCanvas>, order: ref<PreviewOrder>) -> Void {
    let panel = page.GetWidget(PreviewDeliveries.RowName(order.id)) as inkCanvas;
    PreviewDeliveries.TintProgress(panel, order.stage);
    if order.stage == 4 {
      let id = IntToString(order.id);
      let button = panel.GetWidget(StringToName("advance:" + id)) as inkCanvas;
      button.SetName(StringToName("collect:" + id));
      button.GetWidget(n"preview_fill").SetTintColor(PreviewStyle.White());
      button.GetWidget(n"preview_hover").SetTintColor(PreviewStyle.Background());
      let label = button.GetWidget(n"preview_button_label") as inkText;
      label.SetText("COLLECT");
      label.SetTintColor(PreviewStyle.Background());
    };
  }

  private static func Row(page: ref<inkCanvas>, order: ref<PreviewOrder>, y: Float, receiver: ref<IScriptable>) -> Void {
    let id = IntToString(order.id);
    let width = page.GetWidth();
    let panel = PreviewInk.Frame(page, 0.0, y, width, 174.0, PreviewStyle.Edge(), PreviewStyle.Soft());
    panel.SetName(PreviewDeliveries.RowName(order.id));
    PreviewInk.Text(panel, order.product.name, 29, 18.0, 10.0, width - 195.0, 33.0, PreviewStyle.White(), true);
    PreviewInk.Text(panel, "#KOV-" + id, 25, width - 166.0, 10.0, 148.0, 33.0,
      PreviewStyle.White(), true, textHorizontalAlignment.Right);
    PreviewInk.Text(panel, order.delivery.label + "  ·  Paid " + PreviewInk.Ed(order.total),
      21, 18.0, 45.0, width - 36.0, 28.0, PreviewStyle.Muted(), false);
    PreviewDeliveries.Progress(panel, order.stage, 78.0);
    let ready = order.stage == 4;
    PreviewInk.Button(panel, ready ? "COLLECT" : "SKIP 1 HOUR",
      StringToName((ready ? "collect:" : "advance:") + id), 18.0, 118.0, 190.0, 42.0, receiver, ready);
  }

  public static func Confirm(main: ref<inkCanvas>, order: ref<PreviewOrder>, receiver: ref<IScriptable>) -> ref<PreviewScroll> {
    let scroll = PreviewShell.Page(main, 310.0);
    let page = scroll.content;
    PreviewShell.Heading(page, "CONFIRM COLLECTION", order.product.name + "  ·  #KOV-" + IntToString(order.id));
    let width = page.GetWidth();
    let panel = PreviewInk.Frame(page, 0.0, 92.0, width, 146.0, PreviewStyle.Edge(), PreviewStyle.Soft());
    PreviewInk.Text(panel, order.delivery.label, 29, 18.0, 12.0, width - 36.0, 42.0, PreviewStyle.White(), true);
    PreviewDeliveries.Progress(panel, order.stage, 63.0);
    PreviewInk.Text(panel, "Collect this test delivery.", 22, 18.0, 102.0, width - 36.0, 32.0, PreviewStyle.Muted(), false);
    PreviewInk.Button(page, "BACK", n"back", 0.0, 251.0, 136.0, 48.0, receiver);
    PreviewInk.Button(page, "CONFIRM COLLECTION", n"confirm_collect", 148.0, 251.0, 272.0, 48.0, receiver, true);
    return scroll;
  }
}
