import KOV.Core.*

@addField(BrowserController)
private let kovPanel: ref<inkVerticalPanel>;
@addField(BrowserController)
private let kovShell: ref<inkCanvas>;
@addField(BrowserController)
private let kovWidth: Float;
@addField(BrowserController)
private let kovCompact: Bool;
@addField(BrowserController)
private let kovHome: Bool;
@addField(BrowserController)
private let kovDevSettings: Bool;
@addField(BrowserController)
private let kovPreviousPage: wref<inkWidget>;
@addField(BrowserController)
private let kovPreviousAddress: String;
@addField(BrowserController)
private let kovShown: Bool;
@addField(BrowserController)
private let kovPage: Int32;
@addField(BrowserController)
private let kovProduct: String;
@addField(BrowserController)
private let kovSeries: String;
@addField(BrowserController)
private let kovTier: Int32;
@addField(BrowserController)
private let kovDetailPage: Int32;
@addField(BrowserController)
private let kovHistory: Bool;
@addField(BrowserController)
private let kovQuote: Int64;
@addField(BrowserController)
private let kovConfirmDevelopment: Bool;
@addField(BrowserController)
private let kovFeedback: String;

@addField(BrowserGameController)
private let kovHostOwnsGrid: Bool;

@addMethod(BrowserGameController)
public final func KOVSetHostGridOwner(owns: Bool) -> Void {
  this.kovHostOwnsGrid = owns;
  if owns {
    let browser = inkWidgetRef.GetController(this.m_logicControllerRef) as BrowserController;
    if IsDefined(browser) { browser.KOVRemoveDirectoryTile(); };
  };
}

@addMethod(BrowserGameController)
public final func KOVHostOwnsGrid() -> Bool {
  return this.kovHostOwnsGrid;
}

@wrapMethod(BrowserGameController)
protected cb func OnUninitialize() -> Bool {
  let browser = inkWidgetRef.GetController(this.m_logicControllerRef) as BrowserController;
  if IsDefined(browser) { browser.KOVClose(); browser.KOVRemoveDirectoryTile(); };
  return wrappedMethod();
}

@wrapMethod(BrowserGameController)
protected cb func OnInitialize() -> Bool {
  let owner = this.GetOwnerEntity() as GameObject;
  KOV_LogCommerce(0l, "netdir_browser_initialize", IsDefined(owner) ? 1 : 0);
  if IsDefined(owner) {
    this.KOVCheckWebsite(GameInstance.GetJournalManager(owner.GetGame()));
  };
  return wrappedMethod();
}

@addMethod(BrowserGameController)
public final func KOVCheckWebsite(journal: ref<JournalManager>) -> Void {
  if !IsDefined(journal) {
    KOV_LogCommerce(0l, "netdir_journal_manager_missing", 0);
    return;
  };
  let contact = journal.GetEntryByString("contacts/kov_manufacturer", "gameJournalContact");
  KOV_LogCommerce(0l, "netdir_archive_contact_lookup", IsDefined(contact) ? 1 : 0);
  let context: JournalRequestContext;
  context.stateFilter.active = true;
  context.stateFilter.inactive = true;
  context.stateFilter.succeeded = true;
  context.stateFilter.failed = true;
  let sites: array<wref<JournalEntry>>;
  let pages: array<wref<JournalEntry>>;
  journal.GetInternetSites(context, sites);
  journal.GetInternetPages(context, pages);
  KOV_LogCommerce(0l, "netdir_all_sites", ArraySize(sites));
  KOV_LogCommerce(0l, "netdir_all_pages", ArraySize(pages));

  let site = journal.GetEntryByString("internet_sites/kov_manufacturer", "gameJournalInternetSite") as JournalInternetSite;
  let page = journal.GetEntryByString("internet_sites/kov_manufacturer/store", "gameJournalInternetPage") as JournalInternetPage;
  for entry in sites {
    let candidate = entry as JournalInternetSite;
    if IsDefined(candidate) {
      let main = journal.GetMainInternetPage(candidate);
      if !IsDefined(site) && Equals(candidate.GetId(), "kov_manufacturer") { site = candidate; };
      if IsDefined(main) && (StrContains(main.GetAddress(), "reyescars.web") || StrContains(main.GetAddress(), "ezestates.web")) {
        KOV_LogCommerce(0l, "netdir_vanilla_site:" + this.KOVJournalPath(journal, candidate)
          + ":page=" + this.KOVJournalPath(journal, main), 1);
      };
      if IsDefined(main) && Equals(main.GetAddress(), "NETdir://kov.manufacturer") {
        site = candidate;
        page = main;
      };
    };
  };
  if !IsDefined(page) {
    for entry in pages {
      let candidate = entry as JournalInternetPage;
      if IsDefined(candidate) && Equals(candidate.GetAddress(), "NETdir://kov.manufacturer") {
        page = candidate;
        break;
      };
    };
  };

  this.KOVActivateDiscovered(journal, page, "page");
  this.KOVActivateDiscovered(journal, site, "site");
  if !IsDefined(site) { return; };
  let main = journal.GetMainInternetPage(site);
  let route = IsDefined(main) && Equals(main.GetAddress(), "NETdir://kov.manufacturer");
  KOV_LogCommerce(0l, "netdir_main_page_route", route ? 1 : 0);
  KOV_LogCommerce(0l, "netdir_icon_ref:" + NameToString(site.GetTexturePart()),
    ResRef.IsValid(site.GetAtlasPath()) && IsNameValid(site.GetTexturePart()) ? 1 : 0);
  let active: JournalRequestContext;
  let entries: array<wref<JournalEntry>>;
  active.stateFilter.active = true;
  journal.GetInternetSites(active, entries);
  KOV_LogCommerce(0l, "netdir_active_directory_position",
    site.IsIgnoredAtDesktop() ? 0 : ArrayFindFirst(entries, site) + 1);
}

