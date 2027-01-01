# Synthetic only: never opens a real player, world, Steam or cloud save.
param([string]$FixtureParent=[IO.Path]::GetTempPath())
$ErrorActionPreference='Stop'
$root=Join-Path $FixtureParent ('ANR-player-migration-fixture-'+[Guid]::NewGuid().ToString('N'))
$source=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'PlayerCopyMigration/Migration.cs.txt')
$fixture=@"
namespace ReforgedMigration {
 public static class SyntheticPlayer {
  static PlayerSidecar.Node Item(string mod=PlayerSidecar.OldId,string name="BetsyBooster",int slot=0)=>PlayerSidecar.C(("mod",PlayerSidecar.S(mod)),("name",PlayerSidecar.S(name)),("slot",PlayerSidecar.N(slot,2)),("stack",PlayerSidecar.N(2)));
  public static PlayerSidecar.Node Make(){
   var pdata=PlayerSidecar.C(("boosts",PlayerSidecar.L(8,PlayerSidecar.S("BetsyBooster"))),("snatcherC",PlayerSidecar.L(8,PlayerSidecar.S("12500"))),("lifeC",PlayerSidecar.L(8,PlayerSidecar.S("2"))));
   var pdrec=PlayerSidecar.C(("mod",PlayerSidecar.S(PlayerSidecar.OldId)),("name",PlayerSidecar.S("AlchemistNPCRebornPlayer")),("data",pdata));
   var p=PlayerSidecar.C(
    ("inventory",PlayerSidecar.L(10,Item(),PlayerSidecar.C(("mod",PlayerSidecar.S("Terraria")),("id",PlayerSidecar.N(1)),("slot",PlayerSidecar.N(1,2))))),
    ("bank",PlayerSidecar.L(10,Item(name:"ReversivityCoinTier1"))),
    ("loadouts",PlayerSidecar.C(("loadout0Armor",PlayerSidecar.L(10,Item(name:"MoonLordBooster"))))),
    ("research",PlayerSidecar.L(10,PlayerSidecar.C(("mod",PlayerSidecar.S(PlayerSidecar.OldId)),("name",PlayerSidecar.S("BetsyBooster")),("sacrificeCount",PlayerSidecar.N(1))))),
    ("modBuffs",PlayerSidecar.L(10,PlayerSidecar.C(("mod",PlayerSidecar.S(PlayerSidecar.OldId)),("name",PlayerSidecar.S("AntiBuff")),("time",PlayerSidecar.N(300))))),
    ("modData",PlayerSidecar.L(10,pdrec)),
    ("usedMods",PlayerSidecar.L(8,PlayerSidecar.S(PlayerSidecar.OldId))),
    ("hair",PlayerSidecar.S("")),("hairDye",PlayerSidecar.S("")),("usedModPack",PlayerSidecar.S("")),("infoDisplays",PlayerSidecar.L(8)),("builderToggles",PlayerSidecar.L(10)));
   return p;
  }
  static void Assert(bool b,string why){if(!b)throw new System.Exception(why);}
  static void Reject(System.Action action){bool blocked=false;try{action();}catch(System.IO.InvalidDataException){blocked=true;}catch(System.Text.DecoderFallbackException){blocked=true;}Assert(blocked,"Negative unexpectedly accepted");}
  static byte[] Gzip(byte[] raw){using(var output=new System.IO.MemoryStream()){using(var gz=new System.IO.Compression.GZipStream(output,System.IO.Compression.CompressionLevel.Optimal,true)){gz.Write(raw,0,raw.Length);}return output.ToArray();}}
  public static int Run(string[] map){
   int checks=0;var original=PlayerSidecar.Encode(Make());var result=PlayerSidecar.ConvertCopy(original,map,map,PlayerSidecar.Format);
   Assert(!result.AlreadyNew&&result.Changes.Length==7,"Expected seven typed identity changes");checks++;
   var decoded=PlayerSidecar.Decode(result.Bytes);var d=decoded.Compound;
   Assert(d["inventory"].List[0].Compound["mod"].Str==PlayerSidecar.NewId&&d["inventory"].List[1].Compound["mod"].Str=="Terraria"&&d["usedMods"].List[0].Str==PlayerSidecar.NewId,"Wrong item identities");checks++;
   Assert(d["modData"].List[0].Compound["name"].Str=="AlchemistNPCRebornPlayer"&&d["modData"].List[0].Compound["data"].Compound["snatcherC"].List[0].Str=="12500","Player payload changed");checks++;
   var again=PlayerSidecar.ConvertCopy(result.Bytes,map,map,PlayerSidecar.Format);
   Assert(again.AlreadyNew&&again.Changes.Length==0&&System.Linq.Enumerable.SequenceEqual(again.Bytes,result.Bytes),"Non-idempotent output");checks++;
   Reject(()=>PlayerSidecar.ConvertCopy(original,map,map,"old"));checks++;
   Reject(()=>PlayerSidecar.ConvertCopy(original,map,System.Linq.Enumerable.ToArray(System.Linq.Enumerable.Skip(map,1)),PlayerSidecar.Format));checks++;
   Reject(()=>PlayerSidecar.ConvertCopy(original,map,System.Linq.Enumerable.ToArray(System.Linq.Enumerable.Concat(map,new[]{map[0]})),PlayerSidecar.Format));checks++;
   System.Action<System.Action<PlayerSidecar.Node>> mutate=change=>{var p=Make();change(p);Reject(()=>PlayerSidecar.ConvertCopy(PlayerSidecar.Encode(p),map,map,PlayerSidecar.Format));checks++;};
   mutate(p=>p.Compound["inventory"].List[0].Compound["name"].Value="UnknownItem");
   mutate(p=>p.Compound["inventory"].List[0].Compound["mod"].Value=PlayerSidecar.NewId);
   mutate(p=>p.Compound["usedMods"].List.Add(PlayerSidecar.S("AnotherMod")));
   mutate(p=>p.Compound["usedMods"].List.Clear());
   mutate(p=>p.Compound["unrecognized"]=PlayerSidecar.S(PlayerSidecar.OldId));
   mutate(p=>p.Compound["inventory"].List[0].Compound["modPrefixMod"]=PlayerSidecar.S(PlayerSidecar.OldId));
   mutate(p=>p.Compound["inventory"].List[0].Compound["data"]=PlayerSidecar.C(("opaque",PlayerSidecar.S(PlayerSidecar.OldId))));
   mutate(p=>p.Compound["inventory"].List[0].Compound["globalData"]=PlayerSidecar.L(10,PlayerSidecar.C(("mod",PlayerSidecar.S("OtherMod")))));
   mutate(p=>p.Compound["inventory"].List[1].Compound["slot"]=PlayerSidecar.N(0,2));
   mutate(p=>p.Compound["modData"].List[0].Compound["data"].Compound["boosts"].List.Add(PlayerSidecar.S("UnknownBoost")));
   mutate(p=>p.Compound["modData"].List[0].Compound["data"].Compound["snatcherC"].List[0].Value="-1");
   mutate(p=>p.Compound["hair"].Value=PlayerSidecar.OldId+"/UnknownHair");
   mutate(p=>p.Compound["modBuffs"].List[0].Compound["name"].Value="BetsyBooster"); // wrong typed category
   var limits=new System.Collections.Generic.Dictionary<string,int>{{"armor",20},{"dye",10},{"inventory",59},{"miscEquips",5},{"miscDyes",5},{"bank",40},{"bank2",40},{"bank3",40},{"bank4",40},{"temporaryItemSlots",4}};
   foreach(var kv in limits){
    var good=Make();good.Compound[kv.Key]=PlayerSidecar.L(10,Item(slot:kv.Value-1));PlayerSidecar.ConvertCopy(PlayerSidecar.Encode(good),map,map,PlayerSidecar.Format);checks++;
    mutate(p=>p.Compound[kv.Key]=PlayerSidecar.L(10,Item(slot:kv.Value)));
    mutate(p=>p.Compound[kv.Key]=PlayerSidecar.L(10,Item(slot:-1)));
   }
   foreach(int index in new[]{0,1,2})foreach(bool armor in new[]{false,true}){
    string key="loadout"+index+(armor?"Armor":"Dye");int limit=armor?20:10;
    var good=Make();good.Compound["loadouts"].Compound[key]=PlayerSidecar.L(10,Item(slot:limit-1));PlayerSidecar.ConvertCopy(PlayerSidecar.Encode(good),map,map,PlayerSidecar.Format);checks++;
    mutate(p=>p.Compound["loadouts"].Compound[key]=PlayerSidecar.L(10,Item(slot:limit)));
    mutate(p=>p.Compound["loadouts"].Compound[key]=PlayerSidecar.L(10,Item(slot:-1)));
   }
   mutate(p=>p.Compound["loadouts"].Compound["loadout3Armor"]=PlayerSidecar.L(10,Item(slot:0)));
   mutate(p=>p.Compound["bank"]=PlayerSidecar.L(10,Item(slot:100)));
   var corrupt=(byte[])original.Clone();corrupt[corrupt.Length-8]^=1;Reject(()=>PlayerSidecar.Decode(corrupt));checks++;
   Reject(()=>PlayerSidecar.Decode(new byte[]{1,2,3}));checks++;
   var trailing=System.Linq.Enumerable.ToArray(System.Linq.Enumerable.Concat(original,new byte[]{1,2,3}));Reject(()=>PlayerSidecar.Decode(trailing));checks++;
   var copiedTrailer=System.Linq.Enumerable.ToArray(System.Linq.Enumerable.Concat(original,System.Linq.Enumerable.Skip(original,original.Length-8)));Reject(()=>PlayerSidecar.Decode(copiedTrailer));checks++;
   var secondMember=System.Linq.Enumerable.ToArray(System.Linq.Enumerable.Concat(original,original));Reject(()=>PlayerSidecar.Decode(secondMember));checks++;
   Reject(()=>PlayerSidecar.Decode(Gzip(new byte[]{10,0,0,8,0,1,97,0,1,98,8,0,1,97,0,1,99,0})));checks++; // duplicate key
   Reject(()=>PlayerSidecar.Decode(Gzip(new byte[]{10,0,0,12,0,1,97,0})));checks++; // unknown payload type
   Reject(()=>PlayerSidecar.Decode(Gzip(new byte[]{10,0,0,9,0,1,97,8,127,255,255,255,0})));checks++; // oversized list
   Reject(()=>PlayerSidecar.Decode(Gzip(new byte[]{10,0,0,0,0})));checks++; // trailing root byte
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition ($source+"`n"+$fixture)
$mapPath=Join-Path $PSScriptRoot 'PlayerCopyMigration/old-content-map.tsv'
$map=[string[]](Get-Content -LiteralPath $mapPath)
$checks=[ReforgedMigration.SyntheticPlayer]::Run($map)
$null=New-Item -ItemType Directory -Path $root
$null=New-Item -ItemType Directory -Path (Join-Path $root 'input')
$side=Join-Path $root 'input/fixture.tplr';$player=Join-Path $root 'input/fixture.plr';$targetMap=Join-Path $root 'synthetic-target-map.tsv'
[IO.File]::WriteAllBytes($side,[ReforgedMigration.PlayerSidecar]::Encode([ReforgedMigration.SyntheticPlayer]::Make()))
[IO.File]::WriteAllBytes($player,[byte[]](17,31,97,5,0,8)) # opaque fictional companion, NOT a valid native player
Copy-Item -LiteralPath $mapPath -Destination $targetMap
$sideHash=(Get-FileHash $side).Hash;$playerHash=(Get-FileHash $player).Hash;$targetHash=(Get-FileHash $targetMap).Hash
$args=@{ScratchRoot=$root;SidecarCopy=$side;ExpectedSidecarSha256=$sideHash;ExpectedPlayerSha256=$playerHash;TargetContentMap=$targetMap;ExpectedTargetMapSha256=$targetHash;DeclaredSourceFormat='2026.10.3.1';OutputName='result'}
$script=Join-Path $PSScriptRoot 'Migrate-PlayerCopy.ps1'
$wrong=$args.Clone();$wrong.ExpectedSidecarSha256='0'*64
$failed=$false;try{& $script @wrong|Out-Null}catch{if($_.Exception.Message -like '*Input hash changed*'){$failed=$true}else{throw}};if(!$failed){throw 'Wrong source hash accepted'}
$oversized=Join-Path $root 'oversized-synthetic-map.tsv'
$fs=[IO.FileStream]::new($oversized,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None);try{$fs.SetLength(1MB+1)}finally{$fs.Dispose()}
$wrong=$args.Clone();$wrong.TargetContentMap=$oversized
$failed=$false;try{& $script @wrong|Out-Null}catch{if($_.Exception.Message -like '*File size bound*'){$failed=$true}else{throw}};if(!$failed){throw 'Oversized map accepted'}
$d=& $script @args
if(!$d.dryRun -or $d.status -ne 'PreviewOnly' -or !$d.originalUnchangedAtRecheck -or (Test-Path (Join-Path $root 'result'))){throw 'Default dry-run wrote output'}
$failed=$false;try{& $script @args -WriteCopy|Out-Null}catch{if($_.Exception.Message -like '*Preview write is restricted*'){$failed=$true}else{throw}};if(!$failed){throw 'Preview real-write gate not enforced'}
$copies=& $script @args -WriteCopy -SyntheticFixture
if($copies.status -ne 'CopyCreated' -or !$copies.originalUnchangedAtRecheck -or (Get-FileHash $side).Hash -ne $sideHash -or (Get-FileHash $player).Hash -ne $playerHash){throw 'Original changed'}
foreach($f in @('backup/fixture.tplr','backup/fixture.plr','player/fixture.plr')){$expected=if($f.EndsWith('.tplr')){$sideHash}else{$playerHash};if((Get-FileHash (Join-Path $root "result/$f")).Hash -ne $expected){throw 'Backup or companion mismatch'}}
if((Get-FileHash (Join-Path $root 'result/player/fixture.tplr')).Hash -ne $copies.migratedSidecarSha256){throw 'Migrated receipt mismatch'}
$failed=$false;try{& $script @args -WriteCopy -SyntheticFixture|Out-Null}catch{if($_.Exception.Message -like '*Output already exists*'){$failed=$true}else{throw}};if(!$failed){throw 'Overwrote output'}
Copy-Item -LiteralPath (Join-Path $root 'result/player/fixture.tplr') -Destination (Join-Path $root 'input/new.tplr')
Copy-Item -LiteralPath $player -Destination (Join-Path $root 'input/new.plr')
$newArgs=$args.Clone();$newArgs.SidecarCopy=Join-Path $root 'input/new.tplr';$newArgs.ExpectedSidecarSha256=$copies.migratedSidecarSha256;$newArgs.OutputName='already-new'
$again=& $script @newArgs -WriteCopy -SyntheticFixture
if($again.status -ne 'AlreadyNew' -or (Test-Path (Join-Path $root 'already-new'))){throw 'Already-new created output'}
$worldArgs=$args.Clone();$worldArgs.SidecarCopy=Join-Path $root 'input/fixture.twld'
$failed=$false;try{& $script @worldArgs|Out-Null}catch{if($_.Exception.Message -like '*.twld/world*'){$failed=$true}else{throw}};if(!$failed){throw 'World conversion not refused'}
"PASS: $checks typed parser/migration checks + dry-run, atomic copied pair/backup, original SHA, bounded read/hash refusal, preview write gate, no overwrite, already-new and world refusal; synthetic only. Fixture retained in dedicated temporary scratch."