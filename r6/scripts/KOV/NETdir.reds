import KOV.Core.*

@addField(BrowserController)
private let kovShell: ref<inkCanvas>;

@addField(BrowserController)
private let kovStorefront: ref<KOVStorefront>;

@addField(BrowserController)
private let kovPreviousPage: wref<inkWidget>;

@addField(BrowserController)
private let kovPreviousAddress: String;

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
  let label = KOVStorefrontCatalogue.Localized("Mod-KOV-Manufacturer-Contact", "Cyberware directory");
  let title = this.KOVText(tile, label, 42, 315.0, HDRColor(0.87, 1.0, 0.95, 1.0));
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
private final func KOVOpen() -> Void {
  if IsDefined(this.kovStorefront) { return; };
  if !IsDefined(this.m_currentPage) || !IsDefined(this.m_currentRequestedPage) || IsDefined(this.m_webPageSpawnRequest) {
    KOV_LogCommerce(0l, "netdir_open_blocked_page_not_ready", 0);
    return;
  };
  let parent = inkWidgetRef.Get(this.m_pageContentRoot) as inkCompoundWidget;
  if !IsDefined(parent) { return; };
  let size = parent.GetSize();
  if size.X <= 1.0 || size.Y <= 1.0 { size = parent.GetDesiredSize(); };
  if size.X <= 1.0 || size.Y <= 1.0 { size = this.m_currentPage.GetSize(); };
  if size.X <= 1.0 || size.Y <= 1.0 {
    KOV_LogCommerce(0l, "netdir_open_blocked_invalid_viewport", 0);
    return;
  };
  this.kovPreviousPage = this.m_currentPage;
  this.kovPreviousAddress = this.m_currentRequestedPage.GetAddress();
  this.kovPreviousPage.SetVisible(false);
  if IsDefined(this.kovDirectoryTile) { this.kovDirectoryTile.SetVisible(false); };
  this.kovShell = KOVStorefrontInk.Canvas(parent, 0.0, 0.0, size.X, size.Y);
  this.kovShell.SetAnchor(inkEAnchor.Fill);
  this.KOVPaint(this.kovShell, KOVStorefrontStyle.Background()).SetInteractive(false);
  let scale = KOVStorefront.ScaleFor(size);
  let root = KOVStorefrontInk.Canvas(this.kovShell, 0.0, 0.0, size.X / scale, size.Y / scale);
  root.SetRenderTransformPivot(0.0, 0.0);
  root.SetScale(Vector2(scale, scale));
  inkTextRef.SetText(this.m_addressText, this.kovDirectoryAddress);
  this.kovStorefront = new KOVStorefront();
  this.kovStorefront.Init(this, root, this.KOVStore(), this.GetOwnerGameObject());
  this.RegisterToGlobalInputCallback(n"OnPostOnRelative", this.kovStorefront, n"OnStorefrontWheel");
  KOV_LogCommerce(0l, "netdir_storefront_opened", 1);
}

@addMethod(BrowserController)
public final func KOVClose() -> Void {
  if !IsDefined(this.kovStorefront) { return; };
  this.UnregisterFromGlobalInputCallback(n"OnPostOnRelative", this.kovStorefront, n"OnStorefrontWheel");
  this.kovStorefront.DiscardQuote();
  let parent = this.kovShell.GetParentWidget() as inkCompoundWidget;
  if IsDefined(parent) { parent.RemoveChild(this.kovShell); };
  this.kovStorefront = null;
  this.kovShell = null;
  if IsDefined(this.kovPreviousPage) { this.kovPreviousPage.SetVisible(true); };
  if IsDefined(this.kovDirectoryTile) && IsDefined(this.kovDirectoryTile.GetParentWidget()) { this.kovDirectoryTile.SetVisible(true); };
  inkTextRef.SetText(this.m_addressText, this.kovPreviousAddress);
  this.kovPreviousPage = null;
  this.kovPreviousAddress = "";
}
