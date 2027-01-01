using System;
using System.Linq;
using System.Security.Cryptography;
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
        private static DimensionalCasketRangeProof active;
        private static bool detachFaulted;
        private readonly DimensionalCasketShopSession session;
        private readonly Player player;
        private readonly int npcIndex;
        private readonly NPC npc;
        private readonly Chest chest;
        private bool patternApplied, armed, revoked, disposed;
        private bool ilAttached, talkAttached, shopIndexAttached, namedShopAttached, numericShopAttached;

        internal static bool IsAttached => active != null;
        internal bool IsOwned => armed && !revoked && !disposed && patternApplied &&
            ReferenceEquals(active, this) && session.IsValid() && player == Main.LocalPlayer &&
            player.chest == -1 && player.talkNPC == npcIndex && Main.npc != null &&
            npcIndex >= 0 && npcIndex < Main.npc.Length && ReferenceEquals(Main.npc[npcIndex], npc) &&
            npc.active && npc.friendly && npc.townNPC && CurrentChest() == chest;

        private static Chest CurrentChest() =>
            Main.instance != null && Main.instance.shop != null && Main.instance.shop.Length > ShopSlot
                ? Main.instance.shop[ShopSlot] : null;

        private DimensionalCasketRangeProof(DimensionalCasketShopSession session, Player player)
        {
            this.session = session;
            this.player = player;
            npcIndex = player.talkNPC;
            npc = Main.npc[npcIndex];
            chest = CurrentChest();
        }

        internal static bool TryAcquire(DimensionalCasketShopSession session, Player player,
            out DimensionalCasketRangeProof proof, out string reason)
        {
            proof = null;
            reason = "invalid or overlapping session";
            if (active != null || detachFaulted || session == null || player == null ||
                Main.dedServ || Main.gameMenu || Main.netMode != NetmodeID.SinglePlayer ||
                player != Main.LocalPlayer || !session.IsValid() || player.chest != -1 ||
                CurrentChest() == null)
                return false;

            try
            {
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

            var candidate = new DimensionalCasketRangeProof(session, player);
            try
            {
                candidate.ilAttached = true;
                IL_Player.Update += candidate.Inject;
                if (!candidate.patternApplied)
                {
                    candidate.DetachOnly();
                    reason = "native range predicate absent or ambiguous";
                    return false;
                }
                candidate.talkAttached = true;
                On_Player.SetTalkNPC += candidate.ObserveTalk;
                candidate.shopIndexAttached = true;
                On_Main.SetNPCShopIndex += candidate.ObserveShopIndex;
                candidate.namedShopAttached = true;
                On_Chest.SetupShop_string_NPC += candidate.ObserveNamedShop;
                candidate.numericShopAttached = true;
                On_Chest.SetupShop_int += candidate.ObserveNumericShop;
                active = candidate;
                candidate.armed = true;
                if (!candidate.IsOwned)
                {
                    candidate.DetachOnly();
                    reason = "ownership changed before arming";
                    return false;
                }
                proof = candidate;
                reason = "attached to exact native range predicate";
                return true;
            }
            catch (Exception)
            {
                candidate.DetachOnly();
                reason = "native hook registration failed";
                return false;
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
            if (armed && ReferenceEquals(self, player))
                revoked = true; // includes explicit close and reopen of the same NPC
            orig(self, index, fromNet);
        }

        private void ObserveShopIndex(On_Main.orig_SetNPCShopIndex orig, int index)
        {
            if (armed) revoked = true;
            orig(index);
        }

        private void ObserveNamedShop(On_Chest.orig_SetupShop_string_NPC orig, Chest self, string shopName, NPC vendor)
        {
            if (armed && ReferenceEquals(self, chest)) revoked = true;
            orig(self, shopName, vendor);
        }

        private void ObserveNumericShop(On_Chest.orig_SetupShop_int orig, Chest self, int index)
        {
            if (armed && ReferenceEquals(self, chest)) revoked = true;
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

        private void DetachOnly()
        {
            armed = false;
            revoked = true;
            if (ReferenceEquals(active, this)) active = null;
            // Each subscription is tracked separately so a partial registration cannot
            // leave an armed detour. Even if removal fails, PermitRange always returns
            // the native bool; future acquisitions are prohibited.
            if (numericShopAttached) { try { On_Chest.SetupShop_int -= ObserveNumericShop; } catch { detachFaulted = true; } numericShopAttached = false; }
            if (namedShopAttached) { try { On_Chest.SetupShop_string_NPC -= ObserveNamedShop; } catch { detachFaulted = true; } namedShopAttached = false; }
            if (shopIndexAttached) { try { On_Main.SetNPCShopIndex -= ObserveShopIndex; } catch { detachFaulted = true; } shopIndexAttached = false; }
            if (talkAttached) { try { On_Player.SetTalkNPC -= ObserveTalk; } catch { detachFaulted = true; } talkAttached = false; }
            if (ilAttached) { try { IL_Player.Update -= Inject; } catch { detachFaulted = true; } ilAttached = false; }
            patternApplied = false;
        }

        public void Dispose()
        {
            if (disposed) return;
            bool owns = IsOwned;
            disposed = true;
            DetachOnly();
            if (owns && !detachFaulted && session.IsValid() && CurrentChest() == chest)
                session.Cancel();
            else
                session.Abandon();
        }

        // Unload can occur outside active gameplay; detach only, never touch native UI.
        internal static void UnloadPrototype()
        {
            var lease = active;
            if (lease == null) return;
            lease.disposed = true;
            lease.DetachOnly();
            lease.session.Abandon();
        }
    }

    // Safety cleanup only. Loading the mod does not register any hook or open any UI.
    internal sealed class DimensionalCasketRangePrototypeCleanup : ModSystem
    {
        public override void Unload() => DimensionalCasketRangeProof.UnloadPrototype();
    }
}
