# Production-extracted lease reservation, subscription residue and close generation.
# No engine, no saves, no network. Native predicate behavior requires an isolated SP client.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$p='Interface/DimensionalCasketRangeProof.cs'
$s=Get-Content -Raw -LiteralPath (Join-Path $root $p)
function Require([bool]$ok,[string]$message){if(-not $ok){throw $message}}
$actual=Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.cs' | Where-Object {
    $_.FullName -notmatch '[\\/]\.git[\\/]' -and $_.FullName -ne (Resolve-Path -LiteralPath (Join-Path $root $p)).Path -and $_.FullName -ne (Resolve-Path -LiteralPath (Join-Path $root 'Interface/CasketItemInteractionPrototype.cs')).Path
} | Select-String -Pattern '\bDimensionalCasketRangeProof\b'
Require ($null -eq $actual) 'Range proof unexpectedly referenced outside dormant interaction prototype'
Require ($s -match 'SHA256\.HashData\(original\)\) != PinnedUpdateIL' -and
    $s -match '857BA43773B53D977131EE105B7B08AA6764A775D048BD9DBF0E7E97E969864E') 'Exact native IL pin removed'
Require ($s -match 'return intersects \|\| \(ReferenceEquals\(current, player\) && IsOwned\);') 'Original true must remain true; false may change only for owned player'
Require ($s -match 'ReferenceEquals\(leaseSlot\.Active, this\) && session\.IsValid\(\)' -and $s -match '!revoked' -and
    $s -match 'CurrentChest\(\) == chest') 'Scoped ownership proof missing'
Require ($s -notmatch 'tileRange[XY]\s*=' -and ([regex]::Matches($s,'\.SetTalkNPC\(').Count -eq 2) -and
    $s -match '\(\) => player\.SetTalkNPC\(-1, false\)' -and
    ([regex]::Matches($s,'Main\.SetNPCShopIndex\(').Count -eq 0) -and $s -match 'CasketObservedNativeCall\.Invoke\(observedShopIndex, 0\)') 'Only guarded open and owned close may mutate native chat; no reassert/range change'
Require ($s -match 'ReferenceEquals\(close, Destination\(il\[i \+ 5\]\)\)' -and
    $s -match 'ReferenceEquals\(close, Destination\(il\[i \+ 11\]\)\)' -and
    $s -match 'PlayerInteractionAnchor.*get_InUse' -and $s -match 'SetTalkNPC", 2') 'Native chest/NPC/tile-anchor closure pattern missing'
Require ($s -match '(?s)if \(candidate >= 0\)\s*return;.*if \(candidate < 0\)\s*return;.*EmitDelegate<Func<bool, Player, bool>>\(PermitRange\)') 'Absent/ambiguous range patch no longer fail closed'
Require ($s -match '(?s)!Terraria\.Program\.IsMainThread.*if \(!leaseSlot\.TryReserve\(candidate\)\).*candidate\.hooks\.TryAttach') 'Game-thread unique reservation must precede subscription'
foreach($event in @('IL_Player.Update','On_Player.SetTalkNPC','On_Main.SetNPCShopIndex','On_Chest.SetupShop_string_NPC','On_Chest.SetupShop_int')){
    $literal=[regex]::Escape($event)
    Require (([regex]::Matches($s,$literal+'\s*\+=').Count -eq 1) -and ([regex]::Matches($s,$literal+'\s*-=').Count -eq 1)) "Hook subscribe/unsubscribe mismatch: $event"
}
Require ($s -match '(?s)armed = false;\s*revoked = true;.*hooks\.TryDetach\(leaseSlot\.MarkFault\);.*if \(detached\).*leaseSlot\.Release\(this\)') 'Disarm before release; failed detaches must retain slot'
Require ($s -match '(?s)CasketOwnedClose\.TryClose\(.*\(\) => player\.SetTalkNPC\(-1, false\),\s*CanCloseShopAfterTalk,\s*\(\) => CasketObservedNativeCall\.Invoke\(observedShopIndex, 0\)\).*finally.*session\.Abandon\(\);.*DetachOnly\(\);') 'Close while observers installed, abandon after native mutation'
Require ($s -match '(?s)void ObserveTalk.*?ObserveNative\(.*?\);.*?orig\(self, index, fromNet\);' -and
    $s -match '(?s)void ObserveShopIndex.*?ObserveNative\(.*?\);.*?orig\(index\);' -and
    $s -match '(?s)void ObserveNamedShop.*?ObserveNative\(.*?\);.*?orig\(self, shopName, vendor\);' -and
    $s -match '(?s)void ObserveNumericShop.*?ObserveNative\(.*?\);.*?orig\(self, index\);') 'Native lifecycle observers must forward original calls'
