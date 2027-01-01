# Production-extracted inactive Casket session prototype; no game, saves, network or installation.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$ui=Get-Content -Raw -LiteralPath (Join-Path $root 'Interface/DimensionalCasketShopSession.cs')
$a=$ui.IndexOf('internal sealed class DimensionalCasketShopSession')
if($a -lt 0){throw 'Missing dormant Casket session'}
$source=$ui.Substring($a)
$source=$source.Substring(0,$source.LastIndexOf('}'))
# Intentionally prove no item/UI activation point is wired in this narrow prototype.
foreach($path in @('Items/Misc/DimensionalCasket.cs','AlchemistNPCRebornWorld.cs','Items/AlchemistGlobalItem.cs')){
 if((Get-Content -Raw -LiteralPath (Join-Path $root $path)) -match 'DimensionalCasketShopSession'){throw 'Dormant prototype must not be activated'}
}
$fixture=@"
using System;
using System.Linq;
using System.Collections.Generic;
namespace Terraria {public static class Program {public static int MainThread=System.Threading.Thread.CurrentThread.ManagedThreadId;public static bool IsMainThread=>System.Threading.Thread.CurrentThread.ManagedThreadId==MainThread;}}
namespace CasketSessionFixture {
 public class Item {public int type,stack;public bool IsAir=>type<=0||stack<=0;}
 public class DimensionalCasket{}
 public static class ModContent {public static int ItemType<T>()=>101;}
 public class Player {
   public bool active=true,dead;
   public int talkNPC=-1,sign=-1,chest=-1,talkCalls;
   public Item[] inventory=Enumerable.Range(0,59).Select(_=>new Item()).ToArray();
   public void SetTalkNPC(int index,bool fromNet){if(fromNet)throw new Exception("network route");talkNPC=index;talkCalls++;}
 }
 public class NPC {public bool active=true,friendly=true,townNPC=true;public int whoAmI,type;}
 public class Chest {
  public string LastShop;public NPC LastNpc;public int SetupCalls;
  public Action Hook;
  public void SetupShop(string name,NPC npc){SetupCalls++;LastShop=name;LastNpc=npc;Hook?.Invoke();}
 }
 public class Main {
  public static bool dedServ,gameMenu,InReforgeMenu,hairWindow,playerInventory;
  public static int netMode,npcShop,stackSplit,shopWrites;
  public static string npcChatText;
  public static Main instance;
  public static object ActiveWorldFileData,ActivePlayerFileData;
  public static NPC[] npc;
  public static Player LocalPlayer;
  public Chest[] shop=new[]{new Chest(),new Chest()};
  public static void SetNPCShopIndex(int index){npcShop=index;shopWrites++;}
 }
 public static class NetmodeID {public const int SinglePlayer=0;}
 public class AbstractNPCShop {public int NpcType;public string FullName;}
 public static class NPCShopDatabase {
   public static Dictionary<string,AbstractNPCShop> Rows=new Dictionary<string,AbstractNPCShop>();
   public static string GetShopName(int type,string name)=>type+"/"+name;
   public static string GetShopNameFromVanillaIndex(int index)=>index==2?"7/Vanilla":throw new ArgumentOutOfRangeException();
   public static bool TryGetNPCShop(string name,out AbstractNPCShop shop)=>Rows.TryGetValue(name,out shop);
 }
 $source
 public static class Tests {
  static int checks;
  static void Check(bool success,string message){if(!success)throw new Exception(message);checks++;}
  static NPC N(int index,int type,bool active=true)=>new NPC{whoAmI=index,type=type,active=active};
  static Player Setup(){
   Main.dedServ=Main.gameMenu=Main.InReforgeMenu=Main.hairWindow=Main.playerInventory=false;Main.netMode=Main.npcShop=Main.stackSplit=Main.shopWrites=0;Main.npcChatText="";
   Main.ActiveWorldFileData=new object();Main.ActivePlayerFileData=new object();Main.instance=new Main();Main.npc=new[]{N(0,7,false),N(1,8),N(2,7),N(3,7)};
   NPCShopDatabase.Rows.Clear();foreach(string name in new[]{"7/Shop","7/Vanilla","8/Shop"}){int type=int.Parse(name.Substring(0,1));NPCShopDatabase.Rows[name]=new AbstractNPCShop{NpcType=type,FullName=name};}
   Main.LocalPlayer=new Player();Main.LocalPlayer.inventory[0]=new Item{type=101,stack=1};return Main.LocalPlayer;
  }
  static bool Open(DimensionalCasketShopSession session,Player p)=>session.TryOpenNamed(p,7,"Shop");
  static void NoMutation(Player p,string label){Check(p.talkCalls==0&&Main.shopWrites==0&&Main.instance.shop[1].SetupCalls==0,label);}
  public static int Run(){
   {
    var p=Setup();var s=new DimensionalCasketShopSession();bool targetValid=true;
    Check(s.BindForOpening(p,p.inventory[0],0,2,Main.npc[2],7,"7/Shop",()=>targetValid),"bind exact additional identity");
    p.SetTalkNPC(2,false);Main.SetNPCShopIndex(1);
    Check(s.IsValid()&&s.BoundIdentity&&s.OpeningContext(true,true),"bound target predicate valid");
    targetValid=false;Check(!s.IsValid()&&!s.BoundIdentity&&!s.OpeningContext(true,true),"lost additional native target invalidates owned and close contexts");
    s.Abandon();
   }
   {
    var p=Setup();var session=new DimensionalCasketShopSession();
    Check(Open(session,p),"open named");
    int beforeTalk=p.talkCalls,beforeShop=Main.shopWrites;bool workerValid=true,workerOpen=true;
    var worker=new System.Threading.Thread(()=>{workerValid=session.IsValid();session.Abandon();session.Cancel();workerOpen=session.TryOpenNamed(p,7,"Shop");});
    worker.Start();worker.Join();
    Check(!workerValid&&!workerOpen&&session.IsValid()&&p.talkCalls==beforeTalk&&Main.shopWrites==beforeShop,"background session calls cannot inspect or mutate UI/ownership");
    Check(p.talkNPC==2&&Main.npcShop==1&&Main.instance.shop[1].SetupCalls==1,"native context selected");
    Check(ReferenceEquals(Main.instance.shop[1].LastNpc,Main.npc[2])&&Main.instance.shop[1].LastShop=="7/Shop","exact active target and full shop name");
    Check(Main.playerInventory&&p.inventory[0].stack==1&&session.IsValid(),"inventory shown, casket not spent");
    Check(!Open(session,p)&&Main.instance.shop[1].SetupCalls==1,"no overlapping session");
    session.Cancel();Check(p.talkNPC==-1&&Main.npcShop==0&&!session.IsValid(),"cancel owned native context");
    int calls=p.talkCalls;session.Cancel();Check(p.talkCalls==calls,"cancel idempotent");
   }
   {
    var p=Setup();var session=new DimensionalCasketShopSession();
    Check(session.TryOpenVanilla(p,7,2),"legacy index maps named native shop");
    Check(Main.instance.shop[1].LastShop=="7/Vanilla","legacy name not raw numeric setup");session.Cancel();
   }
   {
    var p=Setup();var s=new DimensionalCasketShopSession();Check(!s.TryOpenVanilla(p,8,2),"wrong shop owner");NoMutation(p,"wrong owner no mutation");
    Check(!s.TryOpenVanilla(p,7,999),"invalid legacy index");NoMutation(p,"invalid index no mutation");
    Check(!s.TryOpenNamed(p,7,"Missing"),"unknown shop");NoMutation(p,"unknown shop no mutation");
   }
   {
    var p=Setup();var s=new DimensionalCasketShopSession();
    Check(!s.TryOpenResolved(p,7,"7/Shop",-1),"invalid explicit slot denied");
    Check(!s.TryOpenResolved(p,7,"7/Shop",1),"wrong type explicit slot denied");
    Check(!s.TryOpenResolved(p,7,"7/Shop",99),"out-of-bounds explicit slot denied");NoMutation(p,"explicit invalid slot no mutation");
    Check(s.TryOpenResolved(p,7,"7/Shop",3)&&p.talkNPC==3&&ReferenceEquals(Main.instance.shop[1].LastNpc,Main.npc[3]),"selected exact slot, no first-NPC fallback");
    s.Cancel();
   }
   foreach(int gate in Enumerable.Range(0,12)){
    var p=Setup();var s=new DimensionalCasketShopSession();
    switch(gate){
      case 0:p.inventory[0].stack=0;break;case 1:p.active=false;break;case 2:p.dead=true;break;
      case 3:Main.netMode=1;break;case 4:Main.netMode=2;break;case 5:Main.dedServ=true;break;case 6:Main.gameMenu=true;break;
      case 7:p.talkNPC=1;break;case 8:Main.npcShop=2;break;case 9:Main.InReforgeMenu=true;break;case 10:Main.hairWindow=true;break;case 11:p.sign=3;break;
    }
    Check(!Open(s,p),"gate "+gate);NoMutation(p,"gate no writes "+gate);
   }
   {
    var p=Setup();var s=new DimensionalCasketShopSession();Check(!Open(s,new Player()),"nonlocal player");NoMutation(p,"nonlocal no writes");
    Main.npc[2].friendly=false;Main.npc[3].townNPC=false;Check(!Open(s,p),"no active friendly town npc");NoMutation(p,"missing eligible no writes");
    Main.npc[3].townNPC=true;Main.npc[3].whoAmI=9;Check(!Open(s,p),"invalid slot identity");NoMutation(p,"invalid slot no writes");
   }
   {
    var p=Setup();var s=new DimensionalCasketShopSession();Check(Open(s,p),"open before lost casket");p.inventory[0]=new Item();
    Check(!s.ValidateOrCancel()&&p.talkNPC==-1&&Main.npcShop==0,"lost casket closes exact owned context");
   }
   {
    var p=Setup();var s=new DimensionalCasketShopSession();Check(Open(s,p),"open before NPC death");Main.npc[2].active=false;
    Check(!s.ValidateOrCancel()&&p.talkNPC==-1&&Main.npcShop==0,"inactive NPC closed");
   }
   {
    var p=Setup();var s=new DimensionalCasketShopSession();Check(Open(s,p),"open before native close");p.talkNPC=-1;Main.npcShop=0;
    int calls=p.talkCalls,writes=Main.shopWrites;Check(!s.ValidateOrCancel(),"native closed");Check(p.talkCalls==calls&&Main.shopWrites==writes,"do not reassert");
   }
   {
    var p=Setup();var s=new DimensionalCasketShopSession();Check(Open(s,p),"open before unrelated dialogue");p.talkNPC=1;Main.npcShop=2;
    int calls=p.talkCalls,writes=Main.shopWrites;Check(!s.ValidateOrCancel(),"unrelated dialogue not owned");Check(p.talkNPC==1&&Main.npcShop==2&&p.talkCalls==calls&&Main.shopWrites==writes,"unrelated context preserved");
   }
   {
    var p=Setup();var s=new DimensionalCasketShopSession();Check(Open(s,p),"open before recycled slot");Main.npc[2]=N(2,7);
    int calls=p.talkCalls,writes=Main.shopWrites;Check(!s.ValidateOrCancel(),"slot identity changed");Check(p.talkCalls==calls&&Main.shopWrites==writes,"do not change recycled NPC context");
   }
   {
    var p=Setup();var s=new DimensionalCasketShopSession();Main.instance.shop[1].Hook=()=>throw new Exception("synthetic setup");
    Check(!Open(s,p)&&p.talkNPC==2&&Main.npcShop==1&&!Main.playerInventory,"failed setup abandons uncertain native context without closing");
    Check(p.inventory[0].stack==1,"failure no casket consumption");
   }
   {
    var p=Setup();var s=new DimensionalCasketShopSession();Main.instance.shop[1].Hook=()=>{p.talkNPC=1;Main.npcShop=2;};
    Check(!Open(s,p)&&p.talkNPC==1&&Main.npcShop==2&&!Main.playerInventory,"setup changed native context, preserve unrelated");
   }
   {
    var p=Setup();var s=new DimensionalCasketShopSession();var used=p.inventory[0];
    Check(s.BindForOpening(p,used,0,2,Main.npc[2],7,"7/Shop")&&s.OpeningContext(false,false),"bind only exact item/NPC without writes");NoMutation(p,"binding no native mutation");
    p.SetTalkNPC(2,false);Check(s.OpeningContext(true,false),"first expected context");
    Main.SetNPCShopIndex(1);Check(s.OpeningContext(true,true)&&s.IsValid(),"second expected context");
    p.inventory[1]=used;p.inventory[0]=new Item{type=101,stack=1};
    Check(!s.IsValid()&&!s.BoundIdentity,"moving exact item while another Casket remains revokes native ownership");
    s.Abandon();Check(p.talkNPC==2&&Main.npcShop==1,"abandon never closes context");
   }
   foreach(int changed in new[]{0,1,2}){
    var p=Setup();var s=new DimensionalCasketShopSession();Check(Open(s,p),"bound legacy diagnostic");
    if(changed==0)p.inventory[0]=new Item{type=101,stack=1};
    if(changed==1)Main.ActiveWorldFileData=new object();
    if(changed==2)Main.ActivePlayerFileData=new object();
    Check(!s.IsValid()&&!s.BoundIdentity,"exact native token changed "+changed);s.Abandon();
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[CasketSessionFixture.Tests]::Run()
Write-Output "CASKET_SESSION_PROTOTYPE_PASS checks=$n inactive; native API shape compile separate; no engine/game claim"
