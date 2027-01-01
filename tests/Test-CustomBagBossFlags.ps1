# Endgame custom bags use the native BossBag open route, not manual developer armor rolls.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$classes=@()
foreach($name in @('BillCipherBag','KnucklesBag')){
 $source=Get-Content -Raw -LiteralPath (Join-Path $root "Items/Misc/$name.cs")
 $match=[regex]::Matches($source,'(?s)public override void SetStaticDefaults\(\)\s*\{[^{}]*\}')
 if($match.Count -ne 1){throw "$name missing exact static registration"}
 if($source -match 'TryGettingDevArmor\s*\(|OpenBossBag\s*\(|DropFromItem\s*\('){throw "$name manually opens/drops bag or rolls dev armor"}
 $classes+="public class $name : ModItem { $($match[0].Value) }"
}
$code=@"
using System;
namespace CustomBagFlagFixture {
 public class ModItem {public int Type;public virtual void SetStaticDefaults(){}}
 public static class ItemID {public static class Sets {public static bool[] BossBag=new bool[512];public static bool[] PreHardmodeLikeBossBag=new bool[512];}}
 $($classes -join "`n")
 public static class Test{
  public static int Run(){int cases=0;
   foreach(int id in new[]{71,333})foreach(bool billFirst in new[]{false,true}){
    Array.Clear(ItemID.Sets.BossBag,0,512);Array.Clear(ItemID.Sets.PreHardmodeLikeBossBag,0,512);
    ItemID.Sets.BossBag[1]=true;ItemID.Sets.PreHardmodeLikeBossBag[2]=true;
    var bill=new BillCipherBag{Type=id};var knuckles=new KnucklesBag{Type=id+1};
    if(billFirst)bill.SetStaticDefaults();else knuckles.SetStaticDefaults();
    int first=billFirst?id:id+1;int second=billFirst?id+1:id;
    if(!ItemID.Sets.BossBag[first]||ItemID.Sets.BossBag[second])throw new Exception("Wrong initial bag registration");
    if(billFirst)knuckles.SetStaticDefaults();else bill.SetStaticDefaults();
    bill.SetStaticDefaults();knuckles.SetStaticDefaults();
    for(int i=0;i<512;i++){
     bool boss=i==1||i==id||i==id+1;bool pre=i==2;
     if(ItemID.Sets.BossBag[i]!=boss||ItemID.Sets.PreHardmodeLikeBossBag[i]!=pre)throw new Exception("Unrelated flag changed or endgame bag restricted");
    }
    cases++;
   }return cases;
  }
 }
}
"@
Add-Type -TypeDefinition $code
$count=[CustomBagFlagFixture.Test]::Run()
Write-Output "CUSTOM_BAG_BOSS_FLAGS_PASS cases=$count; production-extracted static registrations of both bag classes, exact slot isolation and idempotence; not native loot rolls"
