# Deterministic contract fixture. Compiles the actual scoped loot registration method
# against small fake tML rules; the pinned tML compile is a separate verification.
$ErrorActionPreference = 'Stop'
$source = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../Items/AlchemistGlobalItem.cs')
$start = $source.IndexOf('        public override void ModifyItemLoot(Item item, ItemLoot itemLoot)')
$end = $source.IndexOf('        public override void VerticalWingSpeeds(', $start)
if($start -lt 0 -or $end -lt 0){ throw 'Loot method anchors missing' }
$section = $source.Substring($start, $end - $start)
# Real custom bag registration and loot methods, not a mock of the production gate.
$customClasses=@()
foreach($name in @('BillCipherBag','KnucklesBag')){
    $custom=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot "../Items/Misc/$name.cs")
    $static=[regex]::Match($custom,'(?s)public override void SetStaticDefaults\(\)\s*\{[^{}]*\}')
    $lootStart=$custom.IndexOf('public override void ModifyItemLoot(ItemLoot itemLoot)')
    if(!$static.Success -or $lootStart -lt 0){throw "$name registration/loot methods missing"}
    $classEnd=$custom.LastIndexOf('}', $custom.LastIndexOf('}')-1)
    if($classEnd -le $lootStart){throw "$name loot scope missing"}
    $lootMethods=$custom.Substring($lootStart,$classEnd-$lootStart)
    $customClasses+="public sealed class Actual$name : ModItem { $($static.Value) $lootMethods }"
}
$fixture = @"
using System;
using System.Collections.Generic;
using System.Linq;
namespace ExpertBagFixture {
    public class Item { public int type; public int Type=>type; }
    public static class ItemID { public const int PlatinumCoin=999; public static class Sets { public static bool[] BossBag = {false,true,true,false,false}; public static bool[] PreHardmodeLikeBossBag = new bool[5]; } }
    public class Condition {
        public static bool H, P, M;
        public static readonly Condition Hardmode = new Condition(() => H);
        public static readonly Condition DownedPlantera = new Condition(() => P);
        public static readonly Condition DownedMoonLord = new Condition(() => M);
        private Func<bool> test; public Condition(Func<bool> test) { this.test=test; }
        public bool IsMet() => test(); public Condition Description => this; public string Value => "progress";
    }
    public class Player { public bool HasBuff(int id)=>false; } public struct DropAttemptInfo { public Player player; }
    public interface IItemDropRuleCondition {
        bool CanDrop(DropAttemptInfo info); bool CanShowItemDropInUI(); string GetConditionDescription();
    }
    public abstract class GlobalItem { public abstract void ModifyItemLoot(Item item, ItemLoot itemLoot); }
    public static class Equippable { public class TimeTwistBraclet {} public class SuspiciousLookingScythe {} public class HeartofYuiS {} public class MysticAmulet {} public class AutoinjectorMK2 {} }
    public static class Misc { public class StatsChecker {} }
    public static class Weapons { public class BanHammer {} public class EdgeOfChaos {} public class LastTantrum {} public class BreathOfTheVoid {} public class ChaosBomb {} public class UgandanTotem {} }
    public static class Armor {
        public class PinkGuyHead {} public class PinkGuyBody {} public class PinkGuyLegs {}
        public class BlackCatHead {} public class BlackCatBody {} public class BlackCatLegs {}
        public class Skyline222Hair {} public class Skyline222Body {} public class Skyline222Legs {}
        public class somebody0214Hood {} public class somebody0214Robe {}
        public class BloodMoonCirclet {} public class BloodMoonDress {} public class BloodMoonStockings {} public class StrangeTopHat {}
    }
    public static class ModContent {
        private static Dictionary<Type,int> ids = new Dictionary<Type,int>();
        public static int ItemType<T>() { if(!ids.ContainsKey(typeof(T))) ids.Add(typeof(T),ids.Count+1); return ids[typeof(T)]; }
    }
    public class ItemLoot { public List<Rule> Rules = new List<Rule>(); public void Add(Rule rule) => Rules.Add(rule); }
    public abstract class Rule {
        public List<Rule> Children = new List<Rule>();
        public void OnSuccess(Rule rule) => Children.Add(rule);
        public abstract void Open(int roll,List<int> drop);
        protected void Success(int roll,List<int> drop) { foreach(var c in Children) c.Open(roll,drop); }
    }
    public sealed class Reward : Rule {
        public int Id, Denominator, Count; public Reward(int id,int denominator,int count=1) { Id=id; Denominator=denominator; Count=count; }
        public override void Open(int roll,List<int> drop) { if(roll%Denominator==0) { for(int i=0;i<Count;i++)drop.Add(Id); Success(roll,drop); } }
    }
    public static class ItemDropRule {
        public static Rule NotScalingWithLuck(int id,int denominator=1) => new Reward(id,denominator);
        public static Rule Common(int id,int chanceDenominator=1,int minimumDropped=1,int maximumDropped=1) { if(minimumDropped!=maximumDropped)throw new Exception("Unexpected variable custom bag quantity");return new Reward(id,chanceDenominator,minimumDropped); }
    }
    public sealed class LeadingConditionRule : Rule {
        private readonly IItemDropRuleCondition cond;
        public LeadingConditionRule(IItemDropRuleCondition condition) { cond=condition; }
        public override void Open(int roll,List<int> drop) { if(cond.CanDrop(new DropAttemptInfo())) Success(roll,drop); }
    }
    public class Mod { public Item FindItem(string name){string[] names={"GoldenKnuckles","WrathOfTheCelestial","LaserCannon","GrapplingHookGunItem","IlluminatiGift","BillSoul"};int index=Array.IndexOf(names,name);if(index<0)throw new Exception("Unexpected custom reward");return new Item{type=900+index};}
        public object Call(string method,string mode)=>false; }
    public static class ModLoader { public static bool TryGetMod(string name,out Mod mod){mod=null;return false;} }
    public static class Buffs { public class GrimReaper { public GrimReaper DisplayName=>this;public string Value=>"Grim Reaper"; } }
    public abstract class ModItem { public int Type;protected Mod Mod=new Mod();public virtual void SetStaticDefaults(){} public abstract void ModifyItemLoot(ItemLoot loot);
        protected static int ItemType<T>()=>ModContent.ItemType<T>();protected static int BuffType<T>()=>1;protected static T GetInstance<T>() where T:new()=>new T(); }
    $($customClasses -join "`n")
    public sealed class ActualRegistration : GlobalItem {
        private static int ItemType<T>() => ModContent.ItemType<T>();
$section
    }
    public static class Check {
        private static int assertions;
        private static void Assert(bool expected,string name) { assertions++; if(!expected) throw new Exception(name); }
        private static int Id<T>() => ModContent.ItemType<T>();
        private static int[][] Groups = {
            new[]{Id<Equippable.TimeTwistBraclet>()}, new[]{Id<Equippable.SuspiciousLookingScythe>()},
            new[]{Id<Equippable.HeartofYuiS>()}, new[]{Id<Misc.StatsChecker>()}, new[]{Id<Weapons.BanHammer>()},
            new[]{Id<Armor.PinkGuyHead>(),Id<Armor.PinkGuyBody>(),Id<Armor.PinkGuyLegs>()},
            new[]{Id<Armor.BlackCatHead>(),Id<Armor.BlackCatBody>(),Id<Armor.BlackCatLegs>()},
            new[]{Id<Armor.Skyline222Hair>(),Id<Armor.Skyline222Body>(),Id<Armor.Skyline222Legs>()},
            new[]{Id<Armor.somebody0214Hood>(),Id<Armor.somebody0214Robe>()},
            new[]{Id<Armor.BloodMoonCirclet>(),Id<Armor.BloodMoonDress>(),Id<Armor.BloodMoonStockings>()},
            new[]{Id<Armor.StrangeTopHat>()}
        };
        private static int[] Denominators={150,150,150,150,200,150,150,150,150,250,300};
        private static bool Eligible(int i) => i==0 || (i==1 || i==3 ? Condition.H : i==10 ? Condition.M : Condition.P);
        public static int Run() {
            var registration=new ActualRegistration(); var empty=new ItemLoot(); registration.ModifyItemLoot(new Item{type=0},empty);
            Assert(empty.Rules.Count==0,"ordinary item has no boss loot");
            var bags=new[]{new ItemLoot(),new ItemLoot()};
            registration.ModifyItemLoot(new Item{type=1},bags[0]);
            Condition.H=Condition.P=Condition.M=true;
            registration.ModifyItemLoot(new Item{type=2},bags[1]);
            // Register in each world state, then exercise all flags combinations and return to first world.
            foreach(var bag in bags) {
                Assert(bag.Rules.Count==Groups.Length,"exact eleven independent reward rules");
                for(int state=0;state<=8;state++) {
                    Condition.H=(state&1)!=0; Condition.P=(state&2)!=0; Condition.M=(state&4)!=0;
                    for(int i=0;i<Groups.Length;i++) {
                        var root=bag.Rules[i]; var reward=root as Reward ?? root.Children.Single() as Reward;
                        Assert(reward!=null && reward.Denominator==Denominators[i],"exact denominator and non-luck reward");
                        Assert(reward.Id==Groups[i][0] && reward.Children.Count==Groups[i].Length-1,"exact primary/item group");
                        Assert(reward.Children.All(c=>c is Reward && ((Reward)c).Denominator==1),"guaranteed companions");
                        for(int roll=0;roll<Denominators[i];roll++) {
                            var actual=new List<int>(); root.Open(roll,actual);
                            var expected=Eligible(i)&&roll==0 ? Groups[i] : new int[0];
                            Assert(actual.SequenceEqual(expected),"exact per-opening items, all or none, live world state");
                        }
                    }
                }
            }
            // Legacy tML opened both custom bags through OpenVanillaBag("bossBag") before custom dispatch.
            // Actual flag methods must enable exactly the same 11 globals, once, without changing custom loot.
            var customBags=new ModItem[]{new ActualBillCipherBag{Type=3},new ActualKnucklesBag{Type=4}};
            foreach(var bag in customBags){
                var loot=new ItemLoot();bag.SetStaticDefaults();
                Assert(ItemID.Sets.BossBag[bag.Type]&&!ItemID.Sets.PreHardmodeLikeBossBag[bag.Type],"custom bag uses endgame native path");
                bag.ModifyItemLoot(loot);int fixedRoots=bag.Type==3?9:7;
                Assert(loot.Rules.Count==fixedRoots,"exact custom rule count before globals");
                int[] fixedIds=bag.Type==3?new[]{900,901,902,903,904,905}:new[]{Id<Weapons.EdgeOfChaos>(),Id<Weapons.LastTantrum>(),Id<Weapons.BreathOfTheVoid>(),Id<Weapons.ChaosBomb>(),Id<Weapons.UgandanTotem>(),Id<Equippable.AutoinjectorMK2>()};
                for(int i=0;i<fixedIds.Length;i++){var reward=loot.Rules[i] as Reward;Assert(reward!=null&&reward.Id==fixedIds[i]&&reward.Denominator==1&&reward.Count==1,"exact guaranteed custom item");}
                var coin=loot.Rules[fixedRoots-1] as Reward;Assert(coin!=null&&coin.Id==ItemID.PlatinumCoin&&coin.Denominator==1&&coin.Count==(bag.Type==3?10:25),"exact custom coin rule");
                if(bag.Type==3){var grim=loot.Rules[6].Children.Single() as Reward;var revenge=loot.Rules[7].Children.Single() as Reward;Assert(grim!=null&&revenge!=null&&grim.Id==Id<Equippable.MysticAmulet>()&&revenge.Id==grim.Id&&grim.Denominator==5&&revenge.Denominator==1,"two distinct existing conditional amulet roots");}
                var original=loot.Rules.ToArray();registration.ModifyItemLoot(new Item{type=bag.Type},loot);
                Assert(loot.Rules.Count==fixedRoots+Groups.Length&&loot.Rules.Take(fixedRoots).SequenceEqual(original),"all existing custom roots retained; exactly eleven globals appended");
                for(int i=0;i<Groups.Length;i++){
                    var root=loot.Rules[fixedRoots+i];var reward=root as Reward??root.Children.Single() as Reward;
                    Assert(reward!=null&&reward.Id==Groups[i][0]&&reward.Denominator==Denominators[i]&&reward.Count==1,"exact global roll identity and denominator on custom bag");
                    Assert(reward.Children.Select(c=>((Reward)c).Id).SequenceEqual(Groups[i].Skip(1)),"exact global reward companions");
                    Condition.H=Condition.P=Condition.M=true;var drops=new List<int>();root.Open(0,drops);Assert(drops.SequenceEqual(Groups[i]),"global reward once for successful roll");
                }
            }
            return assertions;
        }
    }
}
"@
Add-Type -TypeDefinition $fixture -ErrorAction Stop
$count = [ExpertBagFixture.Check]::Run()
Write-Output "PASS $count deterministic expert bag rule fixture checks (no game or save load)"