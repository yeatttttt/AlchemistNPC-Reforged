using System;
using System.Linq;
using Terraria;
using Terraria.ID;
using Terraria.ModLoader;
using AlchemistNPCReforged.Items.Misc;

namespace AlchemistNPCReforged.Interface
{
    // Dormant 1.4 shop-session prototype; deliberately not referenced by any item or UI hook.
    // Requires isolated live-client verification of native range/cancel/purchase behavior before activation.
    internal sealed class DimensionalCasketShopSession
    {
        private const int ShopSlot = 1;
        private Player owner;
        private NPC target;
        private int targetIndex = -1;
        private int targetType;
        private Item openingItem;
        private int openingSlot = -1;
        private object openingWorld, openingPlayerFile;
        private Func<bool> exactTarget;

        private static bool IsLocalClient(Player player) =>
            Terraria.Program.IsMainThread && !Main.dedServ && !Main.gameMenu && Main.netMode == NetmodeID.SinglePlayer &&
            player != null && player == Main.LocalPlayer;

        private static bool CanUse(Player player) =>
            IsLocalClient(player) && player.active && !player.dead &&
            player.inventory != null && player.inventory.Take(50).Any(item =>
                item != null && !item.IsAir && item.type == ModContent.ItemType<DimensionalCasket>() && item.stack > 0);

        private static bool IsIdle(Player player) =>
            player.chest == -1 && player.talkNPC < 0 && player.sign < 0 && Main.npcShop == 0 && !Main.InReforgeMenu && !Main.hairWindow;

        private bool BoundContext() =>
            IsLocalClient(owner) && owner.active && !owner.dead && owner.chest == -1 &&
            owner.inventory != null && openingSlot >= 0 && openingSlot < 50 &&
            openingSlot < owner.inventory.Length && ReferenceEquals(owner.inventory[openingSlot], openingItem) &&
            openingItem != null && !openingItem.IsAir && openingItem.stack > 0 &&
            openingItem.type == ModContent.ItemType<DimensionalCasket>() &&
            openingWorld != null && openingPlayerFile != null &&
            ReferenceEquals(Main.ActiveWorldFileData, openingWorld) &&
            ReferenceEquals(Main.ActivePlayerFileData, openingPlayerFile);

        // Only bind identity before mutation; the scoped opening registers observers first.
        internal bool BindForOpening(Player player, Item item, int itemSlot, int npcIndex, NPC npc, int npcType, string fullShopName, Func<bool> exactTarget = null)
        {
            if (owner != null || !CanUse(player) || !IsIdle(player) ||
                itemSlot < 0 || itemSlot >= 50 || itemSlot >= player.inventory.Length ||
                !ReferenceEquals(player.inventory[itemSlot], item) || item == null ||
                item.IsAir || item.stack <= 0 || item.type != ModContent.ItemType<DimensionalCasket>() ||
                Main.ActiveWorldFileData == null || Main.ActivePlayerFileData == null ||
                Main.npc == null || npcIndex < 0 || npcIndex >= Main.npc.Length ||
                !ReferenceEquals(Main.npc[npcIndex], npc) || !Eligible(npc, npcIndex, npcType) ||
                string.IsNullOrEmpty(fullShopName) || Main.instance == null ||
                Main.instance.shop == null || Main.instance.shop.Length <= ShopSlot ||
                Main.instance.shop[ShopSlot] == null)
                return false;
            object world = Main.ActiveWorldFileData, playerFile = Main.ActivePlayerFileData;
            try
            {
                if (!NPCShopDatabase.TryGetNPCShop(fullShopName, out AbstractNPCShop shop) ||
                    shop == null || shop.NpcType != npcType || shop.FullName != fullShopName)
                    return false;
            }
            catch (Exception) { return false; }
            owner = player; target = npc; targetIndex = npcIndex; targetType = npcType;
            openingItem = item; openingSlot = itemSlot;
            openingWorld = world; openingPlayerFile = playerFile;
            this.exactTarget = exactTarget;
            if (OpeningContext(false, false)) return true;
            Abandon(); return false;
        }

        internal bool OpeningContext(bool talkSet, bool shopSet) =>
            Terraria.Program.IsMainThread && BoundContext() && TargetMatches() &&
            Eligible(target, targetIndex, targetType) && owner.sign < 0 &&
            (talkSet ? owner.talkNPC == targetIndex : owner.talkNPC < 0) &&
            Main.npcShop == (shopSet ? ShopSlot : 0) && !Main.InReforgeMenu && !Main.hairWindow;

        internal bool BoundIdentity => Terraria.Program.IsMainThread && BoundContext() && TargetMatches();

        private bool TargetMatches() =>
            targetIndex >= 0 && Main.npc != null && targetIndex < Main.npc.Length &&
            ReferenceEquals(Main.npc[targetIndex], target) && target != null &&
            target.whoAmI == targetIndex && target.type == targetType && (exactTarget == null || exactTarget());

