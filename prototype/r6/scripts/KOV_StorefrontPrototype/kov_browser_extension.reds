module KOV.StorefrontPrototype

@if(ModuleExists("BrowserExtension.Classes"))
import BrowserExtension.Classes.*
@if(ModuleExists("BrowserExtension.Classes"))
import BrowserExtension.DataStructures.*
@if(ModuleExists("BrowserExtension.Classes"))
import BrowserExtension.System.*

@if(ModuleExists("BrowserExtension.Classes"))
public class PreviewDirectoryListener extends BrowserEventsListener {
  public func Init(logic: ref<BrowserGameController>) -> Void {
    super.Init(logic);
    this.m_siteData.address = PreviewSession.Address();
    this.m_siteData.shortName = "KOV Storefront Preview";
    this.m_siteData.iconAtlasPath = PreviewInk.ArtworkAtlas();
    this.m_siteData.iconTexturePart = n"series_ALL";
  }

  // The host adds only the directory entry. The preview owns the route.
  public func GetWebPage(address: String) -> ref<inkCompoundWidget> { return null; }
}

@if(ModuleExists("BrowserExtension.Classes"))
@addField(BrowserGameController)
private let kovPreviewDirectoryListener: ref<PreviewDirectoryListener>;

@if(ModuleExists("BrowserExtension.Classes"))
@addMethod(BrowserGameController)
public final func KOVPreviewUsesFrameworkGrid() -> Bool {
  return IsDefined(this.kovPreviewDirectoryListener);
}

@if(ModuleExists("BrowserExtension.Classes"))
@addMethod(BrowserController)
private final func KOVPreviewHasFrameworkEntry() -> Bool {
  return IsDefined(this.m_gameController) && this.m_gameController.KOVPreviewUsesFrameworkGrid();
}

@if(!ModuleExists("BrowserExtension.Classes"))
@addMethod(BrowserController)
private final func KOVPreviewHasFrameworkEntry() -> Bool { return false; }

@if(ModuleExists("BrowserExtension.Classes"))
@wrapMethod(BrowserGameController)
protected cb func OnInitialize() -> Bool {
  let owner = this.GetOwnerEntity() as GameObject;
  if IsDefined(owner) {
    let framework = BrowserExtensionSystem.GetInstance(owner);
    if IsDefined(framework) && framework.IsEnabled() && !framework.ShouldBypassBrowserExtension() {
      this.kovPreviewDirectoryListener = new PreviewDirectoryListener();
      this.kovPreviewDirectoryListener.Init(this);
    };
  };
  return wrappedMethod();
}

@if(ModuleExists("BrowserExtension.Classes"))
@wrapMethod(BrowserGameController)
protected cb func OnUninitialize() -> Bool {
  if IsDefined(this.kovPreviewDirectoryListener) {
    this.kovPreviewDirectoryListener.Uninit();
    this.kovPreviewDirectoryListener = null;
  };
  return wrappedMethod();
}
