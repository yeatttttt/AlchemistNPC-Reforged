using System;
using System.Linq;
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Security.Cryptography;
using System.Threading;
using Mono.Cecil;
using Mono.Cecil.Cil;
using MonoMod.Cil;
using Terraria;
using Terraria.ID;
using Terraria.ModLoader;

namespace AlchemistNPCRebornAgain.Interface
{
    // Inactive, explicitly acquired proof for one native Casket session. No item or UI hook
    // calls TryAcquire. Pin the exact native method and patch only the range predicate.
    internal sealed class DimensionalCasketRangeProof : IDisposable
    {
        private const int ShopSlot = 1;
        private const string PinnedUpdateIL = "857BA43773B53D977131EE105B7B08AA6764A775D048BD9DBF0E7E97E969864E";
        private const string PinnedShopIndexIL = "5C98E38689EAABE997D2007AEB973F9A390520590B4DC268F3C983E3F40764B3";
        private static readonly CasketLeaseSlot<DimensionalCasketRangeProof> leaseSlot = new();
        private readonly DimensionalCasketShopSession session;
        private readonly Player player;
        private readonly int npcIndex;
        private readonly NPC npc;
        private readonly Chest chest;
        private readonly int npcType;
        private readonly CasketHookSet hooks;
        private readonly CasketOpeningObservation opening = new();
        private readonly string openingShopName;
        private readonly Func<bool> openingAdmission;
        private Action<int> observedShopIndex;
        private volatile bool patternApplied, armed, revoked, disposed;
        private int disposeStarted, cancelling, cleanupQueued;
        private long generation;

        internal static bool IsAttached => leaseSlot.Active != null;
        internal static bool CanBegin => Terraria.Program.IsMainThread && !leaseSlot.Faulted && leaseSlot.Active == null;
        private bool Admitted => armed && !revoked && !disposed && patternApplied && !leaseSlot.Faulted && ReferenceEquals(leaseSlot.Active, this);
        internal bool IsOwned => CasketThreadAdmission.Check(() => Terraria.Program.IsMainThread,
            () => Admitted, () =>
            ReferenceEquals(leaseSlot.Active, this) && session.IsValid() && player == Main.LocalPlayer &&
            player.chest == -1 && player.talkNPC == npcIndex && Main.npc != null &&
            npcIndex >= 0 && npcIndex < Main.npc.Length && ReferenceEquals(Main.npc[npcIndex], npc) &&
            npc.active && npc.friendly && npc.townNPC && npc.whoAmI == npcIndex &&
            npc.type == npcType && CurrentChest() == chest);

        private static Chest CurrentChest() =>
            Main.instance != null && Main.instance.shop != null && Main.instance.shop.Length > ShopSlot
                ? Main.instance.shop[ShopSlot] : null;

        private DimensionalCasketRangeProof(DimensionalCasketShopSession session, Player player, int index, string shopName, Func<bool> admission)
        {
            this.session = session;
            this.player = player;
            npcIndex = index;
            openingShopName = shopName;
            openingAdmission = admission;
            npc = Main.npc[npcIndex];
            npcType = npc.type;
            chest = CurrentChest();
            hooks = new CasketHookSet(
                (() => {
                    IL_Player.Update += Inject;
                    if (!patternApplied)
                        throw new InvalidOperationException("Native range predicate absent or ambiguous");
                }, () => IL_Player.Update -= Inject),
                (() => On_Player.SetTalkNPC += ObserveTalk, () => On_Player.SetTalkNPC -= ObserveTalk),
                (() => On_Main.SetNPCShopIndex += ObserveShopIndex, () => On_Main.SetNPCShopIndex -= ObserveShopIndex),
                (() => On_Chest.SetupShop_string_NPC += ObserveNamedShop, () => On_Chest.SetupShop_string_NPC -= ObserveNamedShop),
                (() => On_Chest.SetupShop_int += ObserveNumericShop, () => On_Chest.SetupShop_int -= ObserveNumericShop));
        }

        internal static bool TryAcquire(DimensionalCasketShopSession session, Player player,
            out DimensionalCasketRangeProof proof, out string reason)
        {
            proof = null;
            reason = "invalid or overlapping session";
            if (!Terraria.Program.IsMainThread || leaseSlot.Active != null || leaseSlot.Faulted ||
                session == null || player == null ||
                Main.dedServ || Main.gameMenu || Main.netMode != NetmodeID.SinglePlayer ||
                player != Main.LocalPlayer || !session.IsValid() || player.chest != -1 ||
                CurrentChest() == null)
                return false;

            return TryStart(session, player, player.talkNPC, null, null, out proof, out reason);
        }

        // Register all observers before the first native write. Range stays disarmed.
        internal static bool TryOpenOwned(DimensionalCasketShopSession session, Player player, Item item,
            int itemSlot, int npcIndex, NPC npc, int npcType, string fullShopName, Func<bool> admission,
            out DimensionalCasketRangeProof proof, out string reason, Func<bool> exactTarget = null)
        {
            proof = null; reason = "invalid or overlapping opening";
            if (!CanBegin || session == null || admission == null || !admission() || !session.BindForOpening(player, item, itemSlot, npcIndex, npc, npcType, fullShopName, exactTarget))
                return false;
            bool success = TryStart(session, player, npcIndex, fullShopName, admission, out proof, out reason);
            if (!success) session.Abandon();
            return success;
        }

        private static bool TryStart(DimensionalCasketShopSession session, Player player, int npcIndex,
            string shopName, Func<bool> admission, out DimensionalCasketRangeProof proof, out string reason)
        {
            proof = null; reason = "invalid or overlapping session";
            if (!CanBegin || CurrentChest() == null) return false;
            MethodInfo setter;
            try
            {
                setter = typeof(Main).GetMethod(nameof(Main.SetNPCShopIndex), new[] { typeof(int) });
                byte[] setterIL = setter?.GetMethodBody()?.GetILAsByteArray();
                if (setter == null || !setter.IsStatic || setter.ReturnType != typeof(void) ||
                    setterIL == null || Convert.ToHexString(SHA256.HashData(setterIL)) != PinnedShopIndexIL)
                {
                    reason = "native shop-index wrapper IL pin mismatch";
                    return false;
                }
                var method = typeof(Player).GetMethod(nameof(Player.Update), new[] { typeof(int) });
                byte[] original = method?.GetMethodBody()?.GetILAsByteArray();
                if (original == null || Convert.ToHexString(SHA256.HashData(original)) != PinnedUpdateIL)
                {
                    reason = "native Player.Update IL pin mismatch";
                    return false;
                }
            }
            catch (Exception)
            {
                reason = "unable to verify native Player.Update IL";
                return false;
            }

            var candidate = new DimensionalCasketRangeProof(session, player, npcIndex, shopName, admission);
            // Reserve before the very first external subscription. A reentrant acquire
            // during IL manipulation or a concurrent unload cannot overlap this lease.
            if (!leaseSlot.TryReserve(candidate))
                return false;

            bool success = false;
            try
            {
                if (candidate.hooks.TryAttach(candidate.CanContinueRegistration) &&
                    candidate.patternApplied && candidate.CanContinueRegistration())
                {
                    // Direct calls to this tiny native wrapper were JIT-inlined:
                    // the registered observer saw zero events despite index readback.
                    // Bind the callable entry only after detour installation.
                    candidate.observedShopIndex = setter.CreateDelegate<Action<int>>();
                    if (shopName == null || candidate.TryOpenObserved())
                    {
                        candidate.armed = true;
                        success = candidate.IsOwned;
                    }
                }
                reason = success ? "attached to exact native range predicate" :
                    "ownership changed during hook registration";
            }
            catch (Exception)
            {
                reason = candidate.patternApplied ? "native hook registration failed" :
                    "native range predicate absent or ambiguous";
            }
            finally
            {
                if (!success || candidate.disposed)
                {
                    candidate.disposed = true;
                    if (Volatile.Read(ref candidate.disposeStarted) != 0)
                        candidate.AbandonAndDetachOnMainThread();
                    else candidate.DetachOnly();
                }
            }

            // Unload can have requested disposal while an event add was in flight.
            if (!success || candidate.disposed || !candidate.IsOwned)
            {
                if (success) reason = "ownership lost before returning lease";
                candidate.disposed = true;
                if (Volatile.Read(ref candidate.disposeStarted) != 0)
                    candidate.AbandonAndDetachOnMainThread();
                else candidate.DetachOnly();
                return false;
            }
            proof = candidate;
            return true;
        }

        private bool CanContinueRegistration() => Terraria.Program.IsMainThread &&
            !disposed && !revoked && !leaseSlot.Faulted && ReferenceEquals(leaseSlot.Active, this);

        private bool OpeningContext(bool talkSet, bool shopSet) =>
            CanContinueRegistration() && patternApplied && openingAdmission != null && openingAdmission() &&
            session.OpeningContext(talkSet, shopSet) &&
            CurrentChest() == chest && Main.npc != null && npcIndex >= 0 && npcIndex < Main.npc.Length &&
            ReferenceEquals(Main.npc[npcIndex], npc);

        private bool TryOpenObserved()
        {
            // Expected observations are consumed once; nested same-vendor
            // calls are extra observations and revoke the opening generation.
            if (!opening.TryStep(1, () => OpeningContext(false, false), () => player.SetTalkNPC(npcIndex, false),
                    () => OpeningContext(true, false), () => Interlocked.Read(ref generation)) ||
                !opening.TryStep(2, () => OpeningContext(true, false), () => CasketObservedNativeCall.Invoke(observedShopIndex, ShopSlot),
                    () => OpeningContext(true, true), () => Interlocked.Read(ref generation)) ||
                !opening.TryStep(3, () => OpeningContext(true, true), () => chest.SetupShop(openingShopName, npc),
                    () => OpeningContext(true, true), () => Interlocked.Read(ref generation)))
                return false;
            if (!OpeningContext(true, true)) return false;
            Main.playerInventory = true; Main.stackSplit = 9999; Main.npcChatText = "";
            return OpeningContext(true, true);
        }

        private void ObserveNative(int expected)
        {
            if (!ReferenceEquals(leaseSlot.Active, this)) return;
            if (!Terraria.Program.IsMainThread || !opening.Consume(expected))
                revoked = true;
            Interlocked.Increment(ref generation);
        }

        private void ObserveMutation()
        {
            // Observe throughout registration, live ownership, cancellation and detach.
            // Any native context mutation invalidates this generation, even while disarmed.
            if (ReferenceEquals(leaseSlot.Active, this))
            {
                revoked = true;
                Interlocked.Increment(ref generation);
            }
        }

        private bool PermitRange(bool intersects, Player current)
        {
            // Existing true is never changed. Only the exact owned local session gets a
            // different range result; native chest, NPC activity and tile-anchor checks
            // immediately following this predicate still execute.
            return intersects || (ReferenceEquals(current, player) && IsOwned);
        }

        private void ObserveTalk(On_Player.orig_SetTalkNPC orig, Player self, int index, bool fromNet)
        {
            if (ReferenceEquals(self, player))
                ObserveNative(index == npcIndex && !fromNet ? 1 : 0);
            orig(self, index, fromNet);
        }

        private void ObserveShopIndex(On_Main.orig_SetNPCShopIndex orig, int index)
        {
            ObserveNative(index == ShopSlot ? 2 : 0);
            orig(index);
        }

        private void ObserveNamedShop(On_Chest.orig_SetupShop_string_NPC orig, Chest self, string shopName, NPC vendor)
        {
            if (ReferenceEquals(self, chest))
                ObserveNative(ReferenceEquals(vendor, npc) && string.Equals(shopName, openingShopName, StringComparison.Ordinal) ? 3 : 0);
            orig(self, shopName, vendor);
        }

        private void ObserveNumericShop(On_Chest.orig_SetupShop_int orig, Chest self, int index)
        {
            if (ReferenceEquals(self, chest)) ObserveNative(0);
            orig(self, index);
        }

        private static bool HasCode(Instruction instruction, Code code) => instruction.OpCode.Code == code;
        private static bool Call(Instruction instruction, string type, string name, int parameters) =>
            (HasCode(instruction, Code.Call) || HasCode(instruction, Code.Callvirt)) &&
            instruction.Operand is MethodReference method &&
            method.DeclaringType.FullName == type && method.Name == name && method.Parameters.Count == parameters;
        private static bool Field(Instruction instruction, Code code, string type, string name) =>
            HasCode(instruction, code) && instruction.Operand is FieldReference field &&
            field.DeclaringType.FullName == type && field.Name == name;
        private static bool BranchFalse(Instruction instruction) =>
            HasCode(instruction, Code.Brfalse) || HasCode(instruction, Code.Brfalse_S);
        private static bool BranchNotEqual(Instruction instruction) =>
            HasCode(instruction, Code.Bne_Un) || HasCode(instruction, Code.Bne_Un_S);
        private static Instruction Destination(Instruction instruction) =>
            instruction.Operand is ILLabel label ? label.Target : instruction.Operand as Instruction;

        private void Inject(ILContext context)
        {
            patternApplied = false;
            var il = context.Body.Instructions.ToArray();
            int candidate = -1;
            for (int i = 0; i + 16 < il.Length; i++)
            {
                if (!Call(il[i], "Microsoft.Xna.Framework.Rectangle", "Intersects", 1) ||
                    !BranchFalse(il[i + 1]) || !HasCode(il[i + 2], Code.Ldarg_0) ||
                    !Field(il[i + 3], Code.Ldfld, "Terraria.Player", "chest") ||
                    !HasCode(il[i + 4], Code.Ldc_I4_M1) || !BranchNotEqual(il[i + 5]) ||
                    !Field(il[i + 6], Code.Ldsfld, "Terraria.Main", "npc") ||
                    !HasCode(il[i + 7], Code.Ldarg_0) ||
                    !Call(il[i + 8], "Terraria.Player", "get_talkNPC", 0) ||
                    !HasCode(il[i + 9], Code.Ldelem_Ref) ||
                    !Field(il[i + 10], Code.Ldfld, "Terraria.Entity", "active") ||
                    !BranchFalse(il[i + 11]) || !HasCode(il[i + 12], Code.Ldarg_0) ||
                    !Field(il[i + 13], Code.Ldflda, "Terraria.Player", "tileEntityAnchor") ||
                    !Call(il[i + 14], "Terraria.DataStructures.PlayerInteractionAnchor", "get_InUse", 0) ||
                    !BranchFalse(il[i + 15]))
                    continue;

                Instruction close = Destination(il[i + 1]);
                if (!ReferenceEquals(close, il[i + 16]) ||
                    !ReferenceEquals(close, Destination(il[i + 5])) ||
                    !ReferenceEquals(close, Destination(il[i + 11])))
                    continue;
                int skip = Array.IndexOf(il, Destination(il[i + 15]));
                if (skip <= i + 16 || skip > i + 50)
                    continue;
                int closeCalls = 0;
                for (int j = i + 19; j + 4 < skip; j++)
                {
                    if (Call(il[j], "Terraria.Player", "SetTalkNPC", 2) &&
                        HasCode(il[j - 3], Code.Ldarg_0) &&
                        HasCode(il[j - 2], Code.Ldc_I4_M1) &&
                        HasCode(il[j - 1], Code.Ldc_I4_0) &&
                        HasCode(il[j + 1], Code.Ldc_I4_0) &&
                        Field(il[j + 2], Code.Stsfld, "Terraria.Main", "npcChatCornerItem") &&
                        HasCode(il[j + 3], Code.Ldstr) &&
                        Field(il[j + 4], Code.Stsfld, "Terraria.Main", "npcChatText"))
                        closeCalls++;
                }
                if (closeCalls != 1)
                    continue;
                if (candidate >= 0)
                    return; // Ambiguous IL must remain completely untouched.
                candidate = i;
            }
            if (candidate < 0)
                return;
            var cursor = new ILCursor(context) { Index = candidate + 1 };
            cursor.Emit(OpCodes.Ldarg_0);
            cursor.EmitDelegate<Func<bool, Player, bool>>(PermitRange);
            patternApplied = true;
        }

        internal bool ValidateOrRelease()
        {
            if (IsOwned) return true;
            Dispose();
            return false;
        }

        private bool DetachOnly()
        {
            armed = false;
            revoked = true;
            if (!Terraria.Program.IsMainThread || Volatile.Read(ref cancelling) != 0)
                return false;
            // Do not release the reserved slot until every possibly-attached hook has
            // actually been removed. Failed flags remain retryable and the slot faults.
            bool detached = hooks.TryDetach(leaseSlot.MarkFault);
            if (detached)
            {
                patternApplied = false;
                leaseSlot.Release(this);
            }
            return detached;
        }

        private bool CanCloseShopAfterTalk() =>
            Terraria.Program.IsMainThread && !disposed && !leaseSlot.Faulted && !Main.dedServ && !Main.gameMenu &&
            Main.netMode == NetmodeID.SinglePlayer && player == Main.LocalPlayer &&
            session.BoundIdentity && player.talkNPC < 0 && player.sign < 0 && Main.npcShop == ShopSlot &&
            !Main.InReforgeMenu && !Main.hairWindow &&
            ReferenceEquals(leaseSlot.Active, this) && CurrentChest() == chest &&
            Main.npc != null && npcIndex >= 0 && npcIndex < Main.npc.Length &&
            ReferenceEquals(Main.npc[npcIndex], npc) && npc.active &&
            npc.whoAmI == npcIndex && npc.type == npcType;

        public void Dispose()
        {
            if (!Terraria.Program.IsMainThread)
            {
                RequestAbandon();
                return;
            }
            if (Interlocked.CompareExchange(ref disposeStarted, 1, 0) != 0)
            {
                // In-flight cancellation retains observers; a reentrant dispose revokes
                // its generation and defers removal until the first call finishes.
                if (Volatile.Read(ref cancelling) != 0)
                {
                    ObserveMutation();
                    return;
                }
                AbandonAndDetachOnMainThread(); // retry any disarmed residue
                return;
            }

            Volatile.Write(ref cancelling, 1);
            try
            {
                if (Terraria.Program.IsMainThread)
                {
                    CasketOwnedClose.TryClose(
                        () => IsOwned, () => Interlocked.Read(ref generation),
                        () => armed = false,
                        () => player.SetTalkNPC(-1, false),
                        CanCloseShopAfterTalk,
                        () => CasketObservedNativeCall.Invoke(observedShopIndex, 0));
                }
            }
            catch (Exception)
            {
                // No subsequent native write after a failed close operation.
                ObserveMutation();
            }
            finally
            {
                disposed = true;
                session.Abandon();
                Volatile.Write(ref cancelling, 0);
                DetachOnly();
            }
        }

        // Off-thread callers revoke atomically, never touch engine/UI/session objects.
        // The native main-thread queue is non-blocking (unload may itself be waiting
        // for the main thread). Scheduling failure leaves a disarmed reserved residue.
        private void RequestAbandon()
        {
            Interlocked.Exchange(ref disposeStarted, 1);
            disposed = true;
            ObserveMutation();
            if (Terraria.Program.IsMainThread)
            {
                AbandonAndDetachOnMainThread();
                return;
            }
            if (Interlocked.CompareExchange(ref cleanupQueued, 1, 0) != 0) return;
            try
            {
                Main.QueueMainThreadAction(() =>
                {
                    Volatile.Write(ref cleanupQueued, 0);
                    AbandonAndDetachOnMainThread();
                });
            }
            catch (Exception)
            {
                Volatile.Write(ref cleanupQueued, 0);
                leaseSlot.MarkFault();
            }
        }

        private void AbandonAndDetachOnMainThread()
        {
            if (!Terraria.Program.IsMainThread || Volatile.Read(ref cancelling) != 0 ||
                !ReferenceEquals(leaseSlot.Active, this)) return;
            session.Abandon();
            DetachOnly();
        }

        // Close admission before reading Active, even if no lease exists yet.
        // TryReserve checks the fault again after reserving; a racing candidate
        // cannot reach its first hook subscription after this permanent shutdown.
        internal static void UnloadPrototype()
        {
            leaseSlot.MarkFault();
            leaseSlot.Active?.RequestAbandon();
        }
    }

    // Pure lifecycle components: exercised by production-extracted reentrancy/failure tests.
    internal static class CasketThreadAdmission
    {
        internal static bool Check(Func<bool> isMainThread, Func<bool> admitted, Func<bool> validate)
        {
            // Validate game objects only on the main thread. A concurrent revocation
            // during that validation must never return a successful range permit.
            return isMainThread() && admitted() && validate() && admitted();
        }
    }

