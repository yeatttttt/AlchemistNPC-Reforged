# Restore the original Hardmode Beacon purchase. Production-extracted registration; no game/network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$src=Get-Content -Raw -LiteralPath (Join-Path $root 'NPCs/Alchemist.cs')
$start=$src.IndexOf('var shop = new NPCShop(Type, BaseShop)')
$end=$src.IndexOf('shop.Register();',[Math]::Max(0,$start))
if($start -lt 0 -or $end -le $start){throw 'BaseShop slot not found'}
$base=$src.Substring($start,$end-$start) -replace '(?s)/\*.*?\*/','' -replace '(?m)//.*$',''
$allEntries=[regex]::Matches($base,'\.Add(?:ModItemToShop)?(?:<[^>]+>)?\(').Count
if($allEntries -gt 39){throw 'Native 40-slot chest must leave a final empty slot, even without gating'}
$entry=[regex]::Matches($src,'\.AddModItemToShop<BeaconTeleportator>\([^\r\n]+\)')
if($entry.Count -ne 1 -or !$base.Contains($entry[0].Value)){throw 'One Beacon purchase in BaseShop only'}
$three=[regex]::Match($base,'(?s)\.AddModItemToShop<UnderworldTeleportationPotion>\([^\r\n]+\)\s*\.AddModItemToShop<BeaconTeleportator>\([^\r\n]+\)\s*\.AddModItemToShop<TempleTeleportationPotion>\([^\r\n]+\)').Value
if(!$three){throw 'Wrong legacy order among teleport potions'}
$helper=Get-Content -Raw -LiteralPath (Join-Path $root 'ExternalHelpers/AlchemistHelper.cs')
if($helper -notmatch 'AddModItemToShop<T>\(this NPCShop shop, int price, Func<bool> predicate\).*?where T : ModItem' -or $helper -notmatch 'shop\.Add\(new Item\(ModContent\.ItemType<T>\(\)\) \{ shopCustomPrice = price \}, new Condition\("", predicate\)\);'){throw 'Production registration must retain the live predicate and exact item price'}
$item=Get-Content -Raw -LiteralPath (Join-Path $root 'Items/BeaconTeleportator.cs')
$route=Get-Content -Raw -LiteralPath (Join-Path $root 'Items/TeleportClass.cs')
if($item -notmatch 'CanUseItem\(Player player\) => TeleportClass\.IsSinglePlayer;' -or $item -notmatch 'ConsumeItem\(Player player\) => TeleportClass\.IsSinglePlayer;' -or $item -notmatch 'if \(!TeleportClass\.IsSinglePlayer\) return false;' -or $item -notmatch 'TeleportClass\.HandleTeleport\(8\)'){throw 'Beacon must remain SP-only, nonconsuming in multiplayer, with its existing route'}
if($route -notmatch 'TempleTeleportationPotion or BeaconTeleportator or Misc\.StatsChecker2' -or $route -notmatch 'IsSinglePlayer => Main\.netMode == NetmodeID\.SinglePlayer;'){throw 'Existing multiplayer warning/guard must remain'}
$fixture=@"
using System;
using System.Collections.Generic;
namespace BeaconShopFixture {
 public static class Main { public static bool hardMode; }
 public static class NPC { public static bool downedPlantBoss; }
 public class UnderworldTeleportationPotion {} public class BeaconTeleportator {} public class TempleTeleportationPotion {}
 public class Shop {
  public readonly List<(Type type, int price, Func<bool> gate)> Entries = new List<(Type, int, Func<bool>)>();
  public Shop AddModItemToShop<T>(int price, Func<bool> predicate) { Entries.Add((typeof(T),price,predicate)); return this; }
 }
 public static class Test {
  public static int Run() {
   int checks=0;
   foreach(bool initial in new[]{false,true}) {
    Main.hardMode=initial;
    var shop=new Shop() $three;
    if(shop.Entries.Count!=3 || shop.Entries[1].type!=typeof(BeaconTeleportator) || shop.Entries[1].price!=25000 || shop.Entries[0].price!=50000 || shop.Entries[2].price!=100000) throw new Exception("Wrong legacy shop tuple");
    checks++;
    foreach(bool hard in new[]{false,true,false,true}) foreach(bool plantera in new[]{false,true}) {
      Main.hardMode=hard; NPC.downedPlantBoss=plantera;
      if(shop.Entries[1].gate()!=hard || shop.Entries[0].gate()!=hard || shop.Entries[2].gate()!=plantera) throw new Exception("Wrong live progression gate");
      checks++;
    }
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[BeaconShopFixture.Test]::Run()
Write-Output "PASS $count production-extracted Beacon shop cases; 1 unique purchase, $allEntries maximum registered base entries, existing SP-only guards preserved. Synthetic registration only."