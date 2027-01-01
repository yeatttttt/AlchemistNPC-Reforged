# Deterministic production-hook contract checks; no game, network, real framing or saves.
$ErrorActionPreference='Stop'
$root=Resolve-Path (Join-Path $PSScriptRoot '..')
function Source($relative){Get-Content -Raw -LiteralPath (Join-Path $root $relative)}
function Slice($s,$start,$end){$a=$s.IndexOf($start);$b=$s.IndexOf($end,$a);if($a -lt 0 -or $b -le $a){throw "Missing method boundary $start"};$s.Substring($a,$b-$a)}
$mod=Source 'AlchemistNPCRebornAgain.cs'
$packet=Slice $mod 'public override void HandlePacket(' 'public enum AlchemistNPCRebornMessageType'
if($packet -match 'reader\s*\.|TeleportClass|Logger\.|GetPacket|Send\('){throw 'Packet dispatcher must perform no reads, writes or effects'}
if($mod -notmatch 'TeleportPlayer\s*=\s*0'){throw 'Legacy identifier should stay reserved'}
$tele=Source 'Items/TeleportClass.cs'
if($tele -match 'GetPacket\(|NetMessage\.SendData|RemoteClient|SyncTeleport|forceHandle|syncData'){throw 'Legacy teleport routes remain'}
$teleHooks=Slice $tele 'public static bool IsSinglePlayer' 'private static void HandleDungeonTeleport('
$handlers=@('DungeonTeleport','OceanTeleport','OceanTeleportLeft','BeachTeleportRight','BeachTeleportLeft','HellTeleport','HellTeleportLeft','TempleTeleport','BeaconTeleport','JungleTeleport','JungleTeleportLeft')
$handlerStubs=$(for($i=0;$i -lt $handlers.Count;$i++){"private static void Handle$($handlers[$i])(Player p){Calls++;Last=$i;LastPlayer=p;}"}) -join "`n"
$names=@('BeachTeleporterPotion','JungleTeleporterPotion','OceanTeleporterPotion','UnderworldTeleportationPotion','DungeonTeleportationPotion','TempleTeleportationPotion','BeaconTeleportator')
$classes=foreach($name in $names){$s=Source "Items/$name.cs";$a=$s.IndexOf('public override bool ConsumeItem(');if($a -lt 0){throw "Missing consumable protection $name"};$b=$s.LastIndexOf('    }');if($b -le $a){throw 'class boundary'};$methods=$s.Substring($a,$b-$a);if($name -in @('DungeonTeleportationPotion','TempleTeleportationPotion','BeaconTeleportator')){$can=Slice $s 'public override bool CanUseItem(' 'public override bool ConsumeItem(';$methods=$can+$methods};"public class $name : ModItem { $methods }"}
$stats=Source 'Items/Misc/StatsChecker2.cs'
$statsAlt=Slice $stats 'public override bool AltFunctionUse(' 'public override void ModifyTooltips('
$statsUse=Slice $stats 'public override bool CanUseItem(' 'public override void UpdateInventory('
if($stats -notmatch 'tooltips.Add\(line12\)' -or $stats -notmatch 'player.accDreamCatcher\s*=\s*true'){throw 'Stats display/passive functionality must remain'}
$npc=Source 'NPCs/ModGlobalNPC.cs'
if($npc -match 'SyncPlayerVariables|Mod\.GetPacket\('){throw 'Legacy sender remains'}
$snatcher=Slice $npc 'if (Main.netMode == NetmodeID.SinglePlayer && player.HasBuff(Mod.Find<ModBuff>("Snatcher").Type)' 'if ((player.GetModPlayer<AlchemistNPCRebornPlayer>()).Extractor'
$buff=Source 'Buffs/Snatcher.cs'
if($buff -notmatch 'Main.netMode != NetmodeID.SinglePlayer\)\s*tipline \+= "\\n" \+ Language.GetTextValue\(Mod.GetLocalizationKey\("MultiplayerSafety.SnatcherProgressUnavailable"\)\)'){throw 'Missing Snatcher progress warning'}
foreach($locale in 'en-US','ru-RU'){ $local=Source "Localization/$locale.hjson"; foreach($key in 'TeleportUnavailable','SnatcherProgressUnavailable'){if($local -notmatch "(?m)^\s*$($key):\s*\S"){throw "Missing localized warning $locale $key"}} }
$fixture=@"
using System;
using System.IO;
using System.Collections.Generic;
namespace MultiplayerFailClosedFixture {
 public static class NetmodeID { public const int SinglePlayer=0,MultiplayerClient=1,Server=2; }
 public static class Main {public static int netMode,myPlayer;public static Player LocalPlayer=new Player();}
 public class Player {public int whoAmI,altFunctionUse,BuffCalls;public bool HasSnatcher;public readonly AlchemistNPCRebornPlayer Counter=new AlchemistNPCRebornPlayer();public readonly TeleportSystem Home=new TeleportSystem();public bool HasBuff(int id){BuffCalls++;return HasSnatcher;}public T GetModPlayer<T>() where T:class => typeof(T)==typeof(TeleportSystem)?Home as T:Counter as T;}
 public class AlchemistNPCRebornPlayer {public int SnatcherCounter;}
 public class TeleportSystem {public static int Calls;public void DoHomeTeleport(){Calls++;}}
 public class NPC {public bool friendly,SpawnedFromStatue; public int type;}
 public class ModBuff {public int Type=99;}
 public class ModNPC {public int Type;}
 public class Mod {public static int FindCalls;public bool TryFind<T>(string name,out T val) where T:class {FindCalls++;val=ModLoader.Ooze as T;return val!=null;}public T Find<T>(string name) where T:new(){FindCalls++;return new T();}public string GetLocalizationKey(string key)=>key;public virtual void HandlePacket(BinaryReader reader,int whoAmI){throw new Exception("base dispatch");}}
 public static class ModLoader {public static bool Present;public static ModNPC Ooze;public static int Calls;public static bool TryGetMod(string name,out Mod mod){Calls++;mod=Present?new Mod():null;return mod!=null;}}
 public class Item {public ModItem ModItem;public string Name;public void SetNameOverride(string name){Name=name;}}
 public class TooltipLine {public string Name,Text;public TooltipLine(Mod m,string n,string t){Name=n;Text=t;}}
 public static class Language {public static string GetTextValue(string key)=>key;}
 public class ModItem {public Mod Mod=new Mod();public Item Item=new Item();public virtual bool CanUseItem(Player player)=>true;public virtual bool? UseItem(Player player)=>null;public virtual bool ConsumeItem(Player player)=>true;public virtual bool AltFunctionUse(Player player)=>false;public virtual bool CanRightClick()=>false;public virtual void RightClick(Player player){} }
 public class GlobalItem {public Mod Mod=new Mod();public virtual void ModifyTooltips(Item item,List<TooltipLine> list){} }
 public static class SoundID {public const int Item6=6;}
 public static class SoundEngine {public static int Calls;public static void PlaySound(int sound){Calls++;}}
 public class ActualMod : Mod { $packet }
 public class TeleportClass : GlobalItem { public static int Calls,Last; public static Player LastPlayer; $teleHooks $handlerStubs }
 $classes
 namespace Misc { public class StatsChecker2 : ModItem {int place;bool TPIP1,TPIP2,TPIP4,TPIP5; $statsAlt $statsUse} }
 public class SnatcherHook {public Mod Mod=new Mod();public void Apply(Player player,NPC npc){$snatcher}}
 public class NoRead : MemoryStream {public override int Read(byte[] b,int o,int c)=>throw new Exception("unexpected read");public override int ReadByte()=>throw new Exception("unexpected byte read");public override int Read(Span<byte> b)=>throw new Exception("unexpected span read");}
 public static class Test {
  static int checks;
  static void Check(bool ok,string msg){if(!ok)throw new Exception(msg);checks++;}
  public static int Run(){var mod=new ActualMod();var p=Main.LocalPlayer;Main.myPlayer=0;p.whoAmI=0;var tele=new TeleportClass();var snatcher=new SnatcherHook();
  var consumables=new ModItem[]{new BeachTeleporterPotion(),new JungleTeleporterPotion(),new OceanTeleporterPotion(),new UnderworldTeleportationPotion(),new DungeonTeleportationPotion(),new TempleTeleportationPotion(),new BeaconTeleportator()};
  int[] left={4,9,2,6,0,7,8},alt={3,10,1,5,0,7,8};
  foreach(int mode in new[]{-1,0,1,2,3,int.MaxValue}){Main.netMode=mode;bool sp=mode==0;
   foreach(int who in new[]{-1,0,1,254,255,int.MaxValue})foreach(int length in new[]{0,1,4,5,16})foreach(byte discriminator in new byte[]{0,1,0x71,255}){var bytes=new byte[length];if(length>0)bytes[0]=discriminator;using var stream=new NoRead();stream.Write(bytes,0,bytes.Length);stream.Position=0;using var reader=new BinaryReader(stream);int old=TeleportClass.Calls;mod.HandlePacket(reader,who);Check(stream.Position==0&&TeleportClass.Calls==old,"packet did not read or dispatch");}
   for(int type=-1;type<=11;type++){int old=TeleportClass.Calls;TeleportClass.HandleTeleport(type);bool expect=sp&&type>=0&&type<=10;Check(TeleportClass.Calls-old==(expect?1:0),"shared direct route");if(expect)Check(TeleportClass.Last==type&&TeleportClass.LastPlayer==p,"SP destination and actor");}
   for(int i=0;i<consumables.Length;i++){var item=consumables[i];Check(item.ConsumeItem(p)==sp,"consumption guard");foreach(int action in new[]{0,2}){p.altFunctionUse=action;int old=TeleportClass.Calls;Check(item.CanUseItem(p)==sp,"can use");Check(TeleportClass.Calls-old==(sp&&i<4?1:0),"can-use route count");if(sp&&i<4)Check(TeleportClass.Last==(action==2?alt[i]:left[i]),"SP route preserved");old=TeleportClass.Calls;Check(item.UseItem(p)==sp,"direct use");Check(TeleportClass.Calls-old==(sp&&i>=4?1:0),"direct use route count");if(sp&&i>=4)Check(TeleportClass.Last==left[i],"SP direct destination");}
    if(i<4){Check(item.AltFunctionUse(p)==sp&&item.CanRightClick()==sp,"alternate/right-click eligibility");int old=TeleportClass.Calls;item.RightClick(p);Check(TeleportClass.Calls-old==(sp?1:0),"direct right-click no MP route");if(sp)Check(TeleportClass.Last==alt[i],"SP right-click destination");}
    var tips=new List<TooltipLine>();tele.ModifyTooltips(new Item{ModItem=item},tips);Check(tips.Count==(sp?0:1),"item warning only MP");if(!sp)Check(tips[0].Text=="MultiplayerSafety.TeleportUnavailable","warning localization key");
   }
   var stats=new Misc.StatsChecker2();p.altFunctionUse=0;int home=TeleportSystem.Calls,sound=SoundEngine.Calls;Check(stats.CanUseItem(p)==sp&&stats.AltFunctionUse(p)==sp,"Stats active use gate");Check(stats.UseItem(p)==sp,"Stats direct use gate");Check(TeleportSystem.Calls-home==(sp?1:0)&&SoundEngine.Calls-sound==(sp?1:0),"SP home route only");
   p.altFunctionUse=2;int oldCalls=TeleportClass.Calls;Check(stats.UseItem(p)==sp,"Stats direct alternate gate");Check(TeleportClass.Calls==oldCalls,"Stats alternate no teleport");if(sp)Check(stats.Item.Name=="PIP2","SP cycling preserved");else Check(stats.Item.Name==null,"MP no name/state change");
   var statTips=new List<TooltipLine>();tele.ModifyTooltips(new Item{ModItem=stats},statTips);Check(statTips.Count==(sp?0:1),"Stats MP warning");var others=new List<TooltipLine>();tele.ModifyTooltips(new Item{ModItem=new ModItem()},others);Check(others.Count==0,"unrelated item unaffected");
   foreach(int id in new[]{1,14,135,535,123})foreach(bool friendly in new[]{false,true})foreach(bool statue in new[]{false,true})foreach(bool buff in new[]{false,true})foreach(bool present in new[]{false,true})foreach(bool ooze in new[]{false,true})foreach(int count in new[]{0,123,int.MaxValue}){var npc=new NPC{type=id,friendly=friendly,SpawnedFromStatue=statue};p.HasSnatcher=buff;p.Counter.SnatcherCounter=count;ModLoader.Present=present;ModLoader.Ooze=ooze?new ModNPC{Type=id}:null;int lookup=ModLoader.Calls;int buffCalls=p.BuffCalls;snatcher.Apply(p,npc);bool allowed=sp&&buff&&!friendly&&!statue&&id==123&&!(present&&ooze)&&count<int.MaxValue;Check(p.Counter.SnatcherCounter==(allowed?count+1:count),"Snatcher exact counter guard");if(!sp)Check(ModLoader.Calls==lookup&&p.BuffCalls==buffCalls,"MP gate before lookup and mutation");}
  }
  return checks;
 }
}
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[MultiplayerFailClosedFixture.Test]::Run()
Write-Output "MULTIPLAYER_FAIL_CLOSED_PASS checks=$n actual production packet, routes, item hooks and Snatcher block; no network"