    internal static class CasketObservedNativeCall
    {
        // Keeping an opaque delegate call in a non-inlined, non-optimized
        // method prevents the small native wrapper body being folded into
        // our caller. Its observer must still actually fire; no fallback.
        [MethodImpl(MethodImplOptions.NoInlining | MethodImplOptions.NoOptimization)]
        internal static void Invoke(Action<int> method, int index) => method(index);
    }

    internal sealed class CasketOpeningObservation
    {
        private int expected;
        internal bool Consume(int actual) => actual > 0 && Interlocked.CompareExchange(ref expected, 0, actual) == actual;

        internal bool TryStep(int kind, Func<bool> before, Action write, Func<bool> after, Func<long> generation)
        {
            long start = generation();
            if (!before() || generation() != start || Interlocked.CompareExchange(ref expected, kind, 0) != 0)
                return false;
            try
            {
                if (!before() || generation() != start) return false;
                write();
                return Volatile.Read(ref expected) == 0 && generation() == start + 1 &&
                    after() && generation() == start + 1;
            }
            finally { Interlocked.Exchange(ref expected, 0); }
        }
    }

    internal sealed class CasketLeaseSlot<T> where T : class
    {
        private T active;
        private int faulted;
        internal T Active => Volatile.Read(ref active);
        internal bool Faulted => Volatile.Read(ref faulted) != 0;
        internal void MarkFault() => Interlocked.Exchange(ref faulted, 1);

        internal bool TryReserve(T candidate)
        {
            if (candidate == null || Faulted || Interlocked.CompareExchange(ref active, candidate, null) != null)
                return false;
            if (!Faulted) return true;
            Release(candidate);
            return false;
        }

        internal void Release(T owner)
        {
            if (owner != null) Interlocked.CompareExchange(ref active, null, owner);
        }
    }

    internal sealed class CasketHookSet
    {
        private readonly (Action Add, Action Remove)[] entries;
        private readonly bool[] possiblyAttached;
        private int registering, detaching;

        internal CasketHookSet(params (Action Add, Action Remove)[] entries)
        {
            this.entries = entries;
            possiblyAttached = new bool[entries.Length];
        }

        internal bool TryAttach(Func<bool> mayContinue)
        {
            if (Interlocked.CompareExchange(ref registering, 1, 0) != 0)
                return false;
            try
            {
                if (Volatile.Read(ref detaching) != 0) return false;
                for (int i = 0; i < entries.Length; i++)
                {
                    if (!mayContinue() || possiblyAttached[i]) return false;
                    // An event add can throw after partially attaching. Treat it as owned
                    // before calling it, and only clear this flag on successful removal.
                    possiblyAttached[i] = true;
                    entries[i].Add();
                    if (!mayContinue()) return false;
                }
                return true;
            }
            finally { Volatile.Write(ref registering, 0); }
        }

        internal bool TryDetach(Action onFailure)
        {
            if (Volatile.Read(ref registering) != 0 ||
                Interlocked.CompareExchange(ref detaching, 1, 0) != 0)
                return false;
            try
            {
                if (Volatile.Read(ref registering) != 0) return false;
                for (int i = entries.Length - 1; i >= 0; i--)
                {
                    if (!possiblyAttached[i]) continue;
                    try
                    {
                        entries[i].Remove();
                        possiblyAttached[i] = false;
                    }
                    catch (Exception)
                    {
                        onFailure();
                    }
                }
                return !possiblyAttached.Any(attached => attached);
            }
            finally { Volatile.Write(ref detaching, 0); }
        }
    }

    internal static class CasketOwnedClose
    {
        internal static bool TryClose(Func<bool> isOwned, Func<long> generation,
            Action disarm, Action closeTalk, Func<bool> canCloseShop, Action closeShop)
        {
            long before = generation();
            if (!isOwned() || generation() != before) return false;
            disarm();
            if (generation() != before) return false;
            // The one expected native SetTalkNPC call revokes the observed generation.
            // Reentrant close/reopen, shop replacement or unload changes it again.
            closeTalk();
            if (generation() != before + 1 || !canCloseShop() || generation() != before + 1)
                return false;
            closeShop();
            return true;
        }
    }

    // Safety cleanup only. Loading the mod does not register any hook or open any UI.
    internal sealed class DimensionalCasketRangePrototypeCleanup : ModSystem
    {
        public override void Unload() => DimensionalCasketRangeProof.UnloadPrototype();
    }
}
