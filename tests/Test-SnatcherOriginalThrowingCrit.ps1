# Legacy behavior reference: VVV101/AlchemistNPC 96065b4863d06890ba0a6314688b7ae5de203125
# Buffs/Snatcher.cs original threshold 5000 grants +5 melee/ranged/magic/thrown crit.
# Execute the actual extracted Update body; no native game or optional mod loads.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$src=Get-Content -Raw -LiteralPath (Join-Path $root 'Buffs/Snatcher.cs')
$m=[regex]::Match($src,'(?s)public override void Update\(Player player, ref int buffIndex\).*?\r?\n        }')
if(!$m.Success){throw 'Missing production Snatcher.Update body'}
$body=$m.Value.Replace('public override void','public void')
$fixture=@"
using System;
namespace SnatcherOriginalCritFixture {
 public static class DamageClass {public const int Generic=0,Melee=1,Ranged=2,Magic=3,Throwing=4,Summon=5;}
 public static class Main {public static int myPlayer=1;}
 public class Entity {public object GetSource_FromThis(string s)=>this;}
 public struct Point {public float X,Y;}
 public static class Projectiles {public static class Pets {public class Snatcher{}}}
 public static class ModContent {public static int ProjectileType<T>(){if(typeof(T)!=typeof(Projectiles.Pets.Snatcher))throw new Exception("unexpected projectile");return 2;}}
 public static class Projectile {
  public static int Calls,Owner;
  public static void NewProjectile(object source,float x,float y,float vx,float vy,int type,int damage,float knockback,int owner,float a,float b){
   if(!(source is Player)||type!=2||damage!=0||knockback!=0||vx!=0||vy!=0||a!=0||b!=0)throw new Exception("pet spawn args changed");Calls++;Owner=owner;
  }
 }
 public class AlchemistNPCRebornPlayer {public bool snatcher;public int SnatcherCounter;}
 public class Player:Entity {
  public readonly AlchemistNPCRebornPlayer Stats=new AlchemistNPCRebornPlayer();
  public int[] ownedProjectileCounts=new int[3],buffTime=new int[6];
  public Point position; public int width=20,height=42,whoAmI=1,statDefense=10,maxMinions=1,maxTurrets=1,statLifeMax=200,statLifeMax2=200,Deleted;
  public float moveSpeed=1f,endurance=0.1f;
  public float[] damage={1f,1f,1f,1f,1f,1f},crit={2f,30f,31f,32f,33f,34f},armor=new float[6];
  public T GetModPlayer<T>() where T:class=>Stats as T;
  public ref float GetDamage(int type)=>ref damage[type];
  public ref float GetCritChance(int type)=>ref crit[type];
  public ref float GetArmorPenetration(int type)=>ref armor[type];
  public void DelBuff(int index){if(index!=3)throw new Exception("delete index changed");Deleted++;}
 }
 public class Mod {public Player Owner;public int Calls;public void Call(string method,Player owner,int amount){if(method!="AddRogueCrit"||!ReferenceEquals(owner,Owner)||amount!=5)throw new Exception("optional call changed");Calls++;}}
 public static class ModLoader {public static Mod Calamity;public static int Lookups;public static Mod GetMod(string name){if(name!="CalamityMod")throw new Exception("unexpected optional lookup");Lookups++;return Calamity;}}
 public class Snatcher { $body }
 public static class Tests {
  static int checks;
  static void Check(bool success,string label){if(!success)throw new Exception(label);checks++;}
  static bool Near(float a,float b)=>Math.Abs(a-b)<0.0001f;
  public static int Run(){
   foreach(int score in new[]{4999,5000,6666,9999,12500})foreach(bool optional in new[]{false,true}){
    var p=new Player();p.Stats.SnatcherCounter=score;p.ownedProjectileCounts[2]=1;
    var mod=optional?new Mod{Owner=p}:null;ModLoader.Calamity=mod;ModLoader.Lookups=0;Projectile.Calls=0;
    int index=3;new Snatcher().Update(p,ref index);
    int bonus=score>=5000?5:0;
    Check(p.crit[DamageClass.Melee]==30+bonus&&p.crit[DamageClass.Ranged]==31+bonus&&p.crit[DamageClass.Magic]==32+bonus,"existing melee/ranged/magic threshold");
    Check(p.crit[DamageClass.Throwing]==33+bonus&&p.crit[DamageClass.Summon]==34&&p.crit[DamageClass.Generic]==2,"original throwing, no unrelated summon/generic bonus");
    Check(Near(p.moveSpeed,1.25f)&&p.statDefense==20&&Near(p.endurance,0.2f)&&p.maxMinions==2&&p.maxTurrets==2&&Near(p.damage[0],1.08f),"earlier progression unchanged");
    Check(p.armor[0]==(score>=6666?20:0)&&p.statLifeMax2==(score>=9999?220:200),"later progression unchanged");
    Check(p.Stats.snatcher&&p.buffTime[3]==18000&&index==3&&p.Deleted==0&&Projectile.Calls==0,"existing own pet refreshed, no duplicate spawn");
    Check(ModLoader.Lookups==(score>=5000?1:0)&&(!optional||mod.Calls==(score>=5000?1:0)),"optional call threshold unchanged");
   }
   foreach(int owner in new[]{1,2}){
    var p=new Player{whoAmI=owner};p.Stats.SnatcherCounter=5000;ModLoader.Calamity=null;Projectile.Calls=0;int index=3;
    new Snatcher().Update(p,ref index);
    Check(p.Deleted==1&&index==2&&!p.Stats.snatcher,"existing expired buff handling");
    Check(Projectile.Calls==(owner==Main.myPlayer?1:0)&&(Projectile.Calls==0||Projectile.Owner==owner),"existing owner-only spawn");
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[SnatcherOriginalCritFixture.Tests]::Run()
Write-Output "SNATCHER_ORIGINAL_THROWING_CRIT_PASS groups=$n production-extracted threshold and neighboring behavior, not native runtime"
