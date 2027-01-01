using System;
using System.Collections.Generic;
using System.Linq;
using Terraria;
using Terraria.ID;
using Terraria.ModLoader;
using AlchemistNPCRebornAgain.NPCs;

namespace AlchemistNPCRebornAgain.Interface
{
    // An inactive, side-effect-free map of the legacy Casket buttons. Nothing here opens
    // a shop or changes talkNPC; a separately validated session/UI must do that.
    internal static class CasketRouteManifest
    {
        internal enum Unavailable
        {
            None,
            UnknownCallback,
            NativeActionUnverified,
            MissingLegacyShop,
            EmptyLegacyShop,
            SplitLegacyCategory,
            UnsupportedSession,
            InvalidNpc,
            LegacyBagEligibility,
            UnregisteredShop,
            ShopIdentityMismatch,
            NoRegisteredEntries,
            NativeLookupFailed
        }

        internal enum Eligibility
        {
            ExistingNpc,
            VanillaBags,
            ModBags
        }

        internal sealed class Route
        {
            internal string CallbackId { get; }
            internal string ButtonId { get; }
            internal Func<int> NpcType { get; }
            internal string Category { get; }
            internal string ShopName { get; }
            internal int? VanillaIndex { get; }
            internal Eligibility Gate { get; }
            internal Unavailable Block { get; }
            internal bool DynamicShop { get; }

            internal Route(string callbackId, string buttonId, Func<int> npcType,
                string category, string shopName, int? vanillaIndex, Eligibility gate,
                Unavailable block, bool dynamicShop)
            {
                CallbackId = callbackId;
                ButtonId = buttonId;
                NpcType = npcType;
                Category = category;
                ShopName = shopName;
                VanillaIndex = vanillaIndex;
                Gate = gate;
                Block = block;
                DynamicShop = dynamicShop;
            }
        }

        private static Route Vanilla(string id, int npcType, int index) =>
            new Route(id, id, () => npcType, "Shop", "Shop", index,
                Eligibility.ExistingNpc, Unavailable.None, false);

        private static Route NativeAction(string id, int npcType, string category) =>
            new Route(id, id, () => npcType, category, null, null,
                Eligibility.ExistingNpc, Unavailable.NativeActionUnverified, false);

        private static Route ModShop<T>(string callback, string shop,
            string button = null, Eligibility gate = Eligibility.ExistingNpc, bool dynamicShop = false) where T : ModNPC =>
            new Route(callback, button ?? callback, () => ModContent.NPCType<T>(),
                shop, shop, null, gate, Unavailable.None, dynamicShop);

        private static Route Blocked<T>(string callback, string category, Unavailable reason,
            string button = null) where T : ModNPC =>
            new Route(callback, button ?? callback, () => ModContent.NPCType<T>(),
                category, null, null, Eligibility.ExistingNpc, reason, false);

        // CallbackId tracks the legacy method suffix; ButtonId tracks its original UI wire.
        // Operator's visual order intentionally differs from the method suffixes.
        internal static IReadOnlyList<Route> Routes { get; } = Array.AsReadOnly(new[]
        {
            Vanilla("1", NPCID.ArmsDealer, 2),
            Vanilla("2", NPCID.Merchant, 1),
            Vanilla("3", NPCID.Demolitionist, 4),
            Vanilla("4", NPCID.Dryad, 3),
            Vanilla("5", NPCID.Painter, 15),
            Vanilla("6", NPCID.DyeTrader, 12),
            Vanilla("7", NPCID.GoblinTinkerer, 6),
            NativeAction("7R", NPCID.GoblinTinkerer, "Reforge"),
            Vanilla("8", NPCID.Mechanic, 8),
            Vanilla("9", NPCID.Steampunker, 11),
            Vanilla("10", NPCID.Wizard, 7),
            Vanilla("11", NPCID.WitchDoctor, 16),
            Vanilla("12", NPCID.Cyborg, 14),
            Vanilla("13", NPCID.Pirate, 17),
            Vanilla("14", NPCID.Clothier, 5),
            Vanilla("15", NPCID.Truffle, 10),
            Vanilla("16", NPCID.Stylist, 18),
            NativeAction("16R", NPCID.Stylist, "Hair"),
            Vanilla("17", NPCID.PartyGirl, 13),
            ModShop<Alchemist>("18", "BaseShop"),
            ModShop<Brewer>("191", "VanillaPotions"),
            ModShop<Brewer>("192", "Mod/Calamity"),
            ModShop<Brewer>("1921", "Thorium/RG/Redemption"),
            Blocked<Brewer>("193", "MorePotions/Atheria", Unavailable.EmptyLegacyShop),
            Blocked<Brewer>("194", "UnuBattleRods/Tacklebox/Tremor", Unavailable.EmptyLegacyShop),
            Blocked<Brewer>("195", "Wildlife/Sacred/Spirit/Cristilium/ExpSentr", Unavailable.MissingLegacyShop),
            ModShop<Architect>("201", "Filler"),
            ModShop<Architect>("202", "Building"),
            ModShop<Architect>("203", "BasicFurn"),
            ModShop<Architect>("204", "AdvFurn"),
            ModShop<Architect>("205", "Torch"),
            ModShop<Architect>("206", "Candle"),
            ModShop<Architect>("207", "Lamp"),
            ModShop<Architect>("208", "Lantern"),
            ModShop<Architect>("209", "Chandelier"),
            ModShop<Architect>("210", "Candelabra"),
            ModShop<Operator>("211", "Materials"),
            ModShop<Operator>("216", "ModMaterials", button: "212"),
            Blocked<Operator>("212", "EGOEquipment", Unavailable.MissingLegacyShop, button: "213"),
            ModShop<Operator>("213", "VanillaBags", button: "214", gate: Eligibility.VanillaBags),
            ModShop<Operator>("214", "ModBags1", button: "215", gate: Eligibility.ModBags),
            Blocked<Operator>("215", "ModBags2", Unavailable.EmptyLegacyShop, button: "216"),
            ModShop<Jeweler>("221", "Other"),
            ModShop<Jeweler>("222", "Arena"),
            ModShop<YoungBrewer>("231", "Combinations"),
            ModShop<YoungBrewer>("232", "Flasks"),
            Blocked<Musician>("241", "VanillaMusicBoxes", Unavailable.SplitLegacyCategory),
            Blocked<Musician>("242", "CalamityMusicBoxes", Unavailable.SplitLegacyCategory),
            Blocked<Musician>("243", "OwnAndThoriumMusicBoxes", Unavailable.SplitLegacyCategory),
            ModShop<Explorer>("25", "Shop", dynamicShop: true)
        });

        internal static Route FindByCallback(string id) =>
            Routes.FirstOrDefault(route => string.Equals(route.CallbackId, id, StringComparison.Ordinal));

        internal static Route FindByButton(string id) =>
            Routes.FirstOrDefault(route => string.Equals(route.ButtonId, id, StringComparison.Ordinal));

        // This only resolves a live, exact NPC and native registered shop name in the
        // locally validated single-player scope. Native conditions and prices remain
        // the responsibility of the eventual native shop open; no inventory is filled here.
        internal static bool TryResolve(string callbackId, int npcIndex, out string fullShopName, out Unavailable reason)
        {
            fullShopName = null;
            Route route = FindByCallback(callbackId);
            if (route is null)
            {
                reason = Unavailable.UnknownCallback;
                return false;
            }
            if (route.Block != Unavailable.None)
            {
                reason = route.Block;
                return false;
            }
            int localIndex = Main.myPlayer;
            Player[] players = Main.player;
            if (Main.gameMenu || Main.dedServ || Main.netMode != NetmodeID.SinglePlayer ||
                players is null || localIndex < 0 || localIndex >= Main.maxPlayers || localIndex >= players.Length ||
                players[localIndex] is not Player localPlayer || !localPlayer.active || localPlayer.dead)
            {
                reason = Unavailable.UnsupportedSession;
                return false;
            }

            NPC[] npcs = Main.npc;
            if (npcs is null || npcIndex < 0 || npcIndex >= Main.maxNPCs || npcIndex >= npcs.Length ||
                npcs[npcIndex] is not NPC npc || !npc.active || !npc.friendly ||
                npc.whoAmI != npcIndex || !npc.townNPC)
            {
                reason = Unavailable.InvalidNpc;
                return false;
            }

            // VanillaBags has the pre-Skeletron informational note regardless of
            // configuration. ModBags1 lacks that note. For this inactive candidate,
            // require Expert + Skeletron + explicit CoinsDrop. Legacy also had a cash
            // alternative when CoinsDrop was off; both currency paths require separate
            // price-parity validation before activation. Do not alter native prices here.
            bool paidBags = NPC.downedBoss3 && Main.expertMode &&
                AlchemistNPCRebornAgain.modConfiguration?.CoinsDrop == true;
            if ((route.Gate == Eligibility.VanillaBags && NPC.downedBoss3 && !paidBags) ||
                (route.Gate == Eligibility.ModBags && !paidBags))
            {
                reason = Unavailable.LegacyBagEligibility;
                return false;
            }

            // Native information is not always available during content load/unload.
            // Failure to resolve the exact registered name/type does not permit a fallback.
            try
            {
                int npcType = route.NpcType();
                if (npcType <= 0)
                {
                    reason = Unavailable.NativeLookupFailed;
                    return false;
                }
                if (npc.type != npcType)
                {
                    reason = Unavailable.InvalidNpc;
                    return false;
                }

                string expected = NPCShopDatabase.GetShopName(npcType, route.ShopName);
                string candidate = route.VanillaIndex.HasValue
                    ? NPCShopDatabase.GetShopNameFromVanillaIndex(route.VanillaIndex.Value)
                    : expected;
                if (string.IsNullOrEmpty(expected) || !string.Equals(candidate, expected, StringComparison.Ordinal))
                {
                    reason = Unavailable.ShopIdentityMismatch;
                    return false;
                }
                if (!NPCShopDatabase.TryGetNPCShop(candidate, out AbstractNPCShop shop) || shop is null)
                {
                    reason = Unavailable.UnregisteredShop;
                    return false;
                }
                if (shop.NpcType != npcType || !string.Equals(shop.Name, route.ShopName, StringComparison.Ordinal) ||
                    !string.Equals(shop.FullName, expected, StringComparison.Ordinal))
                {
                    reason = Unavailable.ShopIdentityMismatch;
                    return false;
                }
                // ActiveEntries describes registered, non-disabled rows, not their current
                // eligibility. Native shop opening still evaluates all item conditions.
                // Explorer's registered empty shop is deliberately populated dynamically.
                if (!route.DynamicShop && shop.ActiveEntries?.Any() != true)
                {
                    reason = Unavailable.NoRegisteredEntries;
                    return false;
                }

                fullShopName = candidate;
                reason = Unavailable.None;
                return true;
            }
            catch (Exception)
            {
                reason = Unavailable.NativeLookupFailed;
                return false;
            }
        }
    }
}