Require ($s -match '(?s)void UnloadPrototype\(\).*leaseSlot\.MarkFault\(\);\s*leaseSlot\.Active\?\.RequestAbandon\(\);') 'Unload must close admission before observing Active'
Require ($s -match '(?s)void Dispose\(\).*?!Terraria\.Program\.IsMainThread.*?RequestAbandon\(\);\s*return;' -and
    $s -match '(?s)void RequestAbandon\(\).*?disposed = true;.*?ObserveMutation\(\);.*?Main\.QueueMainThreadAction\(' -and
    $s -match '(?s)void AbandonAndDetachOnMainThread\(\).*?!Terraria\.Program\.IsMainThread.*?!ReferenceEquals\(leaseSlot\.Active, this\).*?session\.Abandon\(\);') 'Off-thread revocation must defer current-owner session/hook cleanup'
Require ($s -match '(?s)candidate\.hooks\.TryAttach.*?candidate\.TryOpenObserved\(\).*?candidate\.armed = true' -and
    $s -match '(?s)opening\.TryStep\(1,.*?SetTalkNPC\(npcIndex, false\).*?opening\.TryStep\(2,.*?CasketObservedNativeCall\.Invoke\(observedShopIndex, ShopSlot\).*?opening\.TryStep\(3,.*?SetupShop\(openingShopName, npc\)' -and
    $s -match 'if \(!success\) session\.Abandon\(\);') 'Observed native opening must precede range arming and abandon failures'
Require ($s -match '5C98E38689EAABE997D2007AEB973F9A390520590B4DC268F3C983E3F40764B3' -and
    $s -match 'SHA256\.HashData\(setterIL\)\) != PinnedShopIndexIL' -and
    $s -match '(?s)candidate\.hooks\.TryAttach.*?candidate\.observedShopIndex = setter\.CreateDelegate<Action<int>>\(\)' -and
    $s -match 'MethodImplOptions\.NoInlining \| MethodImplOptions\.NoOptimization') 'Exact native wrapper pin and non-inline delegate call missing'
$a=$s.IndexOf('internal static class CasketThreadAdmission')
$b=$s.IndexOf('// Safety cleanup only.',$a)
Require ($a -ge 0 -and $b -gt $a) 'Missing production lifecycle helpers'
$helpers=$s.Substring($a,$b-$a)
$fixture=@"
using System;
using System.Linq;
using System.Threading;
using System.Runtime.CompilerServices;
namespace CasketLifecycleFixture {
 $helpers
 public static class Test {
   static int checks;
   static void Check(bool success,string label){if(!success)throw new Exception(label);checks++;}
   public static int Run(){
    {
     var slot=new CasketLeaseSlot<object>();var a=new object();var b=new object();
     Check(slot.TryReserve(a)&&!slot.TryReserve(b),"single reserved slot");
     slot.Release(b);Check(ReferenceEquals(slot.Active,a),"nonowner cannot release");
     slot.Release(a);Check(slot.TryReserve(b),"released own slot");slot.Release(b);
     slot.MarkFault();Check(!slot.TryReserve(a),"permanent fault blocks future acquire");
    }
    // Unload before reservation, including after a caller sampled initial admission.
    foreach(bool initiallyAdmitted in new[]{false,true}){
     var slot=new CasketLeaseSlot<object>();var a=new object();
     bool sampled=initiallyAdmitted&&!slot.Faulted&&slot.Active==null;
     slot.MarkFault();
     Check(!slot.TryReserve(a)&&slot.Active==null&&slot.Faulted,"closed before reservation, sampled="+sampled);
    }
    {
     var slot=new CasketLeaseSlot<object>();var a=new object();Check(slot.TryReserve(a),"reserve first");
     slot.MarkFault();slot.Release(a);Check(!slot.TryReserve(new object()),"shutdown survives release");
    }
    {
     int main=Thread.CurrentThread.ManagedThreadId;int admitted=1,validations=0,permit=0;
     Func<bool> isMain=()=>Thread.CurrentThread.ManagedThreadId==main;
     Func<bool> allowed=()=>Volatile.Read(ref admitted)!=0;
     var worker=new Thread(()=>{if(CasketThreadAdmission.Check(isMain,allowed,()=>{Interlocked.Increment(ref validations);return true;}))Interlocked.Increment(ref permit);});
     worker.Start();worker.Join();
     Check(validations==0&&permit==0,"worker does not inspect session/engine");
     bool owned=CasketThreadAdmission.Check(isMain,allowed,()=>{
       var revoke=new Thread(()=>Interlocked.Exchange(ref admitted,0));revoke.Start();revoke.Join();
       validations++;return true;
     });
     Check(!owned&&validations==1,"concurrent revoke during IsOwned denies permit");
     Check(!CasketThreadAdmission.Check(isMain,allowed,()=>{validations++;return true;})&&validations==1,"revoked session not inspected again");
     Interlocked.Exchange(ref admitted,1);
     Check(CasketThreadAdmission.Check(isMain,allowed,()=>true),"main-thread valid admitted ownership");
    }
    {
     long generation=0;int talk=0,shop=0;
     Check(!CasketOwnedClose.TryClose(()=>true,()=>Interlocked.Read(ref generation),()=>{
       var revoke=new Thread(()=>Interlocked.Increment(ref generation));revoke.Start();revoke.Join();
     },()=>talk++,()=>true,()=>shop++)&&talk==0&&shop==0,"revocation during disarm prevents native writes");
    }
    {
     long generation=0;int admitted=1,talk=0,shop=0,disarm=0;
     Check(!CasketOwnedClose.TryClose(
       ()=>CasketThreadAdmission.Check(()=>true,()=>Volatile.Read(ref admitted)!=0,()=>{
         var revoke=new Thread(()=>{Interlocked.Exchange(ref admitted,0);Interlocked.Increment(ref generation);});
         revoke.Start();revoke.Join();return true;
       }),()=>Interlocked.Read(ref generation),()=>disarm++,()=>talk++,()=>true,()=>shop++)&&
       talk==0&&shop==0&&disarm==0,"off-thread revoke during actual close admission performs no native write");
    }
    {
     var observation=new CasketOpeningObservation();long generation=0;int index=0;
     Action<int> real=(value)=>{index=value;if(!observation.Consume(2))throw new Exception("observer missing");generation++;};
     Check(observation.TryStep(2,()=>index==0,()=>CasketObservedNativeCall.Invoke(real,1),()=>index==1,()=>generation),"delegate path actually observes exact native-style write");
     index=0;generation=0;
     Action<int> noObservation=(value)=>index=value;
     Check(!observation.TryStep(2,()=>index==0,()=>CasketObservedNativeCall.Invoke(noObservation,1),()=>index==1,()=>generation)&&index==1,
       "index readback without observer still fails closed");
    }
    // Native opening steps must each see exactly one expected observer and
    // validate context before/after. Extra same-method calls, absent/wrong
    // observation, invalid context or throw stop later native writes.
    foreach(int failure in new[]{0,1,2,3,4,5,6}){
     var observation=new CasketOpeningObservation();long generation=0;bool valid=true;int writes=0;bool success=true;bool threw=false;
     try{
      for(int step=1;step<=3;step++){
       int current=step;
       if(!observation.TryStep(current,()=>valid,()=>{
        writes++;
        if(current==2&&failure==1)return; // hook absent
        int observed=current==2&&failure==2?3:current;
        if(!observation.Consume(observed))valid=false;
        generation++;
        if(current==2&&failure==3){if(!observation.Consume(current))valid=false;generation++;}
        if(current==2&&failure==4)valid=false;
        if(current==2&&failure==5)throw new Exception("native write failed");
        if(current==2&&failure==6)generation++; // concurrent revocation
       },()=>valid,()=>generation)){success=false;break;}
      }
     }catch(Exception){threw=true;success=false;}
     Check(success==(failure==0)&&writes==(failure==0?3:2),"opening stops exactly on failing stage "+failure);
     Check(threw==(failure==5)&&!observation.Consume(2),"expected observation cleared even on failure");
    }
    // Test all five actual subscription positions. A failed add can have attached
    // partially; in either case the matching removal must be attempted.
    for(int fail=0;fail<5;fail++)foreach(bool after in new[]{false,true}){
     var adds=new int[5];var removes=new int[5];var live=new bool[5];
     var entries=Enumerable.Range(0,5).Select(i=>(
       (Action)(()=>{adds[i]++;if(i==fail&&!after)throw new Exception("add");live[i]=true;if(i==fail)throw new Exception("partial add");}),
       (Action)(()=>{removes[i]++;live[i]=false;}))).ToArray();
     var set=new CasketHookSet(entries);bool thrown=false;
     try {set.TryAttach(()=>true);}catch(Exception){thrown=true;}
     Check(thrown&&adds.Sum()==fail+1,"stop on exact partial add");
     Check(set.TryDetach(()=>throw new Exception("unexpected remove"))&&live.All(x=>!x),"all possible subscriptions removed");
     for(int i=0;i<5;i++)Check(removes[i]==(i<=fail?1:0),"partial add removal ownership");
    }
    // All five removal failures preserve the failed flag, keep the slot reserved,
    // retry only the residue, and fault all future acquires even after cleanup.
    for(int fail=0;fail<5;fail++){
     var slot=new CasketLeaseSlot<object>();var owner=new object();var other=new object();
     Check(slot.TryReserve(owner),"reserve before hooks");
     var removes=new int[5];var live=new bool[5];bool throwOnce=true;
     var entries=Enumerable.Range(0,5).Select(i=>(
       (Action)(()=>live[i]=true),
       (Action)(()=>{removes[i]++;if(i==fail&&throwOnce){throwOnce=false;throw new Exception("remove");}live[i]=false;}))).ToArray();
     var set=new CasketHookSet(entries);Check(set.TryAttach(()=>true),"all hooks attached");
     bool detached=set.TryDetach(slot.MarkFault);
     if(detached)slot.Release(owner);
     Check(!detached&&slot.Faulted&&ReferenceEquals(slot.Active,owner)&&!slot.TryReserve(other),"failed detach holds disarmed residue");
     Check(live.Count(x=>x)==1&&live[fail],"only failed subscription retained");
     detached=set.TryDetach(slot.MarkFault);if(detached)slot.Release(owner);
     Check(detached&&live.All(x=>!x)&&slot.Active==null&&!slot.TryReserve(other),"retry removes residue, permanent fault blocks reacquire");
     Check(removes[fail]==2&&removes.Where((x,i)=>i!=fail).All(x=>x==1),"retry only failed remove");
    }
    // Reentrant acquisition/unload while each subscription is in flight: leave
    // removal to outer registration, no more adds, no release to another owner.
    for(int cancelAt=0;cancelAt<5;cancelAt++){
     var slot=new CasketLeaseSlot<object>();var owner=new object();var other=new object();
     Check(slot.TryReserve(owner),"reserve before subscribe");
     var adds=new int[5];var removes=new int[5];bool unloading=false;CasketHookSet set=null;
     var entries=Enumerable.Range(0,5).Select(i=>(
       (Action)(()=>{adds[i]++;if(i==cancelAt){Check(!slot.TryReserve(other),"reentrant acquire refuses");
          Check(!set.TryAttach(()=>true),"reentrant registration refuses");unloading=true;
          Check(!set.TryDetach(slot.MarkFault)&&ReferenceEquals(slot.Active,owner),"inflight unload defers detach");}}),
       (Action)(()=>removes[i]++))).ToArray();
     set=new CasketHookSet(entries);
     Check(!set.TryAttach(()=>!unloading&&ReferenceEquals(slot.Active,owner)),"registration stops on unload");
     Check(adds.Sum()==cancelAt+1&&removes.All(x=>x==0),"no further subscriptions or premature removal");
     Check(set.TryDetach(slot.MarkFault),"outer registration releases deferred hooks");slot.Release(owner);
     Check(slot.Active==null&&!slot.Faulted&&removes.Sum()==cancelAt+1,"all partial hooks detached exactly once");
    }
    {
     CasketHookSet set=null;int removes=0;
     set=new CasketHookSet((()=>{},()=>{removes++;Check(!set.TryDetach(()=>{}),"reentrant detach deferred");}));
     Check(set.TryAttach(()=>true)&&set.TryDetach(()=>{})&&removes==1,"removal is not duplicated");
    }
    // Native close has one expected observed generation advance. Same-target
    // replacement, unload, invalid context or exception must not clear the shop.
    foreach(int scenario in Enumerable.Range(0,7)){
     long generation=10;bool owned=scenario!=1;int talk=0,shop=0,disarm=0;bool threw=false,closed=false;
     try{
      closed=CasketOwnedClose.TryClose(()=>owned,()=>generation,()=>disarm++,()=>{
        talk++;generation++;
        if(scenario==2||scenario==3)generation++; // same NPC reopen or shop replaced by observer
        if(scenario==4)throw new Exception("native close failed");
      },()=>{
        if(scenario==5)generation++; // unload or context replacement during revalidation
        return scenario!=6;
      },()=>shop++);
     }catch(Exception){threw=true;}
     Check(closed==(scenario==0)&&shop==(scenario==0?1:0),"only unchanged owned generation clears shop");
     Check(talk==(scenario==1?0:1)&&disarm==talk,"disarm before exactly one talk close");
     Check(threw==(scenario==4),"native failure stops before shop close");
    }
    return checks;
   }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[CasketLifecycleFixture.Test]::Run()
Write-Output "CASKET_RANGE_CONTRACT_PASS dormant; exact pin, scoped predicate, native observers, paired unhook; lifecycle_checks=$n; native proof separate"