@addMethod(BrowserGameController)
private final func KOVJournalPath(journal: ref<JournalManager>, entry: wref<JournalEntry>) -> String {
  let path: String;
  let depth: Int32 = 0;
  while IsDefined(entry) && depth < 16 {
    let id = entry.GetId();
    if NotEquals(id, "") { path = Equals(path, "") ? id : id + "/" + path; };
    entry = journal.GetParentEntry(entry);
    depth += 1;
  };
  return path;
}

@addMethod(BrowserGameController)
private final func KOVActivateDiscovered(journal: ref<JournalManager>, entry: wref<JournalEntry>, kind: String) -> Void {
  if !IsDefined(entry) {
    KOV_LogCommerce(0l, "netdir_journal_not_found_after_scan:" + kind, 0);
    return;
  };
  if NotEquals(journal.GetEntryState(entry), gameJournalEntryState.Active) {
    journal.ChangeEntryStateByHash(Cast<Uint32>(journal.GetEntryHash(entry)), gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
  };
  KOV_LogCommerce(0l, "netdir_journal_active:" + kind + ":" + this.KOVJournalPath(journal, entry),
    Equals(journal.GetEntryState(entry), gameJournalEntryState.Active) ? 1 : 0);
}

// Browser registration is per controller and precedes SetDefaultPage and
// the async directory spawn. The descriptor does not consume a stock slot.
@addField(BrowserController)
private let kovDirectoryAddress: String;
@addField(BrowserController)
private let kovDirectoryTile: ref<inkCanvas>;
@addField(BrowserController)
private let kovDirectorySeenInGrid: Bool;
@addField(BrowserController)
private let kovReflowedPage: wref<inkWidget>;
@addField(BrowserController)
private let kovOriginalMargin: inkMargin;
@addField(BrowserController)
private let kovOriginalScale: Vector2;
@addField(BrowserController)
private let kovOriginalAnchorPoint: Vector2;

@wrapMethod(BrowserController)
public final func Init(gameController: ref<BrowserGameController>) {
  this.kovDirectoryAddress = "NETdir://kov.manufacturer";
  this.kovDirectorySeenInGrid = false;
  KOV_LogCommerce(0l, "netdir_kov_registered", 1);
  wrappedMethod(gameController);
}

@wrapMethod(BrowserController)
public final func SetDefaultPage(const startingPage: script_ref<String>) {
  KOV_LogCommerce(0l, "netdir_tab_default:" + Deref(startingPage), 1);
  wrappedMethod(startingPage);
}

@addMethod(BrowserController)
public final func KOVRemoveDirectoryTile() -> Void {
  if IsDefined(this.kovReflowedPage) {
    this.kovReflowedPage.SetMargin(this.kovOriginalMargin);
    this.kovReflowedPage.SetScale(this.kovOriginalScale);
    this.kovReflowedPage.SetAnchorPoint(this.kovOriginalAnchorPoint);
  };
  this.kovReflowedPage = null;
  if !IsDefined(this.kovDirectoryTile) { return; };
  let parent = this.kovDirectoryTile.GetParentWidget() as inkCompoundWidget;
  if IsDefined(parent) { parent.RemoveChild(this.kovDirectoryTile); };
  this.kovDirectoryTile = null;
}

@wrapMethod(BrowserController)
protected cb func OnPageSpawned(widget: ref<inkWidget>, userData: ref<IScriptable>) -> Bool {
  let directory = NotEquals(this.kovDirectoryAddress, "") && IsDefined(this.m_currentRequestedPage)
    && Equals(this.m_currentRequestedPage.GetAddress(), "NETdir://ncity.pub") && IsDefined(widget.GetController() as WebPage);
  let result = wrappedMethod(widget, userData);
  if directory {
    let web = widget.GetController() as WebPage;
    if web.KOVHasDirectoryTile(this.kovDirectoryAddress) { this.kovDirectorySeenInGrid = true; };
    let hostOwnsGrid = IsDefined(this.m_gameController) && this.m_gameController.KOVHostOwnsGrid();
    if hostOwnsGrid || this.kovDirectorySeenInGrid {
      this.KOVRemoveDirectoryTile();
      KOV_LogCommerce(0l, "netdir_kov_in_native_grid", 1);
    } else {
      // Preserve the known working standalone entry when the host directory
      // does not expose a KOV slot.
      this.KOVMountDirectoryTile();
      if IsDefined(this.kovDirectoryTile) {
        let margin = widget.GetMargin();
        let scale = widget.GetScale();
        this.kovReflowedPage = widget;
        this.kovOriginalMargin = margin;
        this.kovOriginalScale = scale;
        this.kovOriginalAnchorPoint = widget.GetAnchorPoint();
        widget.SetAnchorPoint(0.0, 0.0);
        widget.SetMargin(margin.left + 400.0, margin.top, margin.right, margin.bottom);
        widget.SetScale(Vector2(scale.X * 0.84, scale.Y * 0.84));
        KOV_LogCommerce(0l, "netdir_kov_standalone_entry", 1);
      };
    };
  };
  return result;
}

@addField(WebPage)
private let kovIconInset: ref<inkCanvas>;
@addField(WebPage)
private let kovIconSlot: Int32;

@addMethod(WebPage)
private final func KOVClearIconInset() -> Void {
  if IsDefined(this.kovIconInset) {
    let parent = this.kovIconInset.GetParentWidget() as inkCompoundWidget;
    if IsDefined(parent) { parent.RemoveChild(this.kovIconInset); };
  };
  this.kovIconInset = null;
  this.kovIconSlot = 0;
}

@wrapMethod(WebPage)
private final func ClearSlot(number: Int32) -> Bool {
  if number == this.kovIconSlot { this.KOVClearIconInset(); };
  return wrappedMethod(number);
}

@wrapMethod(WebPage)
private final func SetSlot(number: Int32, const shortName: script_ref<String>, const pageAddress: script_ref<String>,
  iconAtlasPath: ResRef, iconTexturePart: CName) {
  if number == this.kovIconSlot { this.KOVClearIconInset(); };
  if NotEquals(Deref(pageAddress), "NETdir://kov.manufacturer") {
    wrappedMethod(number, shortName, pageAddress, iconAtlasPath, iconTexturePart);
    return;
  };
  let target = inkWidgetRef.Get(this.GetImageRef(this.GetRefName(this.HOME_IMAGE_NAME, number))) as inkImage;
  if !IsDefined(target) {
    wrappedMethod(number, shortName, pageAddress, iconAtlasPath, iconTexturePart);
    return;
  };
  // Adding a sibling to a flow container would create an extra layout item.
  let parent = target.GetParentWidget() as inkCanvas;
  let size = target.GetSize();
  if size.X <= 16.0 || size.Y <= 16.0 { size = target.GetDesiredSize(); };
  if !IsDefined(parent) || size.X <= 16.0 || size.Y <= 16.0 {
    wrappedMethod(number, shortName, pageAddress, iconAtlasPath, iconTexturePart);
    return;
  };

  this.KOVClearIconInset();
  // Vanilla website artwork has the frame baked into its atlas part.
  // Keep the original link widget, cover its inner artwork, and draw the KOV glyph.
  wrappedMethod(number, shortName, pageAddress,
    r"base\\gameplay\\gui\\world\\internet\\templates\\atlases\\icons_atlas.inkatlas", n"auto_fixer");
  let inset = new inkCanvas();
  inset.SetSize(size);
  inset.SetAnchor(target.GetAnchor());
  inset.SetAnchorPoint(target.GetAnchorPoint());
  inset.SetHAlign(target.GetHAlign());
  inset.SetVAlign(target.GetVAlign());
  inset.SetMargin(target.GetMargin());
  inset.SetScale(target.GetScale());
  inset.SetInteractive(false);
  inset.Reparent(parent);
  let fill = new inkRectangle();
  fill.SetAnchor(inkEAnchor.Fill);
  fill.SetMargin(8.0, 8.0, 8.0, 8.0);
  fill.SetTintColor(HDRColor(0.037, 0.14, 0.16, 1.0));
  fill.SetInteractive(false);
  fill.Reparent(inset);
  let icon = new inkImage();
  icon.SetAtlasResource(iconAtlasPath);
  icon.SetTexturePart(iconTexturePart);
  icon.SetAnchor(inkEAnchor.Centered);
  icon.SetAnchorPoint(0.5, 0.5);
  icon.SetSize(size.X * 0.72, size.Y * 0.72);
  icon.SetInteractive(false);
  icon.Reparent(inset);
  this.kovIconInset = inset;
  this.kovIconSlot = number;
}

@addMethod(WebPage)
public final func KOVHasDirectoryTile(address: String) -> Bool {
  let slot: Int32 = 1;
  while slot <= 60 {
    let image = this.GetImageRef(this.GetRefName(this.HOME_IMAGE_NAME, slot));
    if inkWidgetRef.IsValid(image) && inkWidgetRef.IsVisible(image) {
      let link = inkWidgetRef.GetController(image) as LinkController;
      if IsDefined(link) && Equals(link.GetLinkAddress(), address) { return true; };
    };
    slot += 1;
  };
  return false;
}

@addMethod(BrowserController)
private final func KOVMountDirectoryTile() -> Void {
  this.KOVRemoveDirectoryTile();
  let parent = inkWidgetRef.Get(this.m_pageContentRoot) as inkCompoundWidget;
  if !IsDefined(parent) {
    KOV_LogCommerce(0l, "netdir_kov_tile_missing_content_root", 0);
    return;
  };
  let tile = new inkCanvas();
  tile.SetAnchor(inkEAnchor.TopLeft);
  tile.SetMargin(30.0, 170.0, 0.0, 0.0);
  tile.SetSize(335.0, 335.0);
  tile.Reparent(parent);
  this.kovDirectoryTile = tile;
  this.KOVPaint(tile, HDRColor(0.19, 0.45, 0.44, 1.0));
  let face = this.KOVPaint(tile, HDRColor(0.037, 0.14, 0.16, 1.0));
  face.SetMargin(3.0, 3.0, 3.0, 3.0);

  let image = new inkImage();
  image.SetAtlasResource(r"base\\gameplay\\gui\\common\\icons\\attributes_icons.inkatlas");
  image.SetTexturePart(n"ico_tech");
  image.SetAnchor(inkEAnchor.TopCenter);
  image.SetAnchorPoint(0.5, 0.0);
  image.SetMargin(0.0, 24.0, 0.0, 0.0);
  image.SetSize(205.0, 205.0);
  image.Reparent(tile);
  let title = this.KOVText(tile, "KOV Manufacturer", 42, 315.0, HDRColor(0.87, 1.0, 0.95, 1.0));
  title.SetAnchor(inkEAnchor.BottomCenter);
  title.SetAnchorPoint(0.5, 1.0);
  title.SetMargin(0.0, 0.0, 0.0, 20.0);
  image.SetInteractive(true);
  title.SetInteractive(true);
  image.RegisterToCallback(n"OnRelease", this, n"OnKOVDirectoryTileReleased");
  title.RegisterToCallback(n"OnRelease", this, n"OnKOVDirectoryTileReleased");
}

@addMethod(BrowserController)
private cb func OnKOVDirectoryTileReleased(event: ref<inkPointerEvent>) -> Bool {
  if !event.IsAction(n"click") && !event.IsAction(n"tap") { return false; };
  KOV_LogCommerce(0l, "netdir_kov_tile_click", 1);
  this.LoadWebPage(this.kovDirectoryAddress);
  return true;
}

@wrapMethod(BrowserController)
private final func LoadWebPage(const address: script_ref<String>) {
  if Equals(Deref(address), "NETdir://kov.manufacturer") {
    KOV_LogCommerce(0l, "netdir_kov_route_requested", 1);
    this.KOVOpen();
  } else {
    this.KOVClose();
    // UnloadCurrentWebsite removes the mounted tile together with its page.
    wrappedMethod(address);
  };
}

@addMethod(BrowserController)
private final func KOVStore() -> ref<KOVOrderStore> {
  let owner = this.GetOwnerGameObject();
  if !IsDefined(owner) { return null; };
  return GameInstance.GetScriptableSystemsContainer(owner.GetGame()).Get(n"KOV.Core.KOVOrderStore") as KOVOrderStore;
}

@addMethod(BrowserController)
private final func KOVPaint(parent: ref<inkCompoundWidget>, color: HDRColor) -> ref<inkRectangle> {
  let surface = new inkRectangle();
  surface.SetAnchor(inkEAnchor.Fill);
  surface.SetTintColor(color);
  surface.Reparent(parent);
  return surface;
}

@addMethod(BrowserController)
private final func KOVText(parent: ref<inkCompoundWidget>, label: String, size: Int32, width: Float, color: HDRColor) -> ref<inkText> {
  let text = new inkText();
  text.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
  text.SetFontStyle(n"Medium");
  text.SetFontSize(size);
  text.SetTintColor(color);
  text.SetText(label);
  text.SetWrapping(true, width);
  text.SetFitToContent(true);
  text.Reparent(parent);
  return text;
}

@addMethod(BrowserController)
private final func KOVRow(parent: ref<inkCompoundWidget>, label: String, action: String) -> Void {
  if Equals(label, "") { return; };
  if Equals(action, "") {
    this.KOVText(parent, label, 46, this.kovWidth - 180.0, HDRColor(0.86, 0.93, 0.92, 1.0));
  } else {
    this.KOVButton(parent, label, action, 650.0, false);
  };
}

@addMethod(BrowserController)
private final func KOVButton(parent: ref<inkCompoundWidget>, label: String, action: String, width: Float, selected: Bool) -> ref<inkCanvas> {
  let button = new inkCanvas();
  button.SetSize(width, 78.0);
  button.SetName(selected ? n"KOVSelectedButton" : n"KOVButton");
  button.Reparent(parent);
  let enabled = NotEquals(action, "");

  // Use the painted base as the hit target. Border, face and text share its
  // local box. There is no drawing layer over the foreground.
  let base = this.KOVPaint(button, enabled ? HDRColor(0.19, 0.45, 0.44, 1.0) : HDRColor(0.18, 0.24, 0.25, 1.0));
  base.SetSize(width, 78.0);
  base.SetName(StringToName(action));
  let face = this.KOVPaint(button, enabled ? this.KOVButtonFace(selected, 0) : HDRColor(0.09, 0.12, 0.13, 1.0));
  face.SetMargin(3.0, 3.0, 3.0, 3.0);
  let title = this.KOVText(button, label, 42, width - 32.0,
    enabled ? HDRColor(0.87, 1.0, 0.95, 1.0) : HDRColor(0.56, 0.66, 0.66, 1.0));
  title.SetAnchor(inkEAnchor.CenterLeft);
  title.SetAnchorPoint(0.0, 0.5);
  title.SetMargin(16.0, 0.0, 0.0, 0.0);
  face.SetInteractive(false);
  title.SetInteractive(false);
  if enabled {
    base.SetInteractive(true);
    base.SetSupportFocus(true);
    base.RegisterToCallback(n"OnEnter", this, n"OnKOVEnter");
    base.RegisterToCallback(n"OnLeave", this, n"OnKOVLeave");
    base.RegisterToCallback(n"OnPress", this, n"OnKOVPress");
    base.RegisterToCallback(n"OnRelease", this, n"OnKOVLinkReleased");
  };
  return button;
}

@addMethod(BrowserController)
private final func KOVButtonFace(selected: Bool, state: Int32) -> HDRColor {
  if state == 2 { return HDRColor(0.045, 0.19, 0.17, 1.0); };
  if state == 1 { return selected ? HDRColor(0.13, 0.42, 0.36, 1.0) : HDRColor(0.08, 0.25, 0.25, 1.0); };
  return selected ? HDRColor(0.12, 0.32, 0.29, 1.0) : HDRColor(0.045, 0.14, 0.16, 1.0);
}

@addMethod(BrowserController)
private final func KOVSetButtonState(event: ref<inkPointerEvent>, state: Int32) -> Void {
  let target = event.GetCurrentTarget();
  if !IsDefined(target) { target = event.GetTarget(); };
  if !IsDefined(target) { return; };
  let button = target.GetParentWidget() as inkCanvas;
  if !IsDefined(button) || button.GetNumChildren() < 3 { return; };
  target.SetTintColor(state == 0 ? HDRColor(0.19, 0.45, 0.44, 1.0) : HDRColor(0.46, 1.0, 0.86, 1.0));
  button.GetWidgetByIndex(1).SetTintColor(this.KOVButtonFace(Equals(button.GetName(), n"KOVSelectedButton"), state));
}

@addMethod(BrowserController)
private cb func OnKOVEnter(event: ref<inkPointerEvent>) -> Bool {
  this.KOVSetButtonState(event, 1);
  return true;
}

@addMethod(BrowserController)
private cb func OnKOVLeave(event: ref<inkPointerEvent>) -> Bool {
  this.KOVSetButtonState(event, 0);
  return true;
}

@addMethod(BrowserController)
private cb func OnKOVPress(event: ref<inkPointerEvent>) -> Bool {
  if !event.IsAction(n"click") && !event.IsAction(n"tap") { return false; };
  this.KOVSetButtonState(event, 2);
  return true;
}

@addMethod(BrowserController)
private final func KOVArt(parent: ref<inkCompoundWidget>, artwork: String, width: Float, height: Float) -> Void {
  let image = new inkImage();
  let icon = TDBID.Create(artwork);
  if Equals(artwork, "") || !IsDefined(TweakDBInterface.GetUIIconRecord(icon)) {
    icon = t"UIIcon.ItemShadow_Cyberware";
  };
  image.SetSize(width, height);
  image.Reparent(parent);
  InkImageUtils.RequestSetImage(this, image, icon);
}

@addMethod(BrowserController)
private final func KOVCard(parent: ref<inkCompoundWidget>, title: String, detail: String, artwork: String, action: String, width: Float) -> Void {
  let card = new inkCanvas();
  card.SetSize(width, 295.0);
  card.Reparent(parent);
  this.KOVPaint(card, HDRColor(0.16, 0.30, 0.32, 1.0));
  let face = this.KOVPaint(card, HDRColor(0.045, 0.105, 0.125, 1.0));
  face.SetMargin(3.0, 3.0, 3.0, 3.0);
  let art = new inkCanvas();
  art.SetSize(154.0, 154.0);
  art.SetMargin(24.0, 22.0, 0.0, 0.0);
  art.Reparent(card);
  this.KOVArt(art, artwork, 150.0, 150.0);
  let copy = new inkVerticalPanel();
  copy.SetFitToContent(true);
  copy.SetMargin(198.0, 21.0, 24.0, 0.0);
  copy.SetChildMargin(inkMargin(0.0, 0.0, 0.0, 9.0));
  copy.Reparent(card);
  this.KOVText(copy, title, 53, width - 235.0, HDRColor(0.94, 1.0, 0.98, 1.0));
  this.KOVText(copy, detail, 38, width - 235.0, HDRColor(0.71, 0.86, 0.85, 1.0));
  let details = this.KOVButton(card, "View details", action, 320.0, false);
  details.SetAnchor(inkEAnchor.BottomLeft);
  details.SetAnchorPoint(0.0, 1.0);
  details.SetMargin(198.0, 0.0, 0.0, 17.0);
}

@addMethod(BrowserController)
private final func KOVOpen() -> Void {
  if this.kovShown { return; };
  if !IsDefined(this.m_currentPage) || !IsDefined(this.m_currentRequestedPage) || IsDefined(this.m_webPageSpawnRequest) {
    KOV_LogCommerce(0l, "netdir_open_blocked_page_not_ready", 0);
    return;
  };
  let parent = inkWidgetRef.Get(this.m_pageContentRoot) as inkCompoundWidget;
  if !IsDefined(parent) { return; };
  this.kovPreviousPage = this.m_currentPage;
  this.kovPreviousAddress = this.m_currentRequestedPage.GetAddress();
  this.kovPreviousPage.SetVisible(false);
  if IsDefined(this.kovDirectoryTile) { this.kovDirectoryTile.SetVisible(false); };
  let size = parent.GetSize();
  this.kovWidth = size.X > 1200.0 ? size.X : 2800.0;
  this.kovCompact = this.kovWidth < 2200.0;
  this.kovShell = new inkCanvas();
  this.kovShell.SetAnchor(inkEAnchor.Fill);
  this.kovShell.Reparent(parent);
  this.KOVPaint(this.kovShell, HDRColor(0.022, 0.055, 0.073, 1.0));
  this.kovPanel = new inkVerticalPanel();
  this.kovPanel.SetAnchor(inkEAnchor.Fill);
  this.kovPanel.SetMargin(62.0, 38.0, 62.0, 30.0);
  this.kovPanel.SetChildMargin(inkMargin(0.0, 0.0, 0.0, 17.0));
  this.kovPanel.Reparent(this.kovShell);
  this.kovHome = true;
  this.kovShown = true;
  inkTextRef.SetText(this.m_addressText, "NETdir://kov.manufacturer");
  this.KOVRender();
  KOV_LogCommerce(0l, "netdir_storefront_opened", 1);
}

@addMethod(BrowserController)
public final func KOVClose() -> Void {
  if !this.kovShown { return; };
  this.KOVDiscard();
  let parent = this.kovShell.GetParentWidget() as inkCompoundWidget;
  if IsDefined(parent) { parent.RemoveChild(this.kovShell); };
  this.kovShell = null;
  if IsDefined(this.kovPreviousPage) { this.kovPreviousPage.SetVisible(true); };
  if IsDefined(this.kovDirectoryTile) && IsDefined(this.kovDirectoryTile.GetParentWidget()) { this.kovDirectoryTile.SetVisible(true); };
  inkTextRef.SetText(this.m_addressText, this.kovPreviousAddress);
  this.kovPanel = null;
  this.kovPreviousPage = null;
  this.kovShown = false;
  this.kovSeries = "";
  this.kovProduct = "";
  this.kovFeedback = "";
  this.kovPage = 0;
  this.kovTier = 0;
  this.kovDetailPage = 0;
  this.kovHistory = false;
  this.kovConfirmDevelopment = false;
  this.kovDevSettings = false;
}

@addMethod(BrowserController)
private final func KOVDiscard() -> Void {
  let store = this.KOVStore();
  if IsDefined(store) && this.kovQuote > 0l { store.DiscardQuote(this.kovQuote); };
  this.kovQuote = 0l;
}

@addMethod(BrowserController)
private final func KOVLocalized(key: String, fallback: String) -> String {
  if Equals(key, "") { return fallback; };
  let translated = GetLocalizedText(key);
  return Equals(translated, "") || Equals(translated, key) ? fallback : translated;
}

@addMethod(BrowserController)
private final func KOVRender() -> Void {
  let panel = this.kovPanel;
  if !IsDefined(panel) { return; };
  panel.RemoveAllChildren();
  this.KOVText(panel, this.KOVLocalized("Mod-KOV-Manufacturer-Contact", "KOV Manufacturer"), 82,
    this.kovWidth - 120.0, HDRColor(0.82, 1.0, 0.94, 1.0));
  let nav = this.KOVRail(panel);
  let tabWidth = (this.kovWidth - 166.0) / 4.0;
  this.KOVButton(nav, "Overview", "overview", tabWidth, this.kovHome);
  this.KOVButton(nav, "Catalogue", "catalogue", tabWidth, !this.kovHome && !this.kovHistory);
  this.KOVButton(nav, "Order history", "history", tabWidth, this.kovHistory);
  this.KOVButton(nav, "Return to NETdir", "close", tabWidth, false);
  if NotEquals(this.kovFeedback, "") { this.KOVRow(panel, this.kovFeedback, ""); };
  let store = this.KOVStore();
  if this.kovHome {
    this.KOVRenderHome(store);
  } else {
    if this.kovHistory {
      this.KOVRenderHistory(store);
    } else {
      if NotEquals(this.kovProduct, "") {
        this.KOVRenderProduct(store);
      } else {
        this.KOVRenderDirectory();
      };
    };
  };
}

@addMethod(BrowserController)
private final func KOVRail(parent: ref<inkCompoundWidget>) -> ref<inkHorizontalPanel> {
  let rail = new inkHorizontalPanel();
  rail.SetFitToContent(true);
  rail.SetChildMargin(inkMargin(0.0, 0.0, 14.0, 0.0));
  rail.Reparent(parent);
  return rail;
}

@addMethod(BrowserController)
private final func KOVPageSize() -> Int32 {
  return this.kovCompact ? 1 : 2;
}

@addMethod(BrowserController)
private final func KOVCardWidth() -> Float {
  return (this.kovWidth - 124.0 - (this.kovCompact ? 0.0 : 14.0)) / Cast<Float>(this.KOVPageSize());
}

@addMethod(BrowserController)
private final func KOVExcerpt(value: String, limit: Int32) -> String {
  return StrLen(value) > limit ? StrMid(value, 0, limit) + "…" : value;
}

@addMethod(BrowserController)
private final func KOVProductTitle(index: Int32) -> String {
  return this.KOVLocalized(KOV_ProductField(index, "nameLocKey"), KOV_ProductField(index, "name"));
}

@addMethod(BrowserController)
private final func KOVProductSummary(index: Int32) -> String {
  let details = KOV_ProductField(index, "category") + " · " + IntToString(KOV_ProductPrice(index)) + " eddies";
  details += KOV_ProductIconic(index) ? " · Iconic Tier 5–5++" : " · Tier 5–5++";
  if Equals(KOV_ProductField(index, "flagship"), "true") { details += " · Flagship"; };
  return details + (KOV_ProductAvailable(index) ? "" : " · Unavailable");
}

@addMethod(BrowserController)
private final func KOVProductCard(parent: ref<inkCompoundWidget>, index: Int32) -> Void {
  this.KOVCard(parent, this.KOVExcerpt(this.KOVProductTitle(index), 44),
    this.KOVExcerpt(KOV_ProductField(index, "seriesName") + " · " + this.KOVProductSummary(index), 110), KOV_ProductField(index, "artwork"),
    "product:" + KOV_ProductField(index, "key"), this.KOVCardWidth());
}

@addMethod(BrowserController)
private final func KOVRenderHome(store: ref<KOVOrderStore>) -> Void {
  let panel = this.kovPanel;
  this.KOVRow(panel, "Precision cyberware from independent KOV series. Explore the catalogue and track deliveries here.", "");
  this.KOVText(panel, "Featured flagships", 58, this.kovWidth - 120.0, HDRColor(0.55, 0.95, 0.88, 1.0));
  let cards = this.KOVRail(panel);
  let i: Int32 = 0;
  let shown: Int32 = 0;
  while i < KOV_ProductCount() && shown < this.KOVPageSize() {
    if Equals(KOV_ProductField(i, "flagship"), "true") {
      this.KOVProductCard(cards, i);
      shown += 1;
    };
    i += 1;
  };
  if shown == 0 { this.KOVRow(panel, "No featured cyberware is currently registered.", ""); };
  if IsDefined(store) && store.DevelopmentAvailable() {
    this.KOVRow(panel, "Playtest settings", "settings");
    if this.kovDevSettings {
      if store.LiveEnabled() {
        this.KOVRow(panel, "Disable real effects", "disarm");
      } else {
        if this.kovConfirmDevelopment {
          this.KOVRow(panel, "Changes eddies and inventory. Use a disposable save.", "");
          this.KOVRow(panel, "Confirm live effects", "arm");
        } else {
          this.KOVRow(panel, "Enable development transactions", "request-arm");
        };
      };
    };
  };
}

@addMethod(BrowserController)
private final func KOVRenderDirectory() -> Void {
  let panel = this.kovPanel;
  let index: Int32 = 0;
  let row: Int32 = 0;
  let size = this.KOVPageSize();
  let first = this.kovPage * size;
  let seen: array<String>;
  if Equals(this.kovSeries, "") {
    this.KOVText(panel, "Series directory", 58, this.kovWidth - 120.0, HDRColor(0.55, 0.95, 0.88, 1.0));
  } else {
    this.KOVText(panel, this.KOVLocalized(KOV_SeriesField(this.kovSeries, "nameLocKey"),
      KOV_SeriesField(this.kovSeries, "name")), 58, this.kovWidth - 120.0, HDRColor(0.55, 0.95, 0.88, 1.0));
    this.KOVRow(panel, KOV_SeriesField(this.kovSeries, "branding"), "");
    this.KOVRow(panel, this.KOVExcerpt(this.KOVLocalized(KOV_SeriesField(this.kovSeries, "descriptionLocKey"),
      KOV_SeriesField(this.kovSeries, "description")), 170), "");
  };
  let cards = this.KOVRail(panel);
  while index < KOV_ProductCount() {
    let series = KOV_ProductField(index, "series");
    if Equals(this.kovSeries, "") {
      if !ArrayContains(seen, series) {
        ArrayPush(seen, series);
        if row >= first && row < first + size {
          let description = this.KOVLocalized(KOV_SeriesField(series, "descriptionLocKey"), KOV_SeriesField(series, "description"));
          let headline = this.KOVFlagship(series);
          let summary = Equals(headline, "") ? description : "Flagship: " + headline + " · " + description;
          this.KOVCard(cards, this.KOVExcerpt(this.KOVLocalized(KOV_SeriesField(series, "nameLocKey"),
            KOV_SeriesField(series, "name")), 44), this.KOVExcerpt(summary, 105),
            KOV_SeriesField(series, "artwork"), "series:" + series, this.KOVCardWidth());
        };
        row += 1;
      };
    } else {
      if Equals(series, this.kovSeries) {
        if row >= first && row < first + size { this.KOVProductCard(cards, index); };
        row += 1;
      };
    };
    index += 1;
  };
  if row == 0 { this.KOVRow(panel, "No series or products are available.", ""); };
  this.KOVPagination(row);
}

@addMethod(BrowserController)
private final func KOVFlagship(series: String) -> String {
  let i: Int32 = 0;
  while i < KOV_ProductCount() {
    if Equals(series, KOV_ProductField(i, "series")) && Equals(KOV_ProductField(i, "flagship"), "true") {
      return this.KOVProductTitle(i);
    };
    i += 1;
  };
  return "";
}

@addMethod(BrowserController)
private final func KOVPagination(count: Int32) -> Void {
  let rail = this.KOVRail(this.kovPanel);
  if this.kovPage > 0 { this.KOVButton(rail, "Previous page", "previous", 330.0, false); };
  if count > (this.kovPage + 1) * this.KOVPageSize() { this.KOVButton(rail, "Next page", "next", 330.0, false); };
}

@addMethod(BrowserController)
private final func KOVRenderProduct(store: ref<KOVOrderStore>) -> Void {
  let index: Int32 = 0;
  while index < KOV_ProductCount() {
    if Equals(this.kovProduct, KOV_ProductField(index, "key")) {
      let layout = this.KOVRail(this.kovPanel);
      this.KOVArt(layout, KOV_ProductField(index, "artwork"), 315.0, 315.0);
      let info = new inkVerticalPanel();
      info.SetFitToContent(true);
      info.SetChildMargin(inkMargin(0.0, 0.0, 0.0, 12.0));
      info.Reparent(layout);
      let width = this.kovWidth - 500.0;
      this.KOVText(info, this.KOVProductTitle(index), 66, width, HDRColor(0.90, 1.0, 0.96, 1.0));
      this.KOVText(info, this.KOVProductSummary(index), 43, width, HDRColor(0.68, 0.92, 0.85, 1.0));
      let description = this.KOVLocalized(KOV_ProductField(index, "descriptionLocKey"), KOV_ProductField(index, "description"));
      let start = this.kovDetailPage * 200;
      if StrLen(description) > start {
        this.KOVText(info, StrMid(description, start, 200), 46, width, HDRColor(0.87, 0.93, 0.94, 1.0));
      };
      if this.kovDetailPage > 0 || StrLen(description) > start + 200 {
        let detailNav = this.KOVRail(info);
        if this.kovDetailPage > 0 { this.KOVButton(detailNav, "Previous details", "details-prev", 365.0, false); };
        if StrLen(description) > start + 200 { this.KOVButton(detailNav, "More details", "details-next", 315.0, false); };
      };
      let tiers = this.KOVRail(info);
      this.KOVButton(tiers, "Tier 5", "tier:0", 205.0, this.kovTier == 0);
      this.KOVButton(tiers, "Tier 5+", "tier:1", 205.0, this.kovTier == 1);
      this.KOVButton(tiers, "Tier 5++", "tier:2", 205.0, this.kovTier == 2);
      if IsDefined(store) && KOV_ProductAvailable(index) {
        let quoted = store.QuotePrice(this.kovQuote);
        if quoted > 0 {
          let funds = store.DisplayFunds();
          let balance = funds < 0 ? "Balance unavailable" : "Available: " + IntToString(funds) + " eddies";
          this.KOVText(info, "Order total: " + IntToString(quoted) + " eddies · " + balance, 47, width, HDRColor(0.77, 1.0, 0.86, 1.0));
          if store.LiveEnabled() && funds >= quoted {
            this.KOVButton(info, "Confirm purchase", "checkout", 470.0, true);
          } else {
            this.KOVButton(info, "Confirm purchase", "", 470.0, false);
            this.KOVText(info, !store.LiveEnabled() ? "Enable transactions in Overview → Playtest settings." : "Insufficient funds or balance unavailable.", 43, width, HDRColor(1.0, 0.72, 0.47, 1.0));
          };
          this.KOVButton(info, "Cancel quote", "cancel-quote", 330.0, false);
        } else {
          this.KOVButton(info, "Review order", "quote", 430.0, true);
        };
      } else {
        let reason = KOV_ProductField(index, "unavailableReason");
        this.KOVText(info, Equals(reason, "") ? "Currently unavailable." : reason, 43, width, HDRColor(1.0, 0.72, 0.47, 1.0));
      };
      this.KOVButton(this.kovPanel, "Back to series", "back-series", 355.0, false);
      return;
    };
    index += 1;
  };
  this.KOVRow(this.kovPanel, "Product is no longer registered.", "");
}

@addMethod(BrowserController)
private final func KOVRenderHistory(store: ref<KOVOrderStore>) -> Void {
  if !IsDefined(store) || !store.Ready() {
    this.KOVRow(this.kovPanel, "Order history is unavailable in this session.", "");
    return;
  };
  let count = store.OrderCount();
  if count == 0 { this.KOVRow(this.kovPanel, "There are no orders in this save.", ""); };
  let size = this.KOVPageSize();
  let i = this.kovPage * size;
  while i < count && i < (this.kovPage + 1) * size {
    let labels: array<String> = ["Pending payment", "Paid", "Processing", "In transit",
      "Ready to collect", "Collected", "Cancelled", "Refund pending", "Refunded", "Recovery required"];
    let status = store.HistoryStatus(i);
    let label = status >= 0 && status < ArraySize(labels) ? labels[status] : "Unavailable";
    let band = new inkCanvas();
    band.SetSize(this.kovWidth - 125.0, 98.0);
    band.Reparent(this.kovPanel);
    this.KOVPaint(band, HDRColor(0.06, 0.16, 0.19, 1.0));
    let entry = this.KOVText(band, store.HistoryLabel(i) + "  ·  " + store.HistoryPayment(i) + "  ·  " + label,
      44, this.kovWidth - 175.0, HDRColor(0.86, 0.98, 0.94, 1.0));
    entry.SetMargin(18.0, 14.0, 10.0, 0.0);
    if status == 9 { this.KOVRow(this.kovPanel, "Effect unconfirmed. This order will not retry automatically.", ""); };
    if status == 4 && store.LiveEnabled() && store.IsLiveOrder(i) {
      this.KOVRow(this.kovPanel, "Collect", "collect:" + IntToString(i));
    };
    i += 1;
  };
  this.KOVRow(this.kovPanel, "Refresh orders", "refresh");
  this.KOVPagination(count);
}

@addMethod(BrowserController)
private cb func OnKOVLinkReleased(event: ref<inkPointerEvent>) -> Bool {
  if !event.IsAction(n"click") && !event.IsAction(n"tap") { return false; };
  this.KOVSetButtonState(event, 1);
  let target = event.GetCurrentTarget();
  if !IsDefined(target) { target = event.GetTarget(); };
  if !IsDefined(target) { return false; };
  let action = NameToString(target.GetName());
  if !this.kovShown { return false; };
  if Equals(action, "close") { this.KOVClose(); return true; };
  this.kovFeedback = "";
  let store = this.KOVStore();
  let parts = StrSplit(action, ":", false);
  if ArraySize(parts) == 0 { return false; };
  switch parts[0] {
    case "settings":
      this.kovDevSettings = !this.kovDevSettings;
      this.kovConfirmDevelopment = false;
      break;
    case "overview":
      this.KOVDiscard();
      this.kovHome = true;
      this.kovHistory = false;
      this.kovProduct = "";
      this.kovSeries = "";
      this.kovPage = 0;
      break;
    case "back-series":
      this.KOVDiscard();
      this.kovProduct = "";
      this.kovPage = 0;
      break;
    case "details-prev":
      if this.kovDetailPage > 0 { this.kovDetailPage -= 1; };
      break;
    case "details-next":
      this.kovDetailPage += 1;
      break;
    case "cancel-quote":
      this.KOVDiscard();
      break;
    case "request-arm":
      this.kovConfirmDevelopment = true;
      break;
    case "arm":
      if this.kovConfirmDevelopment && IsDefined(store) {
        this.kovFeedback = store.SetDevelopmentArmed(true, this.GetOwnerGameObject()) ? "Development transactions armed for this session."
          : "Could not arm. Check player state and ArchiveXL journal registration.";
      };
      this.kovConfirmDevelopment = false;
      break;
    case "disarm":
      if IsDefined(store) { store.SetDevelopmentArmed(false); };
      this.kovConfirmDevelopment = false;
      this.KOVDiscard();
      break;
    case "catalogue":
      this.kovHome = false;
      this.KOVDiscard();
      this.kovSeries = "";
      this.kovProduct = "";
      this.kovHistory = false;
      this.kovPage = 0;
      break;
    case "history":
      this.kovHome = false;
      this.KOVDiscard();
      this.kovHistory = true;
      this.kovPage = 0;
      break;
    case "series":
      if ArraySize(parts) != 2 { return false; };
      this.kovSeries = parts[1];
      this.kovPage = 0;
      break;
    case "product":
      if ArraySize(parts) != 2 { return false; };
      this.KOVDiscard();
      this.kovHome = false;
      this.kovProduct = parts[1];
      let key = StrSplit(this.kovProduct, "/", false);
      if ArraySize(key) == 2 { this.kovSeries = key[0]; };
      this.kovTier = 0;
      this.kovDetailPage = 0;
      break;
    case "previous":
      if this.kovPage > 0 { this.kovPage -= 1; };
      break;
    case "next":
      this.kovPage += 1;
      break;
    case "tier":
      this.KOVDiscard();
      if ArraySize(parts) != 2 { return false; };
      this.kovTier = Clamp(StringToInt(parts[1], 0), 0, 2);
      break;
    case "quote":
      this.KOVDiscard();
      if IsDefined(store) { this.kovQuote = store.Quote(this.kovProduct, this.kovTier); };
      if this.kovQuote <= 0l { this.kovFeedback = "The quote could not be issued."; };
      break;
    case "checkout":
      if IsDefined(store) {
        this.kovFeedback = store.CheckoutLive(this.kovQuote, this.GetOwnerGameObject()) ? "Order placed." : "Checkout could not be completed. Check order history.";
      };
      this.KOVDiscard();
      break;
    case "collect":
      if ArraySize(parts) != 2 { return false; };
      if IsDefined(store) {
        this.kovFeedback = store.CollectLive(StringToInt(parts[1], -1), this.GetOwnerGameObject()) ? "Item collected." : "Collection could not be completed. Check order history.";
      };
      break;
  };
  this.KOVRender();
  return true;
}
