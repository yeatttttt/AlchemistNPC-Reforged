# Deterministic contract fixture. Compiles the actual scoped loot registration method
# against small fake tML rules; the pinned tML compile is a separate verification.
$ErrorActionPreference = 'Stop'
$source = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../Items/AlchemistGlobalItem.cs')
$start = $source.IndexOf('        public override void ModifyItemLoot(Item item, ItemLoot itemLoot)')
$end = $source.IndexOf('        public override void VerticalWingSpeeds(', $start)
if($start -lt 0 -or $end -lt 0){ throw 'Loot method anchors missing' }
$section = $source.Substring($start, $end - $start)
$fixture = @"
using System;
using System.Collections.Generic;
using System.Linq;
namespace ExpertBagFixture {
    public class Item { public int type; }
    public static class ItemID { public static class Sets { public static bool[] BossBag = {false,true,true}; } }
    public class Condition {
        public static bool H, P, M;
        public static readonly Condition Hardmode = new Condition(() => H);
        public static readonly Condition DownedPlantera = new Condition(() => P);
        public static readonly Condition DownedMoonLord = new Condition(() => M);
        private Func<bool> test; public Condition(Func<bool> test) { this.test=test; }
        public bool IsMet() => test(); public Condition Description => this; public string Value => "progress";
    }
    public struct DropAttemptInfo { }
    public interface IItemDropRuleCondition {
        bool CanDrop(DropAttemptInfo info); bool CanShowItemDropInUI(); string GetConditionDescription();
    }
    public abstract class GlobalItem { public abstract void ModifyItemLoot(Item item, ItemLoot itemLoot); }
    public static class Equippable { public class TimeTwistBraclet {} public class SuspiciousLookingScythe {} public class HeartofYuiS {} }
    public static class Misc { public class StatsChecker {} }
    public static class Weapons { public class BanHammer {} }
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
        public int Id, Denominator; public Reward(int id,int denominator) { Id=id; Denominator=denominator; }
        public override void Open(int roll,List<int> drop) { if(roll%Denominator==0) { drop.Add(Id); Success(roll,drop); } }
    }
    public static class ItemDropRule {
        public static Rule NotScalingWithLuck(int id,int denominator=1) => new Reward(id,denominator);
    }
    public sealed class LeadingConditionRule : Rule {
        private readonly IItemDropRuleCondition cond;
        public LeadingConditionRule(IItemDropRuleCondition condition) { cond=condition; }
        public override void Open(int roll,List<int> drop) { if(cond.CanDrop(new DropAttemptInfo())) Success(roll,drop); }
    }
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
            return assertions;
        }
    }
}
"@
Add-Type -TypeDefinition $fixture -ErrorAction Stop
$count = [ExpertBagFixture.Check]::Run()
Write-Output "PASS $count deterministic expert bag rule fixture checks (no game or save load)"