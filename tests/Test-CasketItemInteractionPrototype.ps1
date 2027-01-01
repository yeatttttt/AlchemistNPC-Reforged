# Real dormant controller logic extracted into a mocked native/UI harness.
# No game/UI pixels, purchase, activation, saves or network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$src=Get-Content -Raw -LiteralPath (Join-Path $root 'Interface/CasketItemInteractionPrototype.cs')
$refs=Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.cs' | Where-Object {$_.Name -ne 'CasketItemInteractionPrototype.cs'} | Select-String '\bCasketItemInteractionPrototype\b'
if($refs){throw 'Prototype unexpectedly wired to production item/system/UI'}
# Current Reforged identity and pinned ordinary Torch stock; old internal name is rejected, never an alias.
if($src -notmatch 'AlchemistNPCReforged/Architect/Torch' -or $src -notmatch 'TryGetMod\("AlchemistNPCReforged"' -or $src -match 'AlchemistNPCRebornAgain'){throw 'Current exact own shop identity drift'}
$architect=Get-Content -Raw -LiteralPath (Join-Path $root 'NPCs/Architect.cs')
$torch=[regex]::Match($architect,'(?s)new NPCShop\(Type,\s*Torch\)(.*?)\.Register\(\)')
if(!$torch.Success -or $torch.Groups[1].Value -notmatch 'new Item\(ItemID\.Torch\)\s*\{\s*shopCustomPrice\s*=\s*50\s*\}' -or $torch.Groups[1].Value -notmatch 'new Item\(ItemID\.TikiTorch\)\s*\{\s*shopCustomPrice\s*=\s*250\s*\}'){throw 'Architect Torch current stock/price source drift'}
$a=$src.IndexOf('internal sealed class CasketItemInteractionPrototype')
$body=$src.Substring($a);$body=$body.Substring(0,$body.LastIndexOf('}'))
$fixture=@"
using System;
using System.Linq;
using System.Collections.Generic;
namespace Terraria {public static class Program {public static bool IsMainThread=true;}}
namespace Fixture {
 public class GameTime {} public class SpriteBatch {}
 public struct Color {public Color(int r,int g,int b){} public static Color DimGray;}
 public enum Keys{Escape} public struct KeyboardState{public bool Escape;public bool IsKeyDown(Keys k)=>Escape;}
 public class Item{public int type,stack;public string Name="Casket";public bool IsAir=>type<=0||stack<=0;}
 public class DimensionalCasket{}
 public class Mod { public string Name="AlchemistNPCReforged"; } public static class ModLoader {public static Mod Loaded; public static bool TryGetMod(string name,out Mod loaded){loaded=Loaded;return Loaded!=null&&Loaded.Name==name;}}
 public class ModNPC { public NPC NPC; public int Type; public Mod Mod; }
 public class Architect:ModNPC {}
 public class Impostor:ModNPC {}
 public class AbstractNPCShop { public int NpcType=501; public string Name="Torch", FullName="AlchemistNPCReforged/Architect/Torch"; public int[] ActiveEntries={1}; }
 public static class NPCShopDatabase {public static AbstractNPCShop Shop;public static bool TryGetNPCShop(string name,out AbstractNPCShop shop){shop=Shop;return Shop!=null&&Shop.FullName==name;}}
 public static class ModContent{public static Architect Registered;public static int ItemType<T>()=>101;public static int NPCType<T>()=>501;public static T GetInstance<T>() where T:class=>Registered as T;}
 public static class NPCID{public const int Merchant=17,Demolitionist=38,ArmsDealer=19,Dryad=20,Mechanic=124,Wizard=108,Painter=207,DyeTrader=227,Steampunker=178,WitchDoctor=228,Cyborg=209,GoblinTinkerer=107,Pirate=229,Clothier=54,Truffle=160,Stylist=353,PartyGirl=208;}
 public static class NetmodeID{public const int SinglePlayer=0;}
 public class Player{
  public Item[] inventory=Enumerable.Range(0,59).Select(_=>new Item()).ToArray();
  public bool active=true,dead,mouseInterface;public int chest=-1,talkNPC=-1,sign=-1;
 }
 public class NPC{public bool active=true,friendly=true,townNPC=true;public int whoAmI,type;public ModNPC ModNPC;}
 public static class Main{
  public static bool dedServ,gameMenu,InReforgeMenu,hairWindow;
  public static int netMode,npcShop;public static Player LocalPlayer;public static NPC[] npc;
  public static object ActiveWorldFileData,ActivePlayerFileData;public static KeyboardState keyState;
 }
 public static class Lang{public static string GetNPCNameValue(int id)=>id switch{NPCID.Merchant=>"Merchant",NPCID.Demolitionist=>"Demolitionist",NPCID.ArmsDealer=>"ArmsDealer",NPCID.Dryad=>"Dryad",NPCID.Mechanic=>"Mechanic",NPCID.Wizard=>"Wizard",NPCID.Painter=>"Painter",NPCID.DyeTrader=>"DyeTrader",NPCID.Steampunker=>"Steampunker",NPCID.WitchDoctor=>"WitchDoctor",NPCID.Cyborg=>"Cyborg",NPCID.GoblinTinkerer=>"GoblinTinkerer",NPCID.Pirate=>"Pirate",NPCID.Clothier=>"Clothier",NPCID.Truffle=>"Truffle",NPCID.Stylist=>"Stylist",NPCID.PartyGirl=>"PartyGirl",_=>"Unknown"};}
 public static class Language{public static string GetTextValue(string key)=>key;}
 public class StyleDimension{public float Pixels,Percent;public void Set(float a,float b){Pixels=a;Percent=b;}}
 public class UIElement{public StyleDimension Width=new StyleDimension(),Height=new StyleDimension(),Top=new StyleDimension();public float HAlign,VAlign;public bool IsMouseHovering; public List<UIElement> Children=new List<UIElement>();public void Append(UIElement e)=>Children.Add(e);}
 public class UIState:UIElement{public virtual void OnInitialize(){}public virtual void Update(GameTime t){}}
 public class UIPanel:UIElement{public Color BackgroundColor;}
 public class UIText:UIElement{public string Text;public UIText(string text,float f=1){Text=text;}public void SetText(string s){Text=s;}}
 public class UITextPanel<T>:UIElement{public T Text;public event Action<object,object> OnLeftClick;public Color BackgroundColor;public UITextPanel(T t){Text=t;}public int ClickHandlers=>OnLeftClick==null?0:1;public void Click()=>OnLeftClick?.Invoke(null,this);}
 public class UserInterface{
  public static UIState Current;public void SetState(UIState s){Current=s;s?.OnInitialize();}
  public void Update(GameTime t)=>Current?.Update(t);public void Draw(SpriteBatch b,GameTime t){}
 }
 public static class CasketRouteManifest{
  public static bool Available=true;public static int Calls;public static string ArchitectName="AlchemistNPCReforged/Architect/Torch";public static bool TryResolve(string id,int slot,out string name,out int reason){
   Calls++;int type=id switch{"2"=>NPCID.Merchant,"3"=>NPCID.Demolitionist,"1"=>NPCID.ArmsDealer,"4"=>NPCID.Dryad,"8"=>NPCID.Mechanic,"10"=>NPCID.Wizard,"5"=>NPCID.Painter,"6"=>NPCID.DyeTrader,"9"=>NPCID.Steampunker,"11"=>NPCID.WitchDoctor,"12"=>NPCID.Cyborg,"7"=>NPCID.GoblinTinkerer,"13"=>NPCID.Pirate,"14"=>NPCID.Clothier,"15"=>NPCID.Truffle,"16"=>NPCID.Stylist,"17"=>NPCID.PartyGirl,"205"=>501,_=>-1};name=id=="205"?ArchitectName:"Terraria/"+Lang.GetNPCNameValue(type)+"/Shop";reason=0;return Available&&type>=0&&slot>=0&&slot<Main.npc.Length&&Main.npc[slot].type==type;}
 }
 public class DimensionalCasketShopSession{
  public static int OpenCalls,LastSlot,LastType,Abandons;public static string LastName;public static Action DuringOpen;
  public bool TryOpenResolved(Player p,int type,string name,int slot){
   OpenCalls++;LastSlot=slot;LastType=type;LastName=name;p.talkNPC=slot;Main.npcShop=1;DuringOpen?.Invoke();return true;
  }
  public void Abandon()=>Abandons++;
 }
 public class DimensionalCasketRangeProof:IDisposable{
  public static bool CanBegin=true,AcquireAllowed=true;public static int Acquires,Disposes;
  public bool Owned=true; public Func<bool> TargetAdmission;public bool IsOwned=>Owned&&(TargetAdmission==null||TargetAdmission());
  public static bool TryOpenOwned(DimensionalCasketShopSession s,Player p,Item item,int itemSlot,int slot,NPC npc,int type,string name,Func<bool> admission,out DimensionalCasketRangeProof proof,out string reason,Func<bool> exactTarget=null){
   proof=null;reason="mock"; if(!AcquireAllowed||!admission())return false;
   s.TryOpenResolved(p,type,name,slot);
   if(!admission()){s.Abandon();return false;}
   Acquires++;proof=new DimensionalCasketRangeProof{TargetAdmission=exactTarget};return true;
  }
  public bool ValidateOrRelease()=>IsOwned;
  public void Dispose(){Disposes++;if(IsOwned){Main.LocalPlayer.talkNPC=-1;Main.npcShop=0;Owned=false;}}
 }
 $body
 public static class Tests{
  static int checks;
  static void Check(bool success,string label){if(!success)throw new Exception(label);checks++;}
  static Player Reset(){
   Terraria.Program.IsMainThread=true;Main.dedServ=Main.gameMenu=Main.InReforgeMenu=Main.hairWindow=false;
   Main.netMode=Main.npcShop=0;Main.keyState=default;Main.ActiveWorldFileData=new object();Main.ActivePlayerFileData=new object();
   Main.LocalPlayer=new Player();Main.LocalPlayer.inventory[0]=new Item{type=101,stack=1};
   Main.npc=new[]{new NPC{whoAmI=0,type=NPCID.Merchant},new NPC{whoAmI=1,type=NPCID.Merchant}};
   DimensionalCasketRangeProof.CanBegin=DimensionalCasketRangeProof.AcquireAllowed=true;
   CasketRouteManifest.Available=true; CasketRouteManifest.Calls=0; CasketRouteManifest.ArchitectName="AlchemistNPCReforged/Architect/Torch";ModContent.Registered=new Architect{Type=501,Mod=new Mod()};NPCShopDatabase.Shop=new AbstractNPCShop();ModLoader.Loaded=ModContent.Registered.Mod;
   DimensionalCasketRangeProof.Acquires=DimensionalCasketRangeProof.Disposes=DimensionalCasketShopSession.OpenCalls=DimensionalCasketShopSession.Abandons=0;
   DimensionalCasketShopSession.DuringOpen=null;UserInterface.Current=null;return Main.LocalPlayer;
  }
  static UITextPanel<string> MerchantButton()=>UserInterface.Current.Children[0].Children.OfType<UITextPanel<string>>().First();
  static bool Present(CasketItemInteractionPrototype c,Player p)=>c.TryPresentItem(p,p.inventory[0]);
  static void NoShop(string label)=>Check(DimensionalCasketShopSession.OpenCalls==0&&DimensionalCasketRangeProof.Acquires==0,label);
  static NPC ArchitectNpc(int index) {
   var n=new NPC{whoAmI=index,type=501};
   n.ModNPC=new Architect{NPC=n,Type=501,Mod=ModContent.Registered.Mod};
   return n;
  }
  static UITextPanel<string> ArchitectButton()=>UserInterface.Current.Children[0].Children.OfType<UITextPanel<string>>().ElementAt(17);
  static Player ArchitectSetup(){var p=Reset();Main.npc=new[]{ArchitectNpc(0),ArchitectNpc(1)};return p;}
  public static int Run(){
   {
    var p=ArchitectSetup();var c=new CasketItemInteractionPrototype();
    Check(Present(c,p)&&ArchitectButton().ClickHandlers==1,"exact own Torch route enabled");
    Check(!c.TrySelect(UserInterface.Current,"206")&&!c.TrySelect(UserInterface.Current,"201")&&!c.TrySelect(UserInterface.Current,"7R"),"only Torch supported; no adjacent or special routes");
    ArchitectButton().Click();Check(c.HasOwnedShop&&DimensionalCasketShopSession.LastSlot==0&&DimensionalCasketShopSession.LastType==501&&DimensionalCasketShopSession.LastName=="AlchemistNPCReforged/Architect/Torch","exact native Torch name and NPC");
    ModLoader.Loaded=new Mod();Check(!c.HasOwnedShop,"live loaded registry replacement revokes proof");c.Cancel();
   }
   {
    var p=ArchitectSetup();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"live exact ModNPC setup");
    ArchitectButton().Click();Check(c.HasOwnedShop,"owned before ModNPC replacement");
    Main.npc[0].ModNPC=new Architect{NPC=Main.npc[0],Type=501,Mod=ModContent.Registered.Mod};Check(!c.HasOwnedShop,"live exact ModNPC replacement revokes proof");c.Cancel();
   }
   foreach(int fault in Enumerable.Range(0,15)){
    var p=ArchitectSetup();var c=new CasketItemInteractionPrototype();var n=Main.npc[0];
    Action change=()=>{switch(fault){
     case 0:n.ModNPC=new Impostor{NPC=n,Type=501,Mod=ModContent.Registered.Mod};break;
     case 1:n.ModNPC.Mod=new Mod();break;
     case 2:ModContent.Registered.Mod.Name="ForeignMod";break;
     case 3:n.ModNPC.NPC=Main.npc[1];break;
     case 4:n.ModNPC.Type=502;break;
     case 5:NPCShopDatabase.Shop=null;break;
     case 6:NPCShopDatabase.Shop=new AbstractNPCShop();break;
     case 7:NPCShopDatabase.Shop.Name="Candle";break;
     case 8:NPCShopDatabase.Shop.NpcType=502;break;
     case 9:NPCShopDatabase.Shop.ActiveEntries=Array.Empty<int>();break;case 10:n.ModNPC.Mod=ModContent.Registered.Mod=new Mod();break;case 11:ModLoader.Loaded=null;break;case 12:ModLoader.Loaded=new Mod();break;case 13:ModContent.Registered.Mod.Name="AlchemistNPCRebornAgain";break;case 14:NPCShopDatabase.Shop.FullName="AlchemistNPCRebornAgain/Architect/Torch";break;}};
    Check(Present(c,p)&&ArchitectButton().ClickHandlers==1,"valid before alteration "+fault);change();
    ArchitectButton().Click();NoShop("changed owner/registration cannot open "+fault);c.Cancel();
   }
   {
    var p=ArchitectSetup();var c=new CasketItemInteractionPrototype();CasketRouteManifest.ArchitectName="AlchemistNPCReforged/Architect/Candle";
    Check(Present(c,p)&&ArchitectButton().ClickHandlers==0,"wrong resolved named shop disabled");NoShop("no fallback");c.Cancel();
   }
   {
    var p=ArchitectSetup();var c=new CasketItemInteractionPrototype();Main.npc[0].ModNPC=new Impostor{NPC=Main.npc[0],Type=501,Mod=ModContent.Registered.Mod};
    Check(Present(c,p)&&ArchitectButton().ClickHandlers==0,"impostor exact numeric type disabled");NoShop("no second same-type fallback");c.Cancel();
   }
   {
    var p=ArchitectSetup();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"Torch stale item setup");p.inventory[0]=new Item{type=101,stack=1};ArchitectButton().Click();NoShop("Torch stale exact item");c.Cancel();
    p=ArchitectSetup();c=new CasketItemInteractionPrototype();Check(Present(c,p),"Torch stale world setup");Main.ActiveWorldFileData=new object();ArchitectButton().Click();NoShop("Torch stale world");c.Cancel();
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();
    Check(Present(c,p)&&c.SelectorVisible&&c.DisplayedNpcIndex==0,"explicit item enters selector");NoShop("selector does not hook or open shop");
    Check(!Present(c,p)&&!c.TrySelect(UserInterface.Current,"1")&&!c.TrySelect(UserInterface.Current,"7R"),"overlap and unresolved routes refused");NoShop("unresolved route no fallback");
    Check(MerchantButton().Text=="Merchant"&&MerchantButton().ClickHandlers==1,"native label and one real handler");
    MerchantButton().Click();
    Check(!c.SelectorVisible&&c.HasOwnedShop&&DimensionalCasketShopSession.LastSlot==0&&DimensionalCasketRangeProof.Acquires==1,"real button selects exact native slot and owns lease");
    c.Cancel();Check(!c.HasOwnedShop&&p.talkNPC<0&&Main.npcShop==0,"owned cancel");
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();
    Check(!c.TryPresentItem(p,new Item{type=101,stack=1}),"unowned lookalike item denied");
    p.chest=1;Check(!Present(c,p),"native chest busy denied");p.chest=-1;
    Terraria.Program.IsMainThread=false;Check(!Present(c,p),"worker denied");Terraria.Program.IsMainThread=true;NoShop("invalid item/context no shop");
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"present for stale item");
    p.inventory[0]=new Item{type=101,stack=1};MerchantButton().Click();NoShop("same-type replacement item denied");c.Update(new GameTime());Check(!c.SelectorVisible,"stale selector dismissed");
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"present for stale merchant");
    Main.npc[0]=new NPC{whoAmI=0,type=NPCID.Merchant};MerchantButton().Click();NoShop("same-slot replacement denied, no second merchant fallback");c.Cancel();
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();CasketRouteManifest.Available=false;
    Check(Present(c,p)&&MerchantButton().ClickHandlers==0,"unavailable Merchant disabled without handler");
    CasketRouteManifest.Available=true;Check(!c.TrySelect(UserInterface.Current,"2"),"stale disabled selection cannot silently enable");NoShop("disabled route no shop");c.Cancel();
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"present route changes");
    CasketRouteManifest.Available=false;MerchantButton().Click();NoShop("registry re-resolution failure no native open");c.Cancel();
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"present for escape");
    Main.keyState.Escape=true;c.Update(new GameTime());Check(!c.SelectorVisible,"Escape closes selector");NoShop("Escape before selection no hook");
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"present for world identity");
    Main.ActiveWorldFileData=new object();MerchantButton().Click();NoShop("changed world denied");c.Update(new GameTime());Check(!c.SelectorVisible,"changed world dismissed");
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"present for lease failure");
    DimensionalCasketRangeProof.AcquireAllowed=false;Check(!c.TrySelect(UserInterface.Current,"2")&&!c.SelectorVisible&&!c.HasOwnedShop,"failed lease never reported as Casket success");
    Check(DimensionalCasketShopSession.OpenCalls==0&&DimensionalCasketRangeProof.Disposes==0&&Main.npcShop==0,"registration failure before any native write");
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"present for reentrant cancel");
    DimensionalCasketShopSession.DuringOpen=c.Cancel;
    Check(!c.TrySelect(UserInterface.Current,"2")&&!c.SelectorVisible&&DimensionalCasketRangeProof.Acquires==0,"reentrant selector cancellation denies hook");
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();
    Check(Present(c,p),"first selector for stale callbacks");var old=UserInterface.Current;
    var oldButtons=old.Children[0].Children.OfType<UITextPanel<string>>().ToArray();
    c.Cancel();Check(Present(c,p),"replacement selector");
    oldButtons[0].Click();oldButtons[1].Click();oldButtons.Last().Click();
    Check(c.SelectorVisible&&UserInterface.Current!=old,"stale select and close cannot affect replacement");NoShop("stale callbacks no native writes");c.Cancel();
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"present exact item slot");
    p.inventory[1]=p.inventory[0];p.inventory[0]=new Item{type=101,stack=1};
    MerchantButton().Click();NoShop("item moved to another slot cannot select");c.Cancel();
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();
    Main.npc=new[]{new NPC{whoAmI=0,type=NPCID.Merchant},new NPC{whoAmI=1,type=NPCID.Demolitionist},new NPC{whoAmI=2,type=NPCID.Demolitionist}};
    Check(Present(c,p),"present both eligible routes");
    var buttons=UserInterface.Current.Children[0].Children.OfType<UITextPanel<string>>().ToArray();
    Check(buttons.Length==19&&buttons[1].Text=="Demolitionist"&&buttons[1].ClickHandlers==1,"exact second named route enabled");
    buttons[1].Click();
    Check(c.HasOwnedShop&&DimensionalCasketShopSession.LastSlot==1&&DimensionalCasketShopSession.LastType==NPCID.Demolitionist&&DimensionalCasketShopSession.LastName=="Terraria/Demolitionist/Shop","selected route resolves exact named shop and target");
    c.Cancel();Check(!c.HasOwnedShop&&p.talkNPC<0,"second route closes through owned path");
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"present without demolitionist");
    var second=UserInterface.Current.Children[0].Children.OfType<UITextPanel<string>>().ElementAt(1);
    Check(second.ClickHandlers==0,"missing demolitionist disabled");
    Main.npc[1].type=NPCID.Demolitionist;Check(!c.TrySelect(UserInterface.Current,"3"),"new target cannot enable stale disabled route");NoShop("missing route never falls back to merchant");c.Cancel();
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();
    Main.npc=new[]{new NPC{whoAmI=0,type=NPCID.Merchant},new NPC{whoAmI=1,type=NPCID.Demolitionist},new NPC{whoAmI=2,type=NPCID.Demolitionist}};
    Check(Present(c,p),"present for stale demolitionist");
    Main.npc[1]=new NPC{whoAmI=1,type=NPCID.Demolitionist};
    Check(!c.TrySelect(UserInterface.Current,"3"),"replacement same-slot demolitionist denied");NoShop("no cross-route or second same-type fallback");
    Check(c.TrySelect(UserInterface.Current,"2")&&DimensionalCasketShopSession.LastType==NPCID.Merchant,"independent explicit merchant route remains available");c.Cancel();
   }
   foreach(var route in new[]{(Id:"1",Type:NPCID.ArmsDealer,Button:2),(Id:"4",Type:NPCID.Dryad,Button:3),(Id:"8",Type:NPCID.Mechanic,Button:4),(Id:"10",Type:NPCID.Wizard,Button:5),(Id:"5",Type:NPCID.Painter,Button:6),(Id:"6",Type:NPCID.DyeTrader,Button:7),(Id:"9",Type:NPCID.Steampunker,Button:8),(Id:"11",Type:NPCID.WitchDoctor,Button:9),(Id:"12",Type:NPCID.Cyborg,Button:10),(Id:"7",Type:NPCID.GoblinTinkerer,Button:11),(Id:"13",Type:NPCID.Pirate,Button:12),(Id:"14",Type:NPCID.Clothier,Button:13),(Id:"15",Type:NPCID.Truffle,Button:14),(Id:"16",Type:NPCID.Stylist,Button:15),(Id:"17",Type:NPCID.PartyGirl,Button:16)})
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();
    Main.npc=new[]{new NPC{whoAmI=0,type=NPCID.Merchant},new NPC{whoAmI=1,type=route.Type},new NPC{whoAmI=2,type=route.Type}};
    Check(Present(c,p),"present explicit route "+route.Id);
    var buttons=UserInterface.Current.Children[0].Children.OfType<UITextPanel<string>>().ToArray();
    Check(buttons.Length==19&&buttons[route.Button].Text==Lang.GetNPCNameValue(route.Type)&&buttons[route.Button].ClickHandlers==1,"exact label and enabled handler "+route.Id);
    Check(!c.TrySelect(UserInterface.Current,"16R")&&!c.TrySelect(UserInterface.Current,"7R")&&!c.TrySelect(UserInterface.Current,"18"),"unlisted callbacks refused even with eligible route");
    buttons[route.Button].Click();Check(c.HasOwnedShop&&DimensionalCasketShopSession.LastSlot==1&&DimensionalCasketShopSession.LastType==route.Type&&DimensionalCasketShopSession.LastName=="Terraria/"+Lang.GetNPCNameValue(route.Type)+"/Shop","exact selected name,type,slot "+route.Id);c.Cancel();
    p=Reset();c=new CasketItemInteractionPrototype();Check(Present(c,p),"present absent route");
    Check(UserInterface.Current.Children[0].Children.OfType<UITextPanel<string>>().ElementAt(route.Button).ClickHandlers==0,"absent route disabled");
    Main.npc[1].type=route.Type;Check(!c.TrySelect(UserInterface.Current,route.Id),"late vendor cannot enable stale selection");NoShop("no cross-route fallback");c.Cancel();
    p=Reset();c=new CasketItemInteractionPrototype();Main.npc=new[]{new NPC{whoAmI=0,type=NPCID.Merchant},new NPC{whoAmI=1,type=route.Type},new NPC{whoAmI=2,type=route.Type}};
    Check(Present(c,p),"present for stale vendor");Main.npc[1]=new NPC{whoAmI=1,type=route.Type};
    Check(!c.TrySelect(UserInterface.Current,route.Id),"same type and slot replacement denied");NoShop("no second matching vendor or alternative route fallback");c.Cancel();
   }
   {
    var p=Reset();var c=new CasketItemInteractionPrototype();Check(Present(c,p),"layout fixture actual controller");
    var panel=(UIPanel)UserInterface.Current.Children[0];var buttons=panel.Children.OfType<UITextPanel<string>>().ToArray();
    Check(buttons.Length==19&&panel.Width.Pixels==570&&panel.Height.Pixels==553,"eighteen routes plus close, nine bounded rows");
    const float minimumWidth=800,minimumHeight=720,panelPadding=12;
    float innerWidth=panel.Width.Pixels-2*panelPadding,innerHeight=panel.Height.Pixels-2*panelPadding;
    Check(panel.Width.Pixels<=minimumWidth&&panel.Height.Pixels<=minimumHeight,"panel fits conservative minimum logical viewport");
    var rects=buttons.Select(b=>new{X=(innerWidth-b.Width.Pixels)*b.HAlign,Y=b.Top.Pixels,W=b.Width.Pixels,H=b.Height.Pixels}).ToArray();
    Check(rects.All(r=>r.X>=0&&r.Y>=0&&r.X+r.W<=innerWidth&&r.Y+r.H<=innerHeight),"all button logical rectangles inside inner panel");
    Check(rects.SelectMany((r,i)=>rects.Skip(i+1).Select(other=>r.X+r.W<=other.X||other.X+other.W<=r.X||r.Y+r.H<=other.Y||other.Y+other.H<=r.Y)).All(noOverlap=>noOverlap),"no route/close button overlap");
    Check(buttons[16].HAlign==0f&&buttons[16].Text=="PartyGirl"&&buttons[17].HAlign==1f,"final paired vendors");
    float status=panel.Children.OfType<UIText>().Last().Top.Pixels;
    Check(status>=rects.Take(18).Max(r=>r.Y+r.H)+6&&status+20<=rects.Last().Y,"status has separate row and conservative text height");c.Cancel();
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[Fixture.Tests]::Run()
Write-Output "CASKET_ITEM_INTERACTION_PASS checks=$n dormant actual controller, mocked UI/native calls; no production callsites"