        private static bool Eligible(NPC npc, int index, int type) =>
            npc != null && npc.whoAmI == index && npc.active && npc.friendly &&
            npc.townNPC && npc.type == type;

        internal bool TryOpenNamed(Player player, int npcType, string shopName)
        {
            if (npcType <= 0 || !CanUse(player) || string.IsNullOrEmpty(shopName))
                return false;
            string fullName;
            try { fullName = NPCShopDatabase.GetShopName(npcType, shopName); }
            catch (Exception) { return false; }
            return TryOpen(player, npcType, fullName);
        }

        internal bool TryOpenVanilla(Player player, int npcType, int oldShopIndex)
        {
            if (npcType <= 0 || !CanUse(player) || oldShopIndex <= 0)
                return false;
            string shopName;
            try { shopName = NPCShopDatabase.GetShopNameFromVanillaIndex(oldShopIndex); }
            catch (Exception) { return false; }
            return TryOpen(player, npcType, shopName);
        }

        // Explicit route selection must preserve the displayed NPC slot, not search for a fallback.
        internal bool TryOpenResolved(Player player, int npcType, string fullShopName, int npcIndex)
        {
            if (!Terraria.Program.IsMainThread || npcIndex < 0) return false;
            return TryOpen(player, npcType, fullShopName, npcIndex);
        }

        private bool TryOpen(Player player, int npcType, string fullShopName, int exactIndex = -1)
        {
            if (owner != null || !CanUse(player) || !IsIdle(player) || npcType <= 0 ||
                string.IsNullOrEmpty(fullShopName) || Main.npc == null ||
                Main.instance == null || Main.instance.shop == null ||
                Main.instance.shop.Length <= ShopSlot || Main.instance.shop[ShopSlot] == null ||
                !NPCShopDatabase.TryGetNPCShop(fullShopName, out AbstractNPCShop shop) ||
                shop == null || shop.NpcType != npcType || shop.FullName != fullShopName)
                return false;

            int index = exactIndex;
            if (index >= 0)
            {
                if (index >= Main.npc.Length || !Eligible(Main.npc[index], index, npcType)) return false;
            }
            else
            {
                for (int i = 0; i < Main.npc.Length; i++)
                {
                    if (Eligible(Main.npc[i], i, npcType))
                    {
                        index = i;
                        break;
                    }
                }
            }
            if (index < 0)
                return false;

            // Legacy diagnostic-only entry: bind the precise first item, too.
            int itemSlot = Array.FindIndex(player.inventory, 0, Math.Min(50, player.inventory.Length),
                item => item != null && !item.IsAir && item.type == ModContent.ItemType<DimensionalCasket>() && item.stack > 0);
            if (itemSlot < 0 || !BindForOpening(player, player.inventory[itemSlot], itemSlot, index, Main.npc[index], npcType, fullShopName))
                return false;
            try
            {
                player.SetTalkNPC(index, false);
                Main.SetNPCShopIndex(ShopSlot);
                Main.instance.shop[ShopSlot].SetupShop(fullShopName, target);
                if (!IsValid())
                {
                    Abandon(); // no observer lease: never close an uncertain replacement
                    return false;
                }
                Main.playerInventory = true;
                Main.stackSplit = 9999;
                Main.npcChatText = "";
                return true;
            }
            catch (Exception)
            {
                Abandon();
                return false;
            }
        }

        internal bool IsValid() =>
            Terraria.Program.IsMainThread && BoundContext() && TargetMatches() && Eligible(target, targetIndex, targetType) &&
            owner.talkNPC == targetIndex && owner.sign < 0 && Main.npcShop == ShopSlot &&
            !Main.InReforgeMenu && !Main.hairWindow;

        // Native distance closure is intentionally not overridden. Its behavior must be
        // characterised in a real isolated client before enabling remote interaction.
        internal bool ValidateOrCancel()
        {
            if (IsValid())
                return true;
            Cancel();
            return false;
        }

        // Forget our lease after native ownership is lost; do not mutate the native UI.
        internal void Abandon()
        {
            if (!Terraria.Program.IsMainThread) return;
            owner = null;
            target = null;
            targetIndex = -1;
            targetType = 0;
            openingItem = null; openingSlot = -1;
            openingWorld = null; openingPlayerFile = null; exactTarget = null;
        }

        internal void Cancel()
        {
            if (!Terraria.Program.IsMainThread) return;
            Player player = owner;
            bool ownsContext = IsLocalClient(player) && TargetMatches() &&
                player.talkNPC == targetIndex && player.sign < 0 && (Main.npcShop == 0 || Main.npcShop == ShopSlot) &&
                !Main.InReforgeMenu && !Main.hairWindow;
            Abandon();
            // Do not close or re-open an unrelated native dialogue/shop.
            if (ownsContext)
            {
                Main.SetNPCShopIndex(0);
                player.SetTalkNPC(-1, false);
            }
        }
    }
}
