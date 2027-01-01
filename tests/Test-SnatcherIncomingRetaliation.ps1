# Original Snatcher incoming-NPC retaliation: actual extracted modern hooks, not native runtime.
$ErrorActionPreference='Stop'
$source=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '..\AlchemistNPCRebornPlayer.cs')
function Extract-Hook([string]$name) {
 $start=$source.IndexOf("public override void $name(")
 if($start -lt 0){return ''}
 $brace=$source.IndexOf('{',$start); $depth=1; $end=$brace+1
 while($depth -gt 0 -and $end -lt $source.Length){if($source[$end] -eq '{'){$depth++}elseif($source[$end] -eq '}'){$depth--};$end++}
 if($depth -ne 0){throw "Unclosed hook $name"}
 return $source.Substring($start,$end-$start)
}
$outgoing=Extract-Hook 'OnHitNPC'
$incoming=Extract-Hook 'OnHitByNPC'
if(!$outgoing){throw 'Missing outgoing hook'}
$fixture=@"
using System;
namespace SnatcherRetaliationFixture {
 public class Entity{public object GetSource_FromThis(string s){return this;}}
 public class Player:Entity{
  public int whoAmI; public bool Buff;
  public bool HasBuff(int id){return Buff && id==131;}
  public struct HurtInfo {public bool PvP; public int SourceDamage,Damage;}
 }
 public class Main {public static int netMode,myPlayer; public static Player LocalPlayer;}
 public class NetmodeID{public const int SinglePlayer=0;}
 public struct Point {public float X,Y;}
 public class NPC {
  public Point Center;public int BuffCalls,AddedID,Duration;
  public struct HitInfo {}
  public void AddBuff(int id,int duration){BuffCalls++;AddedID=id;Duration=duration;}
 }
 public class BuffID{public const int Regeneration=2;}
 public class ModBuff{public int Type=131;}
 public class ModProjectile{public int Type=233;}
 public class Mod {
  public T Find<T>(string name) where T:new(){
   if((typeof(T)==typeof(ModBuff)&&name=="Snatcher")||(typeof(T)==typeof(ModProjectile)&&name=="Returner2"))return new T();
   throw new Exception("Unexpected mod lookup");
  }
 }
 public class Projectile {
  public static int Calls,Type,Damage,Owner;public static float X,Y,VX,VY,Knockback;public static object Source;
  public static void NewProjectile(object source,float x,float y,float vx,float vy,int type,int damage,float knockback,int owner){Calls++;Source=source;X=x;Y=y;VX=vx;VY=vy;Type=type;Damage=damage;Knockback=knockback;Owner=owner;}
 }
 public class ModPlayer {public Player Player=new Player();public Mod Mod=new Mod();public virtual void OnHitNPC(NPC target,NPC.HitInfo hit,int damageDone){}public virtual void OnHitByNPC(NPC npc,Player.HurtInfo hurtInfo){}}
 public class Actual:ModPlayer {public int SnatcherCounter;public bool CursedMirror;$outgoing $incoming}
 public static class Test {
  public static int Run(){
   int cases=0;
   // Counter, buff, mode, owner, exact local object, PvP, source damage.
   foreach(int[] row in new[]{
    new[]{12500,1,0,1,1,0,37}, // normal hit: source differs from final damage
    new[]{12499,1,0,1,1,0,37},
    new[]{12501,1,0,1,1,0,1},
    new[]{12500,0,0,1,1,0,37},
    new[]{12500,1,1,1,1,0,37}, // multiplayer client
    new[]{12500,1,2,1,1,0,37}, // server
    new[]{12500,1,0,0,1,0,37},
    new[]{12500,1,0,1,0,0,37},
    new[]{12500,1,0,1,1,1,37},
    new[]{12500,1,0,1,1,0,0},
    new[]{12500,1,0,1,1,0,-1},
    new[]{12500,1,0,1,1,0,int.MaxValue/10},
    new[]{12500,1,0,1,1,0,int.MaxValue/10+1},
   }){
    int counter=row[0], mode=row[2], source=row[6];
    bool buff=row[1]!=0, owner=row[3]!=0, sameRef=row[4]!=0, pvp=row[5]!=0;
    var a=new Actual{SnatcherCounter=counter,CursedMirror=true};a.Player.Buff=buff;a.Player.whoAmI=7;
    Main.netMode=mode;Main.myPlayer=owner?7:4;Main.LocalPlayer=sameRef?a.Player:new Player{whoAmI=7};
    var victim=new NPC{Center=new Point{X=42,Y=17}};var attacker=new NPC{Center=new Point{X=91,Y=26}};
    Projectile.Calls=0;a.OnHitNPC(victim,new NPC.HitInfo(),20);
    if(Projectile.Calls!=0||victim.BuffCalls!=1||victim.AddedID!=BuffID.Regeneration||victim.Duration!=100)throw new Exception("Outgoing attack reflection or changed CursedMirror");
    a.OnHitByNPC(attacker,new Player.HurtInfo{PvP=pvp,SourceDamage=source,Damage=99});
    bool expected=counter>=12500&&buff&&mode==0&&owner&&sameRef&&!pvp&&source>0&&source<=int.MaxValue/10;
    if(Projectile.Calls!=(expected?1:0)||attacker.BuffCalls!=0)throw new Exception("Incoming NPC scope/count");
    if(expected&&(!object.ReferenceEquals(Projectile.Source,a.Player)||Projectile.X!=91||Projectile.Y!=26||Projectile.VX!=0||Projectile.VY!=0||Projectile.Knockback!=0||Projectile.Type!=233||Projectile.Damage!=source*10||Projectile.Owner!=7))throw new Exception("Wrong retaliation source/position/type/damage/owner");
    // Its own outgoing projectile hit must not recursively trigger reflection.
    a.CursedMirror=false;a.OnHitNPC(attacker,new NPC.HitInfo(),Projectile.Damage);
    if(Projectile.Calls!=(expected?1:0)||attacker.BuffCalls!=0)throw new Exception("Recursive outgoing reflection");
    cases++;
   }
   return cases;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[SnatcherRetaliationFixture.Test]::Run()
Write-Output "Snatcher incoming retaliation: $count production-extracted synthetic scenarios passed"
