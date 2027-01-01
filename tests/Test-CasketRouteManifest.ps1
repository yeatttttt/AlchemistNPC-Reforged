# Production route resolver with mocked tML types; no UI, game, saves or network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'Interface/CasketRouteManifest.cs')
$legacy=Get-Content -Raw -LiteralPath (Join-Path $root 'Interface/DimensionalCasketUI.cs')
$table=@'
1|1|ArmsDealer|Shop|2|ExistingNpc|None|false
2|2|Merchant|Shop|1|ExistingNpc|None|false
3|3|Demolitionist|Shop|4|ExistingNpc|None|false
4|4|Dryad|Shop|3|ExistingNpc|None|false
5|5|Painter|Shop|15|ExistingNpc|None|false
6|6|DyeTrader|Shop|12|ExistingNpc|None|false
7|7|GoblinTinkerer|Shop|6|ExistingNpc|None|false
7R|7R|GoblinTinkerer|Reforge|-|ExistingNpc|NativeActionUnverified|false
8|8|Mechanic|Shop|8|ExistingNpc|None|false
9|9|Steampunker|Shop|11|ExistingNpc|None|false
10|10|Wizard|Shop|7|ExistingNpc|None|false
11|11|WitchDoctor|Shop|16|ExistingNpc|None|false
12|12|Cyborg|Shop|14|ExistingNpc|None|false
13|13|Pirate|Shop|17|ExistingNpc|None|false
14|14|Clothier|Shop|5|ExistingNpc|None|false
15|15|Truffle|Shop|10|ExistingNpc|None|false
16|16|Stylist|Shop|18|ExistingNpc|None|false
16R|16R|Stylist|Hair|-|ExistingNpc|NativeActionUnverified|false
17|17|PartyGirl|Shop|13|ExistingNpc|None|false
18|18|Alchemist|BaseShop|-|ExistingNpc|None|false
191|191|Brewer|VanillaPotions|-|ExistingNpc|None|false
192|192|Brewer|Mod/Calamity|-|ExistingNpc|None|false
1921|1921|Brewer|Thorium/RG/Redemption|-|ExistingNpc|None|false
193|193|Brewer|MorePotions/Atheria|-|ExistingNpc|EmptyLegacyShop|false
194|194|Brewer|UnuBattleRods/Tacklebox/Tremor|-|ExistingNpc|EmptyLegacyShop|false
195|195|Brewer|Wildlife/Sacred/Spirit/Cristilium/ExpSentr|-|ExistingNpc|MissingLegacyShop|false
201|201|Architect|Filler|-|ExistingNpc|None|false
202|202|Architect|Building|-|ExistingNpc|None|false
203|203|Architect|BasicFurn|-|ExistingNpc|None|false
204|204|Architect|AdvFurn|-|ExistingNpc|None|false
205|205|Architect|Torch|-|ExistingNpc|None|false
206|206|Architect|Candle|-|ExistingNpc|None|false
207|207|Architect|Lamp|-|ExistingNpc|None|false
208|208|Architect|Lantern|-|ExistingNpc|None|false
209|209|Architect|Chandelier|-|ExistingNpc|None|false
210|210|Architect|Candelabra|-|ExistingNpc|None|false
211|211|Operator|Materials|-|ExistingNpc|None|false
216|212|Operator|ModMaterials|-|ExistingNpc|None|false
212|213|Operator|EGOEquipment|-|ExistingNpc|MissingLegacyShop|false
213|214|Operator|VanillaBags|-|VanillaBags|None|false
214|215|Operator|ModBags1|-|ModBags|None|false
215|216|Operator|ModBags2|-|ExistingNpc|EmptyLegacyShop|false
221|221|Jeweler|Other|-|ExistingNpc|None|false
222|222|Jeweler|Arena|-|ExistingNpc|None|false
231|231|YoungBrewer|Combinations|-|ExistingNpc|None|false
232|232|YoungBrewer|Flasks|-|ExistingNpc|None|false
241|241|Musician|VanillaMusicBoxes|-|ExistingNpc|SplitLegacyCategory|false
242|242|Musician|CalamityMusicBoxes|-|ExistingNpc|SplitLegacyCategory|false
243|243|Musician|OwnAndThoriumMusicBoxes|-|ExistingNpc|SplitLegacyCategory|false
25|25|Explorer|Shop|-|ExistingNpc|None|true
'@
$rows=@($table -split '\r?\n' | Where-Object {$_})
$wires=@{}
foreach($m in [regex]::Matches($legacy,'playButton([0-9R]*)\.OnClick\s*\+=\s*new MouseEvent\(PlayButtonClicked([0-9R]+)\)')){
    $button=$m.Groups[1].Value
    if($button -eq ''){$button='1'}
    if($wires.ContainsKey($button)){throw "Duplicate original UI wire $button"}
    $wires[$button]=$m.Groups[2].Value
}
$callbacks=@([regex]::Matches($legacy,'private void PlayButtonClicked([0-9R]+)\(')|ForEach-Object {$_.Groups[1].Value})
if($wires.Count -ne 50 -or $callbacks.Count -ne 50 -or ($callbacks|Sort-Object -Unique).Count -ne 50){throw 'Expected all 50 legacy identities'}
foreach($row in $rows){
    $p=$row.Split('|')
    if($wires[$p[1]] -cne $p[0] -or $callbacks -cnotcontains $p[0]){throw "Incorrect original wire $row"}
}
$fixture=@"
$source
namespace Terraria.ID {
 public static class NPCID {
  public const int Merchant=1,ArmsDealer=2,Dryad=3,Demolitionist=4,Clothier=5,GoblinTinkerer=6,Wizard=7,Mechanic=8,SantaClaus=9,Truffle=10,Steampunker=11,DyeTrader=12,PartyGirl=13,Cyborg=14,Painter=15,WitchDoctor=16,Pirate=17,Stylist=18;
 }
 public static class NetmodeID { public const int SinglePlayer=0,MultiplayerClient=1,Server=2; }
}
namespace Terraria {
 public class NPC { public int type,whoAmI; public bool active,townNPC,friendly; public static bool downedBoss3; }
 public class Player { public bool active,dead; }
 public static class Main {
  public const int maxNPCs=200,maxPlayers=255;
  public static int netMode,myPlayer; public static bool gameMenu,expertMode,dedServ;
  public static Player[] player=new Player[maxPlayers];
  public static NPC[] npc=new NPC[maxNPCs];
 }
}
namespace AlchemistNPCRebornAgain {
 public class ModConfiguration { public bool CoinsDrop; }
 public class AlchemistNPCRebornAgain { public static ModConfiguration modConfiguration; }
}
namespace AlchemistNPCRebornAgain.NPCs {
 public class Alchemist:Terraria.ModLoader.ModNPC{}
 public class Brewer:Terraria.ModLoader.ModNPC{}
 public class Architect:Terraria.ModLoader.ModNPC{}
 public class Operator:Terraria.ModLoader.ModNPC{}
 public class Jeweler:Terraria.ModLoader.ModNPC{}
 public class YoungBrewer:Terraria.ModLoader.ModNPC{}
 public class Musician:Terraria.ModLoader.ModNPC{}
 public class Explorer:Terraria.ModLoader.ModNPC{}
}
namespace Terraria.ModLoader {
 public class ModNPC {}
 public static class ModContent {
  public static bool ThrowType, InvalidType;
  public static int NPCType<T>() where T:ModNPC {if(ThrowType)throw new InvalidOperationException("type lookup");if(InvalidType)return 0;return 100+Array.IndexOf(new[]{"Alchemist","Brewer","Architect","Operator","Jeweler","YoungBrewer","Musician","Explorer"},typeof(T).Name);}
 }
 public class AbstractNPCShop {
  public int NpcType; public string Name;
  public string FullName=>NPCShopDatabase.GetShopName(NpcType,Name);
  public IEnumerable<int> ActiveEntries;
 }
 public static class NPCShopDatabase {
  public static string[] Names={"","Merchant","ArmsDealer","Dryad","Demolitionist","Clothier","GoblinTinkerer","Wizard","Mechanic","SantaClaus","Truffle","Steampunker","DyeTrader","PartyGirl","Cyborg","Painter","WitchDoctor","Pirate","Stylist"};
  public static string[] Mods={"Alchemist","Brewer","Architect","Operator","Jeweler","YoungBrewer","Musician","Explorer"};
  public static Dictionary<string,AbstractNPCShop> Shops=new Dictionary<string,AbstractNPCShop>();
  public static bool WrongIndex, ThrowName, ThrowRegistry, EmptyName;
  public static string NpcName(int n)=>n>=100?Mods[n-100]:Names[n];
  public static string GetShopName(int npcType,string name="Shop"){if(ThrowName)throw new InvalidOperationException("name lookup");if(EmptyName)return null;return (npcType>=100?"AlchemistNPCRebornAgain/":"Terraria/")+NpcName(npcType)+"/"+name;}
  public static string GetShopNameFromVanillaIndex(int index)=>GetShopName(WrongIndex?1:index);
  public static bool TryGetNPCShop(string name,out AbstractNPCShop shop){if(ThrowRegistry)throw new InvalidOperationException("registry lookup");return Shops.TryGetValue(name,out shop);}
 }
}
namespace AlchemistNPCRebornAgain.Interface {
 public static class RouteContract {
  static int checks;
  static void Check(bool ok,string label) { if(!ok)throw new Exception(label);checks++; }
  static CasketRouteManifest.Route Route(string id)=>CasketRouteManifest.FindByCallback(id);
  static void Live(CasketRouteManifest.Route r,int i=4) {
   Main.npc[i]=new NPC{type=r.NpcType(),whoAmI=i,active=true,townNPC=true,friendly=true};
  }
  static string Register(CasketRouteManifest.Route r,bool empty=false,int? wrongType=null) {
   string name=NPCShopDatabase.GetShopName(r.NpcType(),r.ShopName);
   NPCShopDatabase.Shops[name]=new AbstractNPCShop{NpcType=wrongType??r.NpcType(),Name=r.ShopName,ActiveEntries=empty?Array.Empty<int>():new[]{1}};
   return name;
  }
  static void Resolve(string id,int slot,CasketRouteManifest.Unavailable expected,string name=null) {
   bool ok=CasketRouteManifest.TryResolve(id,slot,out string actual,out CasketRouteManifest.Unavailable reason);
   Check(reason==expected && ok==(expected==CasketRouteManifest.Unavailable.None) && actual==name,"resolve "+id+" expected="+expected+" actual="+reason);
  }
  public static string Run(string expectedTable) {
   var rows=expectedTable.Split(new[]{'\r','\n'},StringSplitOptions.RemoveEmptyEntries);
   Main.player[0]=new Player{active=true};Main.myPlayer=0;Main.expertMode=true;NPC.downedBoss3=true;AlchemistNPCRebornAgain.modConfiguration=new ModConfiguration{CoinsDrop=true};
   Check(CasketRouteManifest.Routes.Count==50 && rows.Length==50,"all routes");
   Check(CasketRouteManifest.Routes.Select(x=>x.CallbackId).Distinct().Count()==50,"unique callbacks");
   Check(CasketRouteManifest.Routes.Select(x=>x.ButtonId).Distinct().Count()==50,"unique buttons");
   int available=0, blocked=0;
   foreach(string row in rows) {
    string[] p=row.Split('|');var r=Route(p[0]);var expected=(CasketRouteManifest.Unavailable)Enum.Parse(typeof(CasketRouteManifest.Unavailable),p[6]);
    Check(r!=null && r.ButtonId==p[1] && CasketRouteManifest.FindByButton(p[1])==r,"original wire "+p[0]);
    Check(NPCShopDatabase.NpcName(r.NpcType())==p[2] && r.Category==p[3] && (r.VanillaIndex?.ToString()??"-")==p[4],"identity/shop "+p[0]);
    Check(r.Gate.ToString()==p[5] && r.Block==expected && r.DynamicShop==bool.Parse(p[7]),"eligibility "+p[0]);
    Live(r);
    if(expected==CasketRouteManifest.Unavailable.None){Check(r.ShopName==p[3],"native name");Resolve(p[0],4,expected,Register(r,r.DynamicShop));available++;}
    else{Check(r.ShopName==null,"no fake target");Resolve(p[0],4,expected);blocked++;}
   }
   Check(available==40 && blocked==10,"route status totals");
   Resolve("missing",4,CasketRouteManifest.Unavailable.UnknownCallback);
   var m=Route("2"); Live(m); string merchant=Register(m);
   Resolve("2",-1,CasketRouteManifest.Unavailable.InvalidNpc);
   Resolve("2",200,CasketRouteManifest.Unavailable.InvalidNpc);
   Main.npc[4].active=false;Resolve("2",4,CasketRouteManifest.Unavailable.InvalidNpc);
   Live(m);Main.npc[4].type=NPCID.ArmsDealer;Resolve("2",4,CasketRouteManifest.Unavailable.InvalidNpc);
   Live(m);Main.npc[4].whoAmI=5;Resolve("2",4,CasketRouteManifest.Unavailable.InvalidNpc);
   Live(m);Main.npc[4].townNPC=false;Resolve("2",4,CasketRouteManifest.Unavailable.InvalidNpc);
   Live(m);Main.npc[4].friendly=false;Resolve("2",4,CasketRouteManifest.Unavailable.InvalidNpc);
   Live(m);Main.npc[4]=null;Resolve("2",4,CasketRouteManifest.Unavailable.InvalidNpc);
   var npcArray=Main.npc;Main.npc=null;Resolve("2",4,CasketRouteManifest.Unavailable.InvalidNpc);Main.npc=new NPC[1];Resolve("2",4,CasketRouteManifest.Unavailable.InvalidNpc);Main.npc=npcArray;Live(m);
   Live(m);Main.netMode=NetmodeID.MultiplayerClient;Resolve("2",4,CasketRouteManifest.Unavailable.UnsupportedSession);
   Main.netMode=NetmodeID.Server;Resolve("2",4,CasketRouteManifest.Unavailable.UnsupportedSession);
   Main.netMode=NetmodeID.SinglePlayer;Main.gameMenu=true;Resolve("2",4,CasketRouteManifest.Unavailable.UnsupportedSession);
   Main.gameMenu=false;Main.player[0].dead=true;Resolve("2",4,CasketRouteManifest.Unavailable.UnsupportedSession);
   Main.player[0].dead=false;Main.player[0].active=false;Resolve("2",4,CasketRouteManifest.Unavailable.UnsupportedSession);
   Main.player[0].active=true;
   Main.dedServ=true;Resolve("2",4,CasketRouteManifest.Unavailable.UnsupportedSession);Main.dedServ=false;
   var players=Main.player;Main.player=null;Resolve("2",4,CasketRouteManifest.Unavailable.UnsupportedSession);Main.player=new Player[0];Resolve("2",4,CasketRouteManifest.Unavailable.UnsupportedSession);Main.player=players;
   var local=Main.player[0];Main.player[0]=null;Resolve("2",4,CasketRouteManifest.Unavailable.UnsupportedSession);Main.player[0]=local;
   Main.myPlayer=-1;Resolve("2",4,CasketRouteManifest.Unavailable.UnsupportedSession);Main.myPlayer=Main.maxPlayers;Resolve("2",4,CasketRouteManifest.Unavailable.UnsupportedSession);Main.myPlayer=0;
   NPCShopDatabase.Shops.Remove(merchant);Resolve("2",4,CasketRouteManifest.Unavailable.UnregisteredShop);
   Register(m,wrongType:NPCID.ArmsDealer);Resolve("2",4,CasketRouteManifest.Unavailable.ShopIdentityMismatch);
   Register(m,true);Resolve("2",4,CasketRouteManifest.Unavailable.NoRegisteredEntries);
   Register(m);Resolve("2",4,CasketRouteManifest.Unavailable.None,merchant);
   NPCShopDatabase.Shops[merchant]=null;Resolve("2",4,CasketRouteManifest.Unavailable.UnregisteredShop);Register(m);
   NPCShopDatabase.Shops[merchant].ActiveEntries=null;Resolve("2",4,CasketRouteManifest.Unavailable.NoRegisteredEntries);Register(m);
   NPCShopDatabase.ThrowName=true;Resolve("2",4,CasketRouteManifest.Unavailable.NativeLookupFailed);NPCShopDatabase.ThrowName=false;
   NPCShopDatabase.ThrowRegistry=true;Resolve("2",4,CasketRouteManifest.Unavailable.NativeLookupFailed);NPCShopDatabase.ThrowRegistry=false;
   NPCShopDatabase.EmptyName=true;Resolve("2",4,CasketRouteManifest.Unavailable.ShopIdentityMismatch);NPCShopDatabase.EmptyName=false;
   var alchemist=Route("18");Live(alchemist);Register(alchemist);ModContent.ThrowType=true;Resolve("18",4,CasketRouteManifest.Unavailable.NativeLookupFailed);ModContent.ThrowType=false;ModContent.InvalidType=true;Resolve("18",4,CasketRouteManifest.Unavailable.NativeLookupFailed);ModContent.InvalidType=false;
   var arms=Route("1");Live(arms);Register(arms);NPCShopDatabase.WrongIndex=true;Resolve("1",4,CasketRouteManifest.Unavailable.ShopIdentityMismatch);NPCShopDatabase.WrongIndex=false;
   var vanilla=Route("213");Live(vanilla);string vb=Register(vanilla);
   var mod=Route("214");string mb=Register(mod);
   foreach(bool? config in new bool?[]{null,false,true})foreach(bool expert in new[]{false,true})foreach(bool skeletron in new[]{false,true}) {
    AlchemistNPCRebornAgain.modConfiguration=config.HasValue?new ModConfiguration{CoinsDrop=config.Value}:null;
    Main.expertMode=expert;NPC.downedBoss3=skeletron;
    bool paid=skeletron&&expert&&config==true;
    Live(vanilla);bool noteOrPaid=!skeletron||paid;
    Resolve("213",4,noteOrPaid?CasketRouteManifest.Unavailable.None:CasketRouteManifest.Unavailable.LegacyBagEligibility,noteOrPaid?vb:null);
    Live(mod);Resolve("214",4,paid?CasketRouteManifest.Unavailable.None:CasketRouteManifest.Unavailable.LegacyBagEligibility,paid?mb:null);
   }
   var explorer=Route("25");Live(explorer);string ex=Register(explorer,true);Resolve("25",4,CasketRouteManifest.Unavailable.None,ex);
   return "CASKET_ROUTE_MANIFEST_PASS exact_legacy_routes=50 eligible_candidates="+available+" explicitly_blocked="+blocked+" checks="+checks+" mocked native database only";
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
[AlchemistNPCRebornAgain.Interface.RouteContract]::Run($table)
