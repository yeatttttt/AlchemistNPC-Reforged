# Deterministic contract: compile actual world NetSend/NetReceive methods against a
# small fake BitsByte/ModSystem; no Terraria process, network or save interaction.
$ErrorActionPreference='Stop'
$source=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../AlchemistNPCRebornWorld.cs')
$start=$source.IndexOf('        public override void NetSend(BinaryWriter writer)')
$end=$source.IndexOf('        public override void ModifyInterfaceLayers(', $start)
if($start -lt 0 -or $end -lt $start){throw 'World packet scope missing'}
$section=$source.Substring($start,$end-$start)
$send=[regex]::Matches($section,'(?m)^\s*(flags\d*)\[(\d+)\]\s*=\s*(\w+)\s*;')
$recv=[regex]::Matches($section,'(?m)^\s*(\w+)\s*=\s*(flags\d*)\[(\d+)\]\s*;')
if($send.Count -ne 80 -or $recv.Count -ne 80){throw 'Unexpected wire field count'}
$fields=@($send|ForEach-Object {$_.Groups[3].Value}|Sort-Object -Unique)
if($fields.Count -ne 80){throw 'Duplicate send field'}
$rows=foreach($m in $send){
    $block=$m.Groups[1].Value
    $bit=[int]$m.Groups[2].Value
    $field=$m.Groups[3].Value
    $byte=if($block -eq 'flags'){0}else{[int]($block.Substring(5))-1}
    if($byte -lt 0 -or $byte -gt 10 -or $bit -gt 7){throw 'Invalid bit coordinates'}
    $match=@($recv|Where-Object {$_.Groups[2].Value -eq $block -and [int]$_.Groups[3].Value -eq $bit})
    if($match.Count -ne 1 -or $match[0].Groups[1].Value -ne $field){throw "Non-bijective receive mapping for $field"}
    'new Row("'+$field+'",'+$byte+','+$bit+'),'
}
$decls=($fields|ForEach-Object {'public static bool '+$_+';'}) -join "`n"
$rowCode=$rows -join "`n"
$fixture=@"
using System;
using System.IO;
using System.Linq;
using System.Reflection;
namespace WorldFlagFixture {
    public struct BitsByte {
        byte value;
        public bool this[int bit] { get => (value & (1<<bit))!=0; set { if(value)this.value=(byte)(this.value|(1<<bit));else this.value=(byte)(this.value&~(1<<bit)); } }
        public static implicit operator byte(BitsByte bits)=>bits.value;
        public static implicit operator BitsByte(byte value)=>new BitsByte{value=value};
    }
    public abstract class ModSystem { public abstract void NetSend(BinaryWriter writer); public abstract void NetReceive(BinaryReader reader); }
    public sealed class ActualWorld : ModSystem {
$decls
$section
    }
    public static class Check {
        class Row { public string Name; public int Byte,Bit; public Row(string name,int b,int bit){Name=name;Byte=b;Bit=bit;} }
        static Row[] rows={
$rowCode
        };
        static int count; static FieldInfo[] fields=typeof(ActualWorld).GetFields(BindingFlags.Public|BindingFlags.Static);
        static void Assert(bool expected,string name){count++;if(!expected)throw new Exception(name);}
        static void Fill(bool state){foreach(var field in fields)field.SetValue(null,state);}
        static byte[] Send(ActualWorld world){using(var stream=new MemoryStream()){using(var writer=new BinaryWriter(stream)){world.NetSend(writer);writer.Flush();return stream.ToArray();}}}
        static void Receive(ActualWorld world,byte[] bytes){using(var stream=new MemoryStream(bytes)){using(var reader=new BinaryReader(stream)){world.NetReceive(reader);Assert(stream.Position==11,"exact packet consumption");}}}
        public static int Run(){
            var world=new ActualWorld(); Assert(rows.Length==80&&fields.Length==80,"exact fields");
            Assert(rows.Select(r=>r.Byte*8+r.Bit).Distinct().Count()==80,"unique wire coordinates");
            Assert(rows.Single(r=>r.Name=="foundDivingHelmet").Byte==9&&rows.Single(r=>r.Name=="foundDivingHelmet").Bit==3,"Diving Helmet stable bit");
            Assert(rows.Single(r=>r.Name=="foundPMirror").Byte==9&&rows.Single(r=>r.Name=="foundPMirror").Bit==4,"Pocket Mirror stable bit");
            foreach(var row in rows){
                Fill(false);fields.Single(f=>f.Name==row.Name).SetValue(null,true);
                var expected=new byte[11];expected[row.Byte]=(byte)(1<<row.Bit);
                Assert(Send(world).SequenceEqual(expected),"unchanged one-hot encoding");
                Fill(true);Receive(world,expected);
                foreach(var field in fields)Assert((bool)field.GetValue(null)==(field.Name==row.Name),"one-hot receive clears stale flags and sets correct field");
            }
            Fill(true);Receive(world,new byte[11]);Assert(fields.All(f=>!(bool)f.GetValue(null)),"empty packet clears all flags");
            Fill(false);var all=new byte[11];foreach(var row in rows)all[row.Byte]|=(byte)(1<<row.Bit);Receive(world,all);Assert(fields.All(f=>(bool)f.GetValue(null)),"all defined bits restored");
            Assert(Send(world).SequenceEqual(all),"reserved bits remain clear");return count;
        }
    }
}
"@
Add-Type -TypeDefinition $fixture -ErrorAction Stop
$count=[WorldFlagFixture.Check]::Run()
Write-Output "PASS $count deterministic world flag packet checks (no game or save load)"