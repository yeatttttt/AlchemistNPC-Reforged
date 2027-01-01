# Native makeNPC routing: extract production item bodies and execute a minimal model of the pinned dispatcher.
# tML 2026.10.3.1 Player.ItemCheck_ReleaseCritter calls ApplyItemTime (which invokes UseItem)
# and then NPC.ReleaseNPC with makeNPC. This is a synthetic contract, not native gameplay.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
function Extract-Method($source,$signature,$optional=$false){
 $start=$source.IndexOf($signature,[StringComparison]::Ordinal)
 if($start -lt 0){if($optional){return ''};throw "Missing method $signature"}
 if($start -ne $source.LastIndexOf($signature,[StringComparison]::Ordinal)){throw "Duplicate method $signature"}
 $open=$source.IndexOf('{',$start);$depth=1;$end=$open+1
 while($depth -gt 0 -and $end -lt $source.Length){if($source[$end] -eq '{'){$depth++}elseif($source[$end] -eq '}'){$depth--};$end++}
 if($depth -ne 0){throw "Unbalanced method $signature"}
 return $source.Substring($start,$end-$start)
}
$classes=foreach($name in 'NotesBook','CaughtUnicorn'){
 $source=Get-Content -Raw -LiteralPath (Join-Path $root "Items/Summoning/$name.cs")
 $defaults=Extract-Method $source 'public override void SetDefaults()'
 $hold=Extract-Method $source 'public override void HoldItem(Player player)'
 $gate=Extract-Method $source 'public override bool CanUseItem(Player player)'
 $use=Extract-Method $source 'public override bool? UseItem(Player player)' $true
 "public sealed class $name : ModItem { $defaults $hold $gate $use }"
}
$joined=$classes -join "`n"
$fixture=@"
using System;
namespace NativeSummonFixture {
 public struct Vector2{public float X,Y; public Vector2(float x,float y){X=x;Y=y;}public static Vector2 operator +(Vector2 a,Vector2 b)=>new Vector2(a.X+b.X,a.Y+b.Y);}
 public sealed class Item{public int width,height,maxStack,value,rare,useAnimation,useTime,useStyle,makeNPC,type,UseSound;public bool consumable,noMelee,noUseGraphic;}
 public class ModItem{public Item Item=new Item();public virtual void SetDefaults(){}public virtual void HoldItem(Player p){}public virtual bool CanUseItem(Player p)=>true;public virtual bool? UseItem(Player p)=>null;}
 public sealed class Player{public int whoAmI,width=20,height=42;public static int tileRangeX,tileRangeY;}
 public static class Main{public static int myPlayer,netMode,mouseX,mouseY;public static Vector2 screenPosition;public static bool eclipse;public static void RegisterItemAnimation(int i,DrawAnimationVertical a){}}
 public sealed class DrawAnimationVertical{public DrawAnimationVertical(int t,int frames){}}
 public static class SoundID{public const int Item44=44;}public static class NPCID{public const int Unicorn=86;}public static class NetmodeID{public const int MultiplayerClient=1;}
 namespace NPCs{public class Explorer{}public class OtherworldlyPortal{}}
 public static class ModContent{public static int NPCType<T>(){if(typeof(T)==typeof(NPCs.Explorer))return 1001;if(typeof(T)==typeof(NPCs.OtherworldlyPortal))return 1002;throw new Exception("Unknown NPC");}}
 public static class NPC{public static bool Explorer,Portal;public static int SpawnCalls,ReleaseCalls,ReleaseType;public static Vector2 ReleasePoint;public static bool AnyNPCs(int t)=>t==1001?Explorer:t==1002&&Portal;public static void SpawnOnPlayer(int player,int type){SpawnCalls++;}public static void ReleaseNPC(Vector2 point,int type){ReleaseCalls++;ReleasePoint=point;ReleaseType=type;}}
 public static class Collision{public static bool Solid;public static bool SolidCollision(Vector2 p,int w,int h)=>Solid;}
 $joined
 public static class Test{
  static void Assert(bool a,string label){if(!a)throw new Exception(label);}
  // Model only the relevant normal SP natively admitted branch: ApplyItemTime invokes UseItem; then ReleaseNPC.
  static bool Dispatch(ModItem m,Player p,bool nativeCursorAdmitted){if(!m.CanUseItem(p))return false;if(!nativeCursorAdmitted)return m.UseItem(p)==true;bool? use=m.UseItem(p);Assert(use!=false,"Unexpected false native use");NPC.ReleaseNPC(Main.screenPosition+new Vector2(Main.mouseX,Main.mouseY),m.Item.makeNPC);return true;}
  public static string Run(){int cases=0;foreach(bool notes in new[]{false,true}){ModItem m=notes?(ModItem)new NotesBook():new CaughtUnicorn();m.SetDefaults();int target=notes?1002:86;
   Assert(m.Item.makeNPC==target&&m.Item.consumable&&m.Item.noMelee&&m.Item.noUseGraphic,"Original native item properties missing");Assert(m.Item.useTime==(notes?30:15)&&m.Item.useAnimation==m.Item.useTime,"Original use timing changed");Player.tileRangeX=4;Player.tileRangeY=5;var p=new Player{whoAmI=0};m.HoldItem(p);Assert(Player.tileRangeX==604&&Player.tileRangeY==605,"Original cursor range altered");
   Main.netMode=0;Main.myPlayer=0;Main.screenPosition=new Vector2(-270,500);Main.mouseX=143;Main.mouseY=29;
   foreach(bool eclipse in new[]{false,true})foreach(bool explorer in new[]{false,true})foreach(bool portal in new[]{false,true})foreach(bool solid in new[]{false,true})foreach(bool native in new[]{false,true}){
    Main.eclipse=eclipse;NPC.Explorer=explorer;NPC.Portal=portal;Collision.Solid=solid;NPC.SpawnCalls=NPC.ReleaseCalls=0;bool accepted=!solid&&native&&(!notes||(eclipse&&!explorer&&!portal));bool actual=Dispatch(m,p,native);
    Assert(actual==accepted,"Original eligibility changed");Assert(NPC.SpawnCalls==0,"Redundant explicit SpawnOnPlayer before native release");Assert(NPC.ReleaseCalls==(accepted?1:0),"Native release count wrong");if(accepted)Assert(NPC.ReleaseType==target&&NPC.ReleasePoint.X==-127&&NPC.ReleasePoint.Y==529,"Native NPC identity or world cursor altered");cases++;
   }
   Assert(m.UseItem(p)==null,"Vanilla default UseItem expected");
  }return "items=2 cases="+cases;
 }
}
}
"@
Add-Type -TypeDefinition $fixture
Write-Output ('NATIVE_SUMMON_DISPATCH_PASS '+[NativeSummonFixture.Test]::Run()+'; exact extracted item source and synthetic native dispatcher; no game')
