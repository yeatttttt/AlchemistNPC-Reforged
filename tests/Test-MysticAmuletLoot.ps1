# Deterministic contract fixture compiling actual Bill bag methods with fake tML rules and optional mod API.
$ErrorActionPreference = 'Stop'
$source = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../Items/Misc/BillCipherBag.cs')
$start = $source.IndexOf('        public override void ModifyItemLoot(ItemLoot itemLoot)')
$end = $source.LastIndexOf('    }')
if($start -lt 0 -or $end -lt $start){throw 'Expected Bill loot scope missing'}
$section = $source.Substring($start,$end-$start)
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace MysticBagFixture {
    public class Player { public bool Grim; public bool HasBuff(int id) => id==1 && Grim; }
    public struct DropAttemptInfo { public Player player; }
    public interface IItemDropRuleCondition {
        bool CanDrop(DropAttemptInfo info); bool CanShowItemDropInUI(); string GetConditionDescription();
    }
    public static class Equippable { public class MysticAmulet {} }
    public static class Buffs { public class GrimReaper { public GrimReaper DisplayName=>this; public string Value=>"Grim Reaper"; } }
    public static class ItemID { public const int PlatinumCoin=99; }
    public class Item { public int Type; }
    public class Mod {
        public static object Result; public static bool Throws; public static int Calls;
        public Item FindItem(string name) {
            var names=new[]{"GoldenKnuckles","WrathOfTheCelestial","LaserCannon","GrapplingHookGunItem","IlluminatiGift","BillSoul"};
            int id=Array.IndexOf(names,name)+1; if(id==0) throw new Exception("Unexpected item"); return new Item{Type=id};
        }
        public object Call(string method,string mode) {
            Calls++; if(method!="GetDifficultyActive" || mode!="revengeance") throw new Exception("Unexpected API");
            if(Throws) throw new InvalidOperationException("Optional API unavailable"); return Result;
        }
    }
    public static class ModLoader {
        public static bool Available;
        public static bool TryGetMod(string name,out Mod mod) { mod=Available&&name=="CalamityMod" ? new Mod() : null; return mod!=null; }
    }
    public class ItemLoot { public List<Rule> Roots=new List<Rule>(); public void Add(Rule rule)=>Roots.Add(rule); }
    public abstract class ModItem { protected Mod Mod=new Mod(); public abstract void ModifyItemLoot(ItemLoot loot); }
    public abstract class Rule {
        public List<Rule> Children=new List<Rule>(); public void OnSuccess(Rule rule)=>Children.Add(rule);
        public abstract void Open(DropAttemptInfo info,int roll,List<int> drop);
        protected void Success(DropAttemptInfo info,int roll,List<int> drop) { foreach(var c in Children)c.Open(info,roll,drop); }
    }
    public sealed class Reward : Rule {
        public int Id,Denominator,Count; public Reward(int id,int denominator=1,int count=1){Id=id;Denominator=denominator;Count=count;}
        public override void Open(DropAttemptInfo info,int roll,List<int> drop){if(roll%Denominator==0){for(int i=0;i<Count;i++)drop.Add(Id);Success(info,roll,drop);}}
    }
    public static class ItemDropRule {
        public static Rule Common(int id,int chanceDenominator=1,int minimumDropped=1,int maximumDropped=1){if(minimumDropped!=maximumDropped)throw new Exception("Unexpected variable quantity");return new Reward(id,chanceDenominator,minimumDropped);}
        public static Rule NotScalingWithLuck(int id,int denominator=1)=>new Reward(id,denominator);
    }
    public sealed class LeadingConditionRule : Rule {
        private IItemDropRuleCondition cond; public LeadingConditionRule(IItemDropRuleCondition c){cond=c;}
        public override void Open(DropAttemptInfo info,int roll,List<int> drop){if(cond.CanDrop(info))Success(info,roll,drop);}
    }
    public sealed class ActualBag : ModItem {
        private static int ItemType<T>()=>typeof(T)==typeof(Equippable.MysticAmulet)?7:0;
        private static int BuffType<T>()=>typeof(T)==typeof(Buffs.GrimReaper)?1:0;
        private static T GetInstance<T>() where T:new()=>new T();
$section
    }
    public static class Check {
        private static int count; private static void Assert(bool expected,string name){count++;if(!expected)throw new Exception(name);}
        public static int Run(){
            var bag=new ActualBag();var rules=new ItemLoot();bag.ModifyItemLoot(rules);
            Assert(Mod.Calls==0&&rules.Roots.Count==9,"register without mod API or RNG");
            var cases=new[]{new object[]{false,false,true},new object[]{true,false,false},new object[]{true,false,true},new object[]{true,false,"true"},new object[]{true,false,null},new object[]{true,true,true},new object[]{false,true,true},new object[]{true,false,true},new object[]{false,false,false}};
            foreach(var c in cases){
                ModLoader.Available=(bool)c[0];Mod.Throws=(bool)c[1];Mod.Result=c[2];
                bool bonus=ModLoader.Available&&!Mod.Throws&&Mod.Result is bool&&(bool)Mod.Result;
                foreach(var player in new[]{new Player{Grim=false},new Player{Grim=true},null}){
                    for(int roll=0;roll<5;roll++){
                        int prior=Mod.Calls;var drop=new List<int>();foreach(var rule in rules.Roots)rule.Open(new DropAttemptInfo{player=player},roll,drop);
                        Assert(Mod.Calls-prior==(ModLoader.Available?1:0),"optional API evaluated at opening only");
                        int expected=(bonus?1:0)+(player!=null&&player.Grim&&roll==0?1:0);
                        Assert(drop.Count(i=>i==7)==expected,"independent amulet paths, exact opening player and live difficulty");
                        Assert(Enumerable.Range(1,6).All(id=>drop.Count(i=>i==id)==1)&&drop.Count(i=>i==99)==10,"other rewards survive absent/failed optional API");
                        Assert(drop.Count==16+expected,"no unexpected rewards");
                    }
                }
            }
            return count;
        }
    }
}
"@
Add-Type -TypeDefinition $fixture -ErrorAction Stop
$count=[MysticBagFixture.Check]::Run()
Write-Output "PASS $count deterministic Mystic Amulet conditional loot fixture checks (no game or save load)"