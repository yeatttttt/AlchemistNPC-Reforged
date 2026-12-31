# Dormant proposal fixture only: no tModLoader runtime adapter, game state, saves or network.
# The public HandlePacket(BinaryReader, whoAmI) API does NOT expose the authoritative frame
# length. This fixture requires an EXACT bounded payload and connection provenance from a
# future verified adapter; do not pass BaseStream.Length or a self-declared wire length.
$ErrorActionPreference='Stop'
$fixture=@"
using System;
using System.Buffers.Binary;
namespace SnatcherSessionFixture {
    enum Kind : byte { Baseline=0x71, Update=0x72 }
    enum ReceiveMode { SinglePlayer, Server, Client }
    readonly struct Route {
        public readonly ReceiveMode Mode; public readonly bool FromConnectedServer;
        public readonly int Owner; public readonly ulong Connection;
        public Route(ReceiveMode mode,bool fromConnectedServer,int owner,ulong connection){Mode=mode;FromConnectedServer=fromConnectedServer;Owner=owner;Connection=connection;}
    }
    readonly struct Frame {
        public readonly Kind Kind; public readonly int Owner; public readonly ulong Epoch, Serial; public readonly int Count;
        public Frame(Kind kind,int owner,ulong epoch,ulong serial,int count){Kind=kind;Owner=owner;Epoch=epoch;Serial=serial;Count=count;}
    }
    static class Wire {
        public const int Size=23;
        public static bool TryParse(ReadOnlySpan<byte> exactFrame,out Frame frame){
            frame=default;
            if(exactFrame.Length!=Size || exactFrame[1]!=1 || exactFrame[2]>=255)return false;
            var kind=(Kind)exactFrame[0];
            if(kind!=Kind.Baseline&&kind!=Kind.Update)return false;
            ulong epoch=BinaryPrimitives.ReadUInt64LittleEndian(exactFrame.Slice(3,8));
            ulong serial=BinaryPrimitives.ReadUInt64LittleEndian(exactFrame.Slice(11,8));
            int count=BinaryPrimitives.ReadInt32LittleEndian(exactFrame.Slice(19,4));
            if(epoch==0||count<0)return false;
            if(kind==Kind.Baseline?(serial!=0||count!=0):(serial==0||count==0||serial!=(ulong)count))return false;
            frame=new Frame(kind,exactFrame[2],epoch,serial,count);return true;
        }
        // Synthetic encoding only; no socket, real packet handler or runtime send API.
        public static byte[] Encode(Frame frame){
            var bytes=new byte[Size];bytes[0]=(byte)frame.Kind;bytes[1]=1;bytes[2]=(byte)frame.Owner;
            BinaryPrimitives.WriteUInt64LittleEndian(bytes.AsSpan(3,8),frame.Epoch);
            BinaryPrimitives.WriteUInt64LittleEndian(bytes.AsSpan(11,8),frame.Serial);
            BinaryPrimitives.WriteInt32LittleEndian(bytes.AsSpan(19,4),frame.Count);return bytes;
        }
    }
    // New instance per proven connection. This count is NOT the persistent character/SP count.
    sealed class ClientSession {
        readonly int owner; readonly ulong connection;
        public ulong Epoch{get;private set;} public ulong Serial{get;private set;} public int Count{get;private set;}
        public bool Active{get;private set;}=true;
        public ClientSession(int owner,ulong connection){if(owner<0||owner>=255||connection==0)throw new ArgumentException();this.owner=owner;this.connection=connection;}
        public void Close(){Active=false;Epoch=Serial=0;Count=0;}
        public bool Apply(Route route,ReadOnlySpan<byte> exactFrame){
            if(!Active||route.Mode!=ReceiveMode.Client||!route.FromConnectedServer||route.Owner!=owner||route.Connection!=connection)return false;
            if(!Wire.TryParse(exactFrame,out var frame)||frame.Owner!=owner)return false;
            if(frame.Kind==Kind.Baseline){if(Epoch!=0)return false;Epoch=frame.Epoch;return true;}
            if(Epoch==0||frame.Epoch!=Epoch||Count==int.MaxValue||frame.Count!=Count+1||frame.Serial!=Serial+1)return false;
            Count=frame.Count;Serial=frame.Serial;return true;
        }
    }
    static class ServerSessionCount {
        // The adapter must independently prove legitimate eligible kill credit on the server.
        public static bool TryAdvance(int current,bool authoritativeEligibleKill,out int next){next=current;if(!authoritativeEligibleKill||current<0||current==int.MaxValue)return false;next=current+1;return true;}
    }
    public static class Check {
        static int assertions;
        static void Assert(bool expected,string name){assertions++;if(!expected)throw new Exception(name);}
        static byte[] Packet(Kind kind,int owner,ulong epoch,ulong serial,int count)=>Wire.Encode(new Frame(kind,owner,epoch,serial,count));
        public static int Run(){
            var route=new Route(ReceiveMode.Client,true,7,10);var session=new ClientSession(7,10);
            byte[] baseline=Packet(Kind.Baseline,7,42,0,0), first=Packet(Kind.Update,7,42,1,1);
            Assert(!session.Apply(route,first),"update before baseline refused");
            for(int len=0;len<Wire.Size;len++)Assert(!session.Apply(route,baseline.AsSpan(0,len)),"truncated exact frame rejected");
            for(int extra=1;extra<=32;extra++){var bytes=new byte[Wire.Size+extra];baseline.CopyTo(bytes,0);Assert(!session.Apply(route,bytes),"trailing/shared stream bytes rejected");}
            foreach(var badRoute in new[]{new Route(ReceiveMode.Server,true,7,10),new Route(ReceiveMode.SinglePlayer,true,7,10),new Route(ReceiveMode.Client,false,7,10),new Route(ReceiveMode.Client,true,8,10),new Route(ReceiveMode.Client,true,7,11)})Assert(!session.Apply(badRoute,baseline),"wrong transport route rejected");
            foreach(var bad in new[]{Packet((Kind)0,7,42,0,0),Packet(Kind.Baseline,255,42,0,0),Packet(Kind.Baseline,8,42,0,0),Packet(Kind.Baseline,7,0,0,0),Packet(Kind.Baseline,7,42,1,0),Packet(Kind.Baseline,7,42,0,1),Packet(Kind.Baseline,7,42,0,-1)})Assert(!session.Apply(route,bad),"malformed baseline rejected");
            var wrongVersion=(byte[])baseline.Clone();wrongVersion[1]=2;Assert(!session.Apply(route,wrongVersion),"unknown version rejected");
            Assert(session.Epoch==0&&session.Serial==0&&session.Count==0,"all refusals leave state untouched");
            Assert(session.Apply(route,baseline)&&session.Epoch==42&&session.Count==0,"explicit zero session baseline");
            Assert(!session.Apply(route,baseline)&&!session.Apply(route,Packet(Kind.Baseline,7,43,0,0)),"duplicate or replacement baseline refused");
            foreach(var bad in new[]{Packet(Kind.Update,7,43,1,1),Packet(Kind.Update,8,42,1,1),Packet(Kind.Update,7,42,2,2),Packet(Kind.Update,7,42,1,2),Packet(Kind.Update,7,42,1,0),Packet(Kind.Update,7,42,0,1),Packet(Kind.Update,7,42,1,-1),Packet(Kind.Update,7,42,ulong.MaxValue,1),Packet(Kind.Update,7,42,(ulong)int.MaxValue,int.MaxValue)})Assert(!session.Apply(route,bad),"wrong owner/epoch/serial/count/gap rejected");
            Assert(session.Count==0&&session.Serial==0,"bad updates do not advance");
            for(int i=1;i<=200;i++){
                var update=Packet(Kind.Update,7,42,(ulong)i,i);
                Assert(session.Apply(route,update)&&session.Count==i&&session.Serial==(ulong)i,"ordered single credit");
                Assert(!session.Apply(route,update)&&session.Count==i,"duplicate no credit");
            }
            Assert(!session.Apply(route,first),"old serial rejected");
            session.Close();Assert(!session.Apply(route,baseline)&&session.Count==0&&session.Epoch==0,"closed session inert");
            var replacement=new ClientSession(7,11);var current=new Route(ReceiveMode.Client,true,7,11);
            Assert(!replacement.Apply(route,baseline),"old connection may not seed new session");
            Assert(replacement.Apply(current,Packet(Kind.Baseline,7,99,0,0)),"fresh session starts zero");
            Assert(!replacement.Apply(current,first)&&replacement.Count==0,"old epoch cannot update new session");
            Assert(ServerSessionCount.TryAdvance(0,true,out int n)&&n==1,"one authorized kill");
            Assert(!ServerSessionCount.TryAdvance(5,false,out n)&&n==5,"unproven kill no counter change");
            Assert(!ServerSessionCount.TryAdvance(-1,true,out n)&&n==-1,"invalid state refused");
            Assert(ServerSessionCount.TryAdvance(int.MaxValue-1,true,out n)&&n==int.MaxValue,"saturating boundary");
            Assert(!ServerSessionCount.TryAdvance(int.MaxValue,true,out n)&&n==int.MaxValue,"no wrap or duplicate at saturation");
            return assertions;
        }
    }
}
"@
Add-Type -TypeDefinition $fixture -ErrorAction Stop
$count=[SnatcherSessionFixture.Check]::Run()
Write-Output "PASS $count dormant Snatcher session packet fixture checks (no actual framing, transport, or persistent state)"