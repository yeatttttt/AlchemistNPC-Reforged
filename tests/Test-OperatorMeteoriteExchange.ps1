# Source-extracted full Operator chat button and exchange callbacks, mocked Terraria APIs only.
$ErrorActionPreference='Stop'
$source=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/Operator.cs')
$start=$source.IndexOf('public override void SetChatButtons(ref string button, ref string button2)')
$end=$source.IndexOf('// IMPLEMENT WHEN WEAKREFERENCES FIXED',[Math]::Max(0,$start))
if($start -lt 0 -or $end -le $start){throw 'Missing Operator chat callbacks'}
$callbacks=$source.Substring($start,$end-$start).Replace('public override void','public void')
$localization=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../Localization/en-US.hjson')
if($localization -notmatch '(?m)^\s*OperatorMeteoriteExchange:\s*Open Mystery Meteorite\s*$'){throw 'Missing exchange label'}
$code=@"
using System;
namespace OperatorExchangeFixture {
 namespace Items.Misc {public class SymbioteMeteorite{}}
 namespace Items.Equippable {public class Symbiote{}}
 public static class ModContent {
  public static int ItemType<T>() => typeof(T)==typeof(Items.Misc.SymbioteMeteorite)?17:
   typeof(T)==typeof(Items.Equippable.Symbiote)?29:throw new Exception("Unexpected item identity");
 }
 public class Player {
  public int Inventory,Delta,ConsumeCalls,Awards,Counts;
  public bool ConsumeResult;
  public int LastReward;
  public object Gift=new object();
  public bool HasItem(int identity){if(identity!=17)throw new Exception("wrong query");return Inventory>0;}
  public int CountItem(int identity){if(identity!=17)throw new Exception("wrong count");Counts++;return Inventory;}
  public bool ConsumeItem(int identity){if(identity!=17)throw new Exception("wrong consumption");ConsumeCalls++;Inventory-=Delta;return ConsumeResult;}
  public object GetSource_GiftOrReward()=>Gift;
  public void QuickSpawnItem(object source,int identity){if(!ReferenceEquals(source,Gift))throw new Exception("wrong reward source");Awards++;LastReward=identity;}
 }
 public static class Main {public static bool expertMode;public static Player LocalPlayer;public static ulong GameUpdateCount=42;}
 public static class Language {public static string GetTextValue(string key)=>key;}
 public class Mod {public string GetLocalizationKey(string key)=>key;}
 public static class ShopChangeUIO {public static bool visible;public static string Shop="chosen";public static ulong timeStart;}
 public class Actual {
  public bool Shop1,Shop2,Shop3,Shop4,Shop5,Shop6;
  public string MaterialShop="materials",ModMaterialShop="mod-materials";
  public Mod Mod=new Mod();
  $callbacks
 }
 public static class Test {
  static int checks;
  static void Assert(bool condition,string label){if(!condition)throw new Exception(label);checks++;}
  public static int Run(){
   foreach(bool expert in new[]{false,true}){
    Main.expertMode=expert;
    foreach(int held in new[]{0,1,2})foreach(int atClick in new[]{0,1,2})
    foreach(bool firstButton in new[]{false,true})foreach(bool consumeResult in new[]{false,true})
    foreach(int delta in new[]{-1,0,1,2}){
     var player=new Player{Inventory=held,ConsumeResult=consumeResult,Delta=delta};
     Main.LocalPlayer=player;var op=new Actual();
     string first="",second="";op.SetChatButtons(ref first,ref second);
     Assert((second=="OperatorMeteoriteExchange")==(held>0),"label must follow inventory at draw");
     player.Inventory=atClick;string shop="unchanged";ShopChangeUIO.visible=false;ShopChangeUIO.timeStart=0;
     op.OnChatButtonClicked(firstButton,ref shop);
     bool attempted=!firstButton&&atClick>0;
     bool successful=attempted&&consumeResult&&delta==1;
     Assert(player.ConsumeCalls==(attempted?1:0),"only live second-button inventory may attempt consume");
     Assert(player.Awards==(successful?1:0),"one reward only after exact successful decrement");
     Assert(player.LastReward==(successful?29:0),"exact Symbiote identity");
     Assert(player.Inventory==atClick-(attempted?delta:0),"no unrequested mutation");
     if(attempted)Assert(shop=="unchanged"&&!ShopChangeUIO.visible&&!op.Shop1&&!op.Shop2,"exchange returns without opening shop, including veto");
     else if(firstButton)Assert(shop==(expert?"chosen":"materials")&&!ShopChangeUIO.visible,"normal first button remains shop");
     else Assert(expert?shop=="unchanged"&&ShopChangeUIO.visible&&ShopChangeUIO.timeStart==42:shop=="mod-materials"&&op.Shop2,"absent/stale item continues normal second button route");
    }
    var once=new Player{Inventory=1,ConsumeResult=true,Delta=1};Main.LocalPlayer=once;
    var exchange=new Actual();string shopResult="unchanged";exchange.OnChatButtonClicked(false,ref shopResult);
    exchange.OnChatButtonClicked(false,ref shopResult);
    Assert(once.Inventory==0&&once.ConsumeCalls==1&&once.Awards==1&&once.LastReward==29,"repeat click cannot award after final item consumed");
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $code -Language CSharp
$count=[OperatorExchangeFixture.Test]::Run()
Write-Output "OPERATOR_METEORITE_EXCHANGE_PASS checks=$count; actual extracted chat callbacks, mock Terraria APIs only"
