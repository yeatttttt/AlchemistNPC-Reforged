# Actual Thorium Combination buff class against a synthetic content registry; no game or foreign mod.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'Buffs/ThoriumComb.cs')
$start=$source.IndexOf('namespace AlchemistNPCReforged.Buffs')
if($start -lt 0){throw 'Thorium combination source missing'}
$actual=$source.Substring($start)
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace AlchemistNPCReforged.Buffs {
 public class Item { public int buffType; }
 public class ModItem { public Mod Mod; public Item Item; }
 public class Player { public bool[] buffImmune=new bool[128]; public List<int> Applied=new List<int>(); }
 public class ModBuff { public Mod Mod; public int Type; public virtual bool IsLoadingEnabled(Mod mod){return true;} public virtual void SetStaticDefaults(){} public virtual void Update(Player p, ref int index){if(!BuffLoader.Buffs.Values.All(b=>b.Type>=0&&b.Type<p.buffImmune.Length&&p.buffImmune[b.Type]))throw new Exception("All nine immunities must precede the first component Update");p.Applied.Add(Type);} }
 public static class Main { public static bool[] debuff=new bool[128]; }
 public static class BuffID { public static class Sets { public static bool[] NurseCannotRemoveDebuff=new bool[128]; } }
 public class Mod {
  public string Name="ThoriumMod";
  public Dictionary<string,ModItem> Items=new Dictionary<string,ModItem>();
  public bool TryFind<T>(string name,out T item) where T:class {
   ModItem value;
   if(typeof(T)==typeof(ModItem)&&Items.TryGetValue(name,out value)){item=value as T;return true;}
   // Simulate the only two old names still present in the pinned installed version.
   if(typeof(T)==typeof(ModBuff)&&(name=="BloodRush"||name=="HydrationBuff")){
    item=BuffLoader.GetBuff(name=="BloodRush"?41:48) as T;return item!=null;
   }
   item=null;return false;
  }
 }
 public static class ModLoader {
  public static Mod Current;
  public static bool TryGetMod(string n,out Mod m){m=Current;return n=="ThoriumMod"&&m!=null;}
  public static Mod GetMod(string n){return Current;}
 }
 public static class BuffLoader {
  public static Dictionary<int,ModBuff> Buffs=new Dictionary<int,ModBuff>();
  public static ModBuff GetBuff(int t){ModBuff b;return Buffs.TryGetValue(t,out b)?b:null;}
 }
 public static class Test {
  static readonly string[] Names={"AssassinPotion","BloodPotion","FrenzyPotion","GlowingPotion","HolyPotion","CreativityPotion","EarwormPotion","InspirationReachPotion","HydrationPotion"};
  static Mod Fresh(int offset=40){
   var m=new Mod();BuffLoader.Buffs.Clear();
   for(int i=0;i<Names.Length;i++){var b=new ModBuff{Mod=m,Type=offset+i};BuffLoader.Buffs[b.Type]=b;m.Items[Names[i]]=new ModItem{Mod=m,Item=new Item{buffType=b.Type}};}
   ModLoader.Current=m;return m;
  }
  static void Assert(bool v,string label){if(!v)throw new Exception(label);}
  static void Apply(ThoriumComb c, bool expected,int offset=40,int size=128){
   var p=new Player{buffImmune=new bool[size]};int ix=5;c.Update(p,ref ix);
   var ids=expected?Enumerable.Range(offset,9).ToArray():new int[0];
   Assert(p.Applied.SequenceEqual(ids),"Wrong effects/order");
   Assert(p.buffImmune.Select((v,i)=>new{v,i}).Where(x=>x.v).Select(x=>x.i).SequenceEqual(ids),"Wrong immunity/partial writes");
   Assert(ix==5,"Unexpected buff index mutation");
  }
  public static string Run(){
   int cases=0;
   Fresh();var combo=new ThoriumComb();Apply(combo,true);cases++;
   Apply(combo,true);cases++;
   Fresh(60);Apply(combo,true,60);cases++; // new mod instance
   ModLoader.Current=null;Apply(combo,false);cases++;
   for(int i=0;i<Names.Length;i++) for(int defect=0;defect<8;defect++){
    var m=Fresh();var item=m.Items[Names[i]];int type=item.Item.buffType;
    switch(defect){
     case 0:m.Items.Remove(Names[i]);break;
     case 1:m.Items[Names[i]]=null;break;
     case 2:item.Mod=new Mod();break;
     case 3:item.Item=null;break;
     case 4:item.Item.buffType=0;break;
     case 5:BuffLoader.Buffs.Remove(type);break;
     case 6:BuffLoader.Buffs[type].Mod=new Mod();break;
     case 7:BuffLoader.Buffs[type].Type=120;break;
    }
    Apply(new ThoriumComb(),false);cases++;
   }
   for(int i=1;i<Names.Length;i++){var m=Fresh();m.Items[Names[i]].Item.buffType=40;Apply(new ThoriumComb(),false);cases++;}
   Fresh();Apply(new ThoriumComb(),false,40,48);cases++; // last component out of player bounds
   var wrong=Fresh();wrong.Name="Other";Apply(new ThoriumComb(),false);cases++;
   return "cases="+cases;
  }
 }
}
$actual
"@
Add-Type -TypeDefinition $fixture
Write-Output ("THORIUM_COMBINATION_BUFFS_PASS "+[AlchemistNPCReforged.Buffs.Test]::Run()+"; extracted real class; synthetic registry; no native compatibility claim")
