# Verify the extracted production hook against the legacy attack-speed contract. No game/network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'Items/AlchemistGlobalItem.cs')
$start=$source.IndexOf('public override float UseSpeedMultiplier(Item item, Player player)')
$finish=$source.IndexOf('public override bool Shoot(',[Math]::Max(0,$start))
if($start -lt 0 -or $finish -le $start -or $source -match 'public override float UseTimeMultiplier\('){throw 'Expected speed hook, not time multiplier'}
$hook=$source.Substring($start,$finish-$start)
if($hook -notmatch 'return base\.UseSpeedMultiplier\(item, player\);'){throw 'Expected speed base fallback'}
$fixture=@"
using System;
namespace BoosterSpeedFixture {
 public class Item { public int useTime; }
 public class AlchemistNPCRebornPlayer { public int GolemBooster; public bool Symbiote; }
 public class Player { public readonly AlchemistNPCRebornPlayer State=new AlchemistNPCRebornPlayer(); public T GetModPlayer<T>() where T:class { return State as T; } }
 public static class Main { public static bool hardMode; }
 public static class NPC { public static bool downedMoonlord; }
 public class GlobalItem { public virtual float UseTimeMultiplier(Item item, Player player) { return 1f; } public virtual float UseSpeedMultiplier(Item item, Player player) { return 1f; } }
 public class Actual : GlobalItem { $hook }
 public static class Test {
  public static int Run() {
   int checks=0;
   var actual=new Actual();
   foreach(int useTime in new[]{3,4,30}) foreach(int golem in new[]{0,1}) foreach(bool sym in new[]{false,true}) foreach(int era in new[]{0,1,2}) {
    var item=new Item{useTime=useTime}; var player=new Player(); player.State.GolemBooster=golem; player.State.Symbiote=sym;
    Main.hardMode=era>0; NPC.downedMoonlord=era==2;
    float expected=useTime<=3?1f:golem==1?1.1f:!sym?1f:era==0?1.1f:era==1?1.15f:1.2f;
    float actualSpeed=actual.UseSpeedMultiplier(item,player);
    if(Math.Abs(actualSpeed-expected)>0.00001f || actual.UseTimeMultiplier(item,player)!=1f || player.State.GolemBooster!=golem || player.State.Symbiote!=sym) throw new Exception("Wrong legacy speed behavior");
    // tML UseSpeedMultiplier scales both durations inversely; never slow down a promised speed bonus.
    if(actualSpeed>1f && !(useTime/actualSpeed<useTime)) throw new Exception("Speed bonus slowed item");
    checks++;
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[BoosterSpeedFixture.Test]::Run()
Write-Output "Booster use speed: $count production-extracted cases passed (synthetic only)"
