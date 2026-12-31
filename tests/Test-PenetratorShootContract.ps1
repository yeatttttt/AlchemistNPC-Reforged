# Compile the production hook bodies against a small deterministic contract fixture.
$ErrorActionPreference='Stop'
$s=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../Items/Weapons/Penetrator.cs')
$start=$s.IndexOf('public override void ModifyShootStats(')
$end=$s.IndexOf('public override Vector2? HoldoutOffset()', $start)
if($start -lt 0 -or $end -le $start){throw 'Expected hook scope missing'}
$methods=$s.Substring($start,$end-$start)
$fixture=@"
using System;
namespace PenetratorContract {
 public struct Vector2 { public int X,Y; public Vector2(int x,int y){X=x;Y=y;} }
 public class EntitySource_ItemUse_WithAmmo {}
 public class PlayerDeathReason {public static PlayerDeathReason ByOther(int id)=>new PlayerDeathReason();public static PlayerDeathReason ByCustomReason(string value)=>new PlayerDeathReason();}
 public class Player {public int statLife,Deaths;public bool Male;public string name="Fixture";public void KillMe(PlayerDeathReason reason,double damage,int dir,bool pvp){Deaths++;}}
 public class ModItem {public virtual void ModifyShootStats(Player p,ref Vector2 pos,ref Vector2 vel,ref int type,ref int dmg,ref float kb){} public virtual bool Shoot(Player p,EntitySource_ItemUse_WithAmmo s,Vector2 pos,Vector2 vel,int type,int dmg,float kb)=>true;}
 public class Actual : ModItem { $methods }
 public static class Test {
  static int checks;
  static void Check(bool ok,string msg){if(!ok)throw new Exception(msg);checks++;}
  public static int Run(){foreach(int initial in new[]{0,10,14,638})foreach(int hp in new[]{100,4,3,2,1})foreach(bool male in new[]{true,false}){
    ModItem item=new Actual();Player player=new Player{statLife=hp,Male=male};Vector2 pos=new Vector2(17,19),vel=new Vector2(-4,7);int type=initial,dmg=55;float kb=3.5f;
    item.ModifyShootStats(player,ref pos,ref vel,ref type,ref dmg,ref kb);
    Check(type==638,"intended projectile");Check(pos.X==17&&pos.Y==19&&vel.X==-4&&vel.Y==7&&dmg==55&&kb==3.5f,"unchanged inputs");Check(player.statLife==hp,"health not drained by modification hook");
    int vanillaSpawn=0;if(item.Shoot(player,new EntitySource_ItemUse_WithAmmo(),pos,vel,type,dmg,kb))vanillaSpawn++;
    Check(vanillaSpawn==1,"one vanilla spawn");Check(player.statLife==hp-3,"exact three HP drain");Check(player.Deaths==(hp<=3?1:0),"existing death threshold");
  }return checks;}
 }
}
"@
if($methods -match 'Projectile\.NewProjectile\s*\('){throw 'Manual projectile spawn could duplicate vanilla spawn'}
Add-Type -TypeDefinition $fixture -Language CSharp
$result=[PenetratorContract.Test]::Run()
Write-Output "PENETRATOR_SHOOT_CONTRACT_PASS checks=$result"
