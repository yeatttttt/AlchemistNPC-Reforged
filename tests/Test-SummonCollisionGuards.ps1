# Original world-space cursor collision gate on consumable NPC summons. Extract real methods; no game or network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$names=@('RealityPiercer','AlchemistHorcrux','ArchitectHorcrux','BrewerHorcrux','JewelerHorcrux','MusicianHorcrux','TinkererHorcrux','APMC')
$targets=@('Explorer','Alchemist','Architect','Brewer','Jeweler','Musician','Tinkerer','Operator')
$methods=for($i=0;$i -lt $names.Count;$i++){
 $source=Get-Content -Raw -LiteralPath (Join-Path $root ('Items/Summoning/'+$names[$i]+'.cs'))
 $match=[regex]::Match($source,'public override bool CanUseItem\(Player player\)\s*\{(?<body>[^{}]+)\}')
 if(!$match.Success){throw ('Missing production CanUseItem: '+$names[$i])}
 'public static bool '+$names[$i]+'(Player player){'+$match.Groups['body'].Value+'}'
}
$joined=$methods -join "`n"
$fixture=@"
using System;
namespace SummonCollisionFixture {
 public struct Vector2{public float X,Y; public Vector2(float x,float y){X=x;Y=y;} public static Vector2 operator +(Vector2 a,Vector2 b)=>new Vector2(a.X+b.X,a.Y+b.Y);}
 public sealed class Player{public int width,height;}
 public static class Main{public static Vector2 screenPosition;public static int mouseX,mouseY,netMode;}
 namespace NPCs{public class Explorer{} public class Alchemist{} public class Architect{} public class Brewer{} public class Jeweler{} public class Musician{} public class Tinkerer{} public class Operator{}}
 public static class ModContent{public static int NPCType<T>(){return Array.IndexOf(Test.Types,typeof(T))+1;}}
 public static class NPC{public static int Existing;public static bool AnyNPCs(int type){if(type<=0)throw new Exception("wrong typed ID");return Existing==type;}}
 public static class Collision{public static bool Solid;public static int Calls;public static Vector2 Seen;public static int Width,Height;public static bool SolidCollision(Vector2 p,int w,int h){Calls++;Seen=p;Width=w;Height=h;return Solid;}}
 public static class Actual { $joined }
 public static class Test{
  public static readonly Type[] Types={typeof(NPCs.Explorer),typeof(NPCs.Alchemist),typeof(NPCs.Architect),typeof(NPCs.Brewer),typeof(NPCs.Jeweler),typeof(NPCs.Musician),typeof(NPCs.Tinkerer),typeof(NPCs.Operator)};
  public static string Run(){Func<Player,bool>[] actions={Actual.RealityPiercer,Actual.AlchemistHorcrux,Actual.ArchitectHorcrux,Actual.BrewerHorcrux,Actual.JewelerHorcrux,Actual.MusicianHorcrux,Actual.TinkererHorcrux,Actual.APMC};int cases=0;
   for(int i=0;i<actions.Length;i++)foreach(int net in new[]{0,1,2})foreach(bool solid in new[]{false,true})foreach(int existing in new[]{0,i+1,(i+1)%actions.Length+1}){
    Main.netMode=net;Main.screenPosition=new Vector2(-270.25f,500.5f);Main.mouseX=143;Main.mouseY=29;var player=new Player{width=20+i,height=40+i};NPC.Existing=existing;Collision.Solid=solid;Collision.Calls=0;
    bool allowed=actions[i](player),duplicate=existing==i+1;
    if(allowed!=(!duplicate&&!solid))throw new Exception("Wrong eligibility: "+Types[i].Name+" net="+net+" solid="+solid+" existing="+existing);
    if(Collision.Calls!=(duplicate?0:1))throw new Exception("Wrong collision short-circuit: "+Types[i].Name);
    if(!duplicate&&(Collision.Seen.X!=-127.25f||Collision.Seen.Y!=529.5f||Collision.Width!=player.width||Collision.Height!=player.height))throw new Exception("Wrong world cursor or player dimensions: "+Types[i].Name);
    cases++;
   }return "items="+actions.Length+" cases="+cases;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
Write-Output ('SUMMON_COLLISION_PASS '+[SummonCollisionFixture.Test]::Run()+'; six restored gates and two unchanged controls, synthetic only')
