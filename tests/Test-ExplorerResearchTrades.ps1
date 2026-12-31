# Production-extracted Explorer chat/transaction fixture. No game, saves, optional mods or network.
$ErrorActionPreference='Stop'
$s=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/Explorer.cs')
function Slice([string]$a,[string]$b) {
    $start=$s.IndexOf($a); $end=$s.IndexOf($b,$start)
    if($start -lt 0 -or $end -le $start){throw "Missing production fixture boundary: $a"}
    $s.Substring($start,$end-$start)
}
$state=Slice 'private int displayedResearch;' 'public override string Texture'
$trade=Slice 'private sealed class ResearchTrade' 'public override void AddShops()'
$click=Slice 'public override void OnChatButtonClicked(' 'public override void ModifyActiveShop('
if ($click -match 'QuickSpawnItem|NewItem\('){throw 'Research reward must be inventory-only'}
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace ExplorerFixture {
 public class Item {
  public int type,stack,identity,prefix,modMetadata;
  public bool favorited;
  public bool IsAir=>type<=0||stack<=0;
  public static bool InvalidOutput;
  public Item() {}
  public Item(int t) {type=InvalidOutput?0:t;stack=1;}
  public Item Clone()=>(Item)MemberwiseClone();
 }
 public class Player {
  public bool active=true,dead;
  public Item[] inventory=Enumerable.Range(0,59).Select(_=>new Item()).ToArray();
 }
 public static class Main {public static int netMode;public static Player LocalPlayer;}
 public static class NetmodeID {public const int SinglePlayer=0;}
 public static class ItemID {
  public const int Terrarian=1,RodofDiscord=2,YoyoBag=3,RainbowRod=4,LastPrism=5,AngelWings=6,ButterflyDust=7,
   ChargedBlasterCannon=8,HeatRay=9,SniperScope=10,SkeletronTrophy=11,PiranhaGun=12,MoonStone=13,DeathSickle=14,
   CelestialStone=15,PortalGun=16,MoonlordTurretStaff=17,REK=18,CompanionCube=19,DD2FlameburstTowerT3Popper=20;
 }
 namespace Items {
  namespace Materials {public class AlchemicalBundle{}public class HateVial{}}
  public class RainbowFlask{}
  namespace Summoning {public class CaughtUnicorn{}}
  namespace Notes {public class ResearchNote1{}public class ResearchNote2{}public class ResearchNote3{}public class ResearchNote4{}public class ResearchNote5{}public class ResearchNote6{}public class ResearchNote7{}public class ResearchNote8{}}
  namespace Weapons {public class Sasscade{}public class MagicWand{}public class QuantumDestabilizer{}public class EyeOfJudgement{}public class PandoraPF422{}public class Akumu{}public class PortalGun{}public class TurretStaff{}}
 }
 public static class ModContent {
  static readonly Dictionary<string,int> ids=new Dictionary<string,int>{
   {"AlchemicalBundle",101},{"HateVial",102},{"RainbowFlask",103},{"CaughtUnicorn",104},
   {"ResearchNote1",111},{"ResearchNote2",112},{"ResearchNote3",113},{"ResearchNote4",114},{"ResearchNote5",115},{"ResearchNote6",116},{"ResearchNote7",117},{"ResearchNote8",118},
   {"Sasscade",201},{"MagicWand",202},{"QuantumDestabilizer",203},{"EyeOfJudgement",204},{"PandoraPF422",205},{"Akumu",206},{"PortalGun",207},{"TurretStaff",208}};
  public static int ItemType<T>()=>ids[typeof(T).Name];
 }
 public static class ItemLoader {
  public static Func<Item,Player,bool> Hook=(i,p)=>true;
  public static bool ConsumeItem(Item i,Player p)=>Hook(i,p);
 }
 public class Mod { public string GetLocalizationKey(string k)=>k; }
 public static class Language {public static string GetTextValue(string k)=>k;}
 public class ModNPC {protected Mod Mod=new Mod();public virtual void SetChatButtons(ref string b,ref string b2){}public virtual void OnChatButtonClicked(bool first,ref string shop){}}
 public class Actual : ModNPC {
  $state
  $trade
  $click
  public static bool Invalid(int output,int[] inputs,Player p)=>ExchangeResearch(p,new ResearchTrade(1,output,inputs));
 }
 public static class Tests {
  // Independent snapshot of the pre-fix eight consumption blocks and reward identifiers.
  static readonly int[][] Inputs={
   new[]{1,101,2,3,111},new[]{4,5,6,7,104,112},new[]{8,9,101,10,113},new[]{101,11,102,103,114},
   new[]{12,101,103,13,115},new[]{14,102,101,15,116},new[]{16,101,17,18,117},new[]{16,19,20,118}};
  static int checks;
  static void Check(bool success,string label){if(!success)throw new Exception(label);checks++;}
  static Player Setup(IEnumerable<int> req,int stack=1,int offset=0){
   var p=new Player();int k=offset;foreach(int t in req){p.inventory[k]=new Item(t){stack=stack,identity=k+1};k++;}
   Main.LocalPlayer=p;Main.netMode=0;ItemLoader.Hook=(i,q)=>true;Item.InvalidOutput=false;return p;
  }
  static string Show(Actual a){string b="",b2="stale";a.SetChatButtons(ref b,ref b2);Check(b=="LegacyInterface.28","shop label unchanged");return b2;}
  static void Click(Actual a,bool first=false){string shop="";a.OnChatButtonClicked(first,ref shop);if(first)Check(shop=="Shop","first button shop unchanged");}
  static int Count(Player p,int type)=>p.inventory.Where(x=>x!=null&&!x.IsAir&&x.type==type).Sum(x=>x.stack);
  static int Rewards(Player p)=>Enumerable.Range(201,8).Sum(t=>Count(p,t));
  static string Snapshot(Player p)=>string.Join("|",p.inventory.Select(x=>x==null?"null":x.type+":"+x.stack+":"+x.identity+":"+x.prefix+":"+x.favorited+":"+x.modMetadata));
  static void NoChange(Actual a,Player p,string label){string before=Snapshot(p);Click(a);Check(Snapshot(p)==before,label);}
  public static int Run(){
   for(int recipe=0;recipe<8;recipe++){
    var req=Inputs[recipe];int reward=201+recipe;
    foreach(int qty in new[]{1,3}){
     var a=new Actual();var p=Setup(req,qty);
     Check(Show(a)=="NPC.Explorer.Create"+(recipe+1),"exact fresh label #"+(recipe+1));
     Click(a);Check(Rewards(p)==1&&Count(p,reward)==1,"one exact reward");
     foreach(int t in req)Check(Count(p,t)==qty-1,"one exact ingredient consumed");
     NoChange(a,p,"double click without redisplay");
    }
    foreach(int missing in req){
     var a=new Actual();var p=Setup(req);Check(Show(a)!="","recipe first displayed");var slot=Array.FindIndex(p.inventory,x=>x.type==missing);
     p.inventory[slot]=new Item();NoChange(a,p,"stale missing ingredient");Check(Show(a)=="","missing recipe hidden");
     p.inventory[slot]=new Item(missing){stack=0};Check(Show(a)=="","zero stack excluded");
    }
    {
     var a=new Actual();var p=Setup(req,1,1);
     p.inventory[20]=new Item(req[0]){stack=2};
     Check(Show(a)!="","split stack eligible");Click(a);Check(Count(p,req[0])==2&&Rewards(p)==1,"split stack consumes one");
    }
   }
   {
    var a=new Actual();var p=Setup(Inputs[0].Concat(Inputs[2]).Distinct());
    Check(Show(a)=="NPC.Explorer.Create3","overlap highest button");
    Click(a);Check(Count(p,203)==1&&Count(p,201)==0&&Count(p,101)==0,"overlap one reward/shared consumed once");
    foreach(int t in Inputs[0].Where(t=>t!=101))Check(Count(p,t)==1,"other recipe untouched");
    Check(Show(a)=="","no second recipe after shared input consumed");
   }
   {
    var a=new Actual();var p=Setup(Inputs[6].Concat(Inputs[7]).Distinct());
    Check(Show(a)=="NPC.Explorer.Create8","portal overlap highest");
    Click(a);Check(Count(p,208)==1&&Count(p,207)==0&&Count(p,16)==0,"one portal trade");
   }
   {
    var a=new Actual();var p=Setup(Inputs[0].Concat(Inputs[2]).Distinct());Check(Show(a).EndsWith("3"),"highest display");
    p.inventory[Array.FindIndex(p.inventory,x=>x.type==113)]=new Item();NoChange(a,p,"stale highest must not fall back");
    Check(Show(a).EndsWith("1"),"next fresh display lower");
   }
   {
    var a=new Actual();var p=Setup(Inputs[2]);Check(Show(a)!="","display active");
    Main.LocalPlayer=new Player();NoChange(a,p,"different player");
    var next=Main.LocalPlayer;Check(Rewards(next)==0,"different player cannot claim");
    Main.LocalPlayer=p;Check(Show(a)!="","redisplay");p.dead=true;NoChange(a,p,"dead");
    p.dead=false;Check(Show(a)!="","redisplay");p.active=false;NoChange(a,p,"inactive");Check(Show(a)=="","inactive hides");
    p.active=true;Check(Show(a)!="","redisplay");Main.netMode=1;NoChange(a,p,"client disabled");Check(Show(a)=="","client hides");Click(a,true);
    Main.netMode=2;Check(Show(a)=="","server hides");Click(a,true);
   }
   {
    var a=new Actual();var p=Setup(Inputs[2],2);
    for(int i=Inputs[2].Length;i<50;i++)p.inventory[i]=new Item(999){stack=1};
    Check(Show(a)=="","full without consumable destination");NoChange(a,p,"full no reward");
    p.inventory[0].stack=1;Check(Show(a).EndsWith("3"),"full but input frees destination");
    Click(a);Check(Count(p,203)==1&&p.inventory[0].type==203&&Count(p,Inputs[2][0])==0,"reserved consumed slot result");
   }
   {
    var a=new Actual();var p=Setup(Inputs[0]);
    Check(Show(a)!="","display before output invalid");Item.InvalidOutput=true;NoChange(a,p,"invalid output leaves inventory");
    Item.InvalidOutput=false;
    Check(Show(a)!="","display before consume denied");ItemLoader.Hook=(i,q)=>i.type!=111;NoChange(a,p,"last consume hook denies no partial writes");
    Check(Show(a)!="","display before consume throw");ItemLoader.Hook=(i,q)=>{if(i.type==111)throw new Exception("fixture hook");return true;};NoChange(a,p,"consume exception no partial writes");
    Check(Show(a)!="","display before external mutation");ItemLoader.Hook=(i,q)=>{if(i.type==111)q.inventory[0].stack=5;return true;};
    Click(a);Check(Rewards(p)==0&&p.inventory[0].stack==5&&Count(p,101)==1&&Count(p,111)==1,"external mutation preserved, no own writes");
   }
   {
    var a=new Actual();var p=Setup(Inputs[2]);
    Check(Show(a)!="","display before destination changed");
    int dest=Inputs[2].Length;ItemLoader.Hook=(i,q)=>{if(i.type==113)q.inventory[dest]=new Item(999);return true;};
    Click(a);Check(Rewards(p)==0&&Count(p,999)==1&&Inputs[2].All(t=>Count(p,t)==1),"external destination change preserved, no own writes");
    Check(Show(a)!="","display before inventory replaced");
    ItemLoader.Hook=(i,q)=>{if(i.type==113)q.inventory=(Item[])q.inventory.Clone();return true;};
    Click(a);Check(Rewards(p)==0&&Inputs[2].All(t=>Count(p,t)==1),"inventory reference changed, no own writes");
   }
   {
    var a=new Actual();var p=Setup(Inputs[2],3);
    Item retained=p.inventory[0];retained.prefix=4;retained.favorited=true;retained.modMetadata=11;
    Check(Show(a)!="","display before metadata mutation");
    ItemLoader.Hook=(i,q)=>{if(i.type==113){retained.prefix=7;retained.favorited=false;retained.modMetadata=42;}return true;};
    Click(a);Check(ReferenceEquals(p.inventory[0],retained)&&retained.stack==2&&retained.prefix==7&&!retained.favorited&&retained.modMetadata==42&&Rewards(p)==1,"partial identity and hook metadata retained");
    foreach(int t in Inputs[2])Check(Count(p,t)==2,"metadata path consumes exactly one");
   }
   {
    var a=new Actual();var p=Setup(Inputs[2]);
    Check(Show(a)!="","display before type mutation");
    ItemLoader.Hook=(i,q)=>{if(i.type==113)q.inventory[0].type=999;return true;};
    Click(a);Check(Rewards(p)==0&&Count(p,999)==1&&Inputs[2].Skip(1).All(t=>Count(p,t)==1),"external type mutation preserved");
    p=Setup(Inputs[2]);
    Check(Show(a)!="","display before input reference mutation");
    Item replacement=new Item(8){identity=777};
    ItemLoader.Hook=(i,q)=>{if(i.type==113)q.inventory[0]=replacement;return true;};
    Click(a);Check(Rewards(p)==0&&ReferenceEquals(p.inventory[0],replacement)&&Inputs[2].All(t=>Count(p,t)==1),"external input reference preserved");
   }
   {
    var a=new Actual();var p=Setup(Inputs[2]);
    Check(Show(a)!="","display before opening shop");
    Click(a,true);NoChange(a,p,"shop click invalidates stale research selection");
    Check(Show(a)!="","fresh redisplay after shop");Click(a);Check(Rewards(p)==1,"fresh research works");
   }
   {
    var p=Setup(Inputs[2]);string before=Snapshot(p);
    Check(!Actual.Invalid(203,new[]{101,101},p)&&Snapshot(p)==before,"duplicate invalid recipe");
    Check(!Actual.Invalid(0,new[]{101},p)&&Snapshot(p)==before,"invalid output id");
    Check(!Actual.Invalid(203,new int[]{},p)&&Snapshot(p)==before,"empty recipe");
    Check(!Actual.Invalid(203,new[]{203},p)&&Snapshot(p)==before,"output cannot be input");
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[ExplorerFixture.Tests]::Run()
Write-Output "EXPLORER_TRADE_PASS checks=$n recipes=8 (all production-extracted chat methods + transaction; synthetic only)"
