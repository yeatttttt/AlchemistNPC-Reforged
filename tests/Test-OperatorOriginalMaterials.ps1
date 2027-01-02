# Actual Operator ModMaterialShop registration with synthetic live progression flags; no game.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'NPCs/Operator.cs')
$begin=$source.IndexOf('shop = new NPCShop(Type, ModMaterialShop)')
$end=$source.IndexOf('shop.Register();',$begin)
if($begin-lt 0-or$end-lt$begin){throw 'ModMaterialShop registration not found'}
$actual=$source.Substring($begin,$end-$begin+'shop.Register();'.Length)
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace ShopProof {
 namespace Items.Misc{public class GlobalTeleporter{}public class WorldControlUnit{}public class GlobalTeleporterUp{}}
 namespace Items.Materials{public class DivineLava{}public class CursedIce{}}
 public static class ModContent {public static int ItemType<T>(){var ids=new[]{typeof(Items.Misc.GlobalTeleporter),typeof(Items.Misc.WorldControlUnit),typeof(Items.Misc.GlobalTeleporterUp),typeof(Items.Materials.DivineLava),typeof(Items.Materials.CursedIce)};return Array.IndexOf(ids,typeof(T))+1;}}
 public static class NPC {public static bool downedMoonlord,downedGolemBoss,downedPlantBoss,downedMechBossAny;}
 public static class Main {public static bool hardMode;}
 public static class AlchemistNPCRebornWorld{public static bool downedDOGPumpking,downedDOGIceQueen;}
 public class Condition{
  public Func<bool> Predicate;public Condition(string label,Func<bool> pred){Predicate=pred;}
  public static Condition DownedMechBossAny=new Condition("",()=>NPC.downedMechBossAny);
 }
 public class Item{public int type;public int? shopCustomPrice;public Item(int t){type=t;}}
 public class Mod {public object Call(params object[] args){return false;}}
 public class Row{public Item Item;public string External;public int? Price;public Func<bool> Visible;}
 public class NPCShop{
  public static NPCShop Registered;public List<Row> Rows=new List<Row>();
  public NPCShop(int type,string name){if(type!=90||name!="ModMaterials")throw new Exception("Wrong shop");}
  public NPCShop Add(Item item,Condition condition){Rows.Add(new Row{Item=item,Price=item.shopCustomPrice,Visible=condition.Predicate});return this;}
  public NPCShop AddModItemToShop(Mod mod,string name,int price){Rows.Add(new Row{External=name,Price=price,Visible=()=>true});return this;}
  public NPCShop AddModItemToShop(Mod mod,string name,int price,Func<bool> pred){Rows.Add(new Row{External=name,Price=price,Visible=pred});return this;}
  public void Register(){Registered=this;}
 }
 public static class Actual{
  static int Type=90;static string ModMaterialShop="ModMaterials";static Mod ThoriumMod=new Mod(),Calamity=new Mod();
  public static NPCShop Register(){NPCShop shop=null;$actual return NPCShop.Registered;}
 }
 public static class Test{
  static void Assert(bool v,string label){if(!v)throw new Exception(label);}
  public static string Run(){
   var rows=Actual.Register().Rows;var own=rows.Where(x=>x.Item!=null).ToArray();
   Assert(own.Select(x=>x.Item.type).SequenceEqual(new[]{1,2,3,4,5}),"Missing, duplicate or reordered own material row");
   Assert(own.Select(x=>x.Price).SequenceEqual(new int?[]{null,3000000,null,20000,20000}),"Price changed");
   string[] ext={"Petal","BrokenHeroFragment","WhiteDwarfFragment","CometFragment","CelestialFragment","TrueShadowScale","BloodSample","EbonianGel","PurifiedGel","UnholyCore","EssenceofEleum","EssenceofCinder","EssenceofChaos","Lumenite","DepthCells","AstralJelly","Stardust","LivingShard","SolarVeil","BarofLife","MeldBlob","UnholyEssence","BloodOrb","Phantoplasm","NightmareFuel","EndothermicEnergy","DarksunFragment"};
   Assert(rows.Where(x=>x.External!=null).Select(x=>x.External).SequenceEqual(ext),"Optional neighbors changed");
   int cases=0;
   foreach(bool hard in new[]{false,true}) foreach(bool mech in new[]{false,true}) foreach(bool moon in new[]{false,true}) foreach(bool golem in new[]{false,true}) foreach(bool plant in new[]{false,true}){
    Main.hardMode=hard;NPC.downedMechBossAny=mech;NPC.downedMoonlord=moon;NPC.downedGolemBoss=golem;NPC.downedPlantBoss=plant;
    Assert(own.Select(x=>x.Visible()).SequenceEqual(new[]{hard,hard,moon,mech,mech}),"Unexpected progression gate");
    cases++;
   }
   return "states="+cases+" own="+own.Length+" optional="+ext.Length;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
Write-Output ("OPERATOR_ORIGINAL_MATERIALS_PASS "+[ShopProof.Test]::Run()+"; extracted native registration, synthetic flags only")
