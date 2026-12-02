module KOV.Netdir.Interop

@if(ModuleExists("BrowserExtension.Classes"))
import BrowserExtension.Classes.*
@if(ModuleExists("BrowserExtension.Classes"))
import BrowserExtension.DataStructures.*
@if(ModuleExists("BrowserExtension.Classes"))
import BrowserExtension.System.*

@if(ModuleExists("BrowserExtension.Classes"))
public class KOVDirectoryListener extends BrowserEventsListener {
  public func Init(logic: ref<BrowserGameController>) {
    super.Init(logic);
    this.m_siteData.address = "NETdir://kov.manufacturer";
    this.m_siteData.shortName = "KOV Manufacturer";
    this.m_siteData.iconAtlasPath = r"base\\gameplay\\gui\\common\\icons\\attributes_icons.inkatlas";
    this.m_siteData.iconTexturePart = n"ico_tech";
  }

  // This listener contributes metadata only. Core owns the page and route.
  public func GetWebPage(address: String) -> ref<inkCompoundWidget> {
    return null;
  }
}

@if(ModuleExists("BrowserExtension.Classes"))
@addField(BrowserGameController)
private let kovGridListener: ref<KOVDirectoryListener>;

@if(ModuleExists("BrowserExtension.Classes"))
@wrapMethod(BrowserGameController)
protected cb func OnInitialize() -> Bool {
  let owner = this.GetOwnerEntity() as GameObject;
  if IsDefined(owner) {
    let host = BrowserExtensionSystem.GetInstance(owner);
    if IsDefined(host) && host.IsEnabled() && !host.ShouldBypassBrowserExtension() {
      if !IsDefined(this.kovGridListener) {
        this.kovGridListener = new KOVDirectoryListener();
        this.kovGridListener.Init(this);
      };
      this.KOVSetHostGridOwner(true);
    };
  };
  return wrappedMethod();
}

@if(ModuleExists("BrowserExtension.Classes"))
@wrapMethod(BrowserGameController)
protected cb func OnUninitialize() -> Bool {
  this.KOVSetHostGridOwner(false);
  if IsDefined(this.kovGridListener) {
    this.kovGridListener.Uninit();
    this.kovGridListener = null;
  };
  return wrappedMethod();
}
