using System.Linq;
using Terraria;
using Terraria.Audio;
using Terraria.ID;
using Terraria.ModLoader;
using static Terraria.ModLoader.ModContent;
using Terraria.Localization;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using System.Collections.Generic;
using System.IO;
using System;
using AlchemistNPCRebornAgain.Extensions;
using Terraria.ModLoader.IO;
using Terraria.Utilities;
using Terraria.GameContent.Bestiary;
using Terraria.GameContent.Personalities;
using AlchemistNPCRebornAgain.Interface;
using Terraria.GameContent;

namespace AlchemistNPCRebornAgain.NPCs
{
    [AutoloadHead]
    public class Tinkerer : ModNPC
    {
        public static string Shop1 = "MovementMisc";
        public static string Shop2 = "Combat";
        private bool showTradeMenu;
        private int selectedTradeTier; // 0 is the one-time reward, 1..3 are tube exchanges.
        public override string Texture
        {
            get
            {
                return "AlchemistNPCRebornAgain/NPCs/Tinkerer";
            }
        }
        //Possibly Removed
        // public override bool Autoload(ref string name)
        // {
        // 	name = "Tinkerer";
        // 	return AlchemistNPCRebornAgain.modConfiguration.TinkererSpawn;
        // }

        public override void SetStaticDefaults()
        {
            Main.npcFrameCount[NPC.type] = 25;
            NPCID.Sets.AttackFrameCount[NPC.type] = 4;
            NPCID.Sets.DangerDetectRange[NPC.type] = 500;
            NPCID.Sets.AttackType[NPC.type] = 1;
            NPCID.Sets.AttackTime[NPC.type] = 20;
            NPCID.Sets.AttackAverageChance[NPC.type] = 30;
            NPCID.Sets.HatOffsetY[NPC.type] = -4;

            NPCID.Sets.NPCBestiaryDrawModifiers drawModifiers = new NPCID.Sets.NPCBestiaryDrawModifiers(0)
            {
                Velocity = -1f,
                Direction = -1
            };
            NPCID.Sets.NPCBestiaryDrawOffset.Add(Type, drawModifiers);

            NPC.Happiness.SetBiomeAffection<UndergroundBiome>(AffectionLevel.Like);
            NPC.Happiness.SetBiomeAffection<SnowBiome>(AffectionLevel.Love);
            NPC.Happiness.SetBiomeAffection<DesertBiome>(AffectionLevel.Dislike);

            NPC.Happiness.SetNPCAffection(NPCID.Steampunker, AffectionLevel.Love);
            NPC.Happiness.SetNPCAffection(NPCID.Mechanic, AffectionLevel.Like);
            NPC.Happiness.SetNPCAffection(NPCID.DyeTrader, AffectionLevel.Dislike);
        }

        public override void SetBestiary(BestiaryDatabase database, BestiaryEntry bestiaryEntry)
        {
            bestiaryEntry.Info.AddRange(new IBestiaryInfoElement[] {
                BestiaryDatabaseNPCsPopulator.CommonTags.SpawnConditions.Biomes.Snow,
                new FlavorTextBestiaryInfoElement("Mods.AlchemistNPCRebornAgain.Bestiary.Tinkerer")
            });
        }

        public override void SetDefaults()
        {
            NPC.townNPC = true;
            NPC.friendly = true;
            NPC.width = 18;
            NPC.height = 40;
            NPC.aiStyle = 7;
            NPC.damage = 10;
            NPC.defense = 40;
            NPC.lifeMax = 250;
            NPC.HitSound = SoundID.NPCHit1;
            NPC.DeathSound = SoundID.NPCDeath1;
            NPC.knockBackResist = 0.5f;
            AnimationType = NPCID.Merchant;
        }

        public override bool CanTownNPCSpawn(int numTownNPCs)/* tModPorter Suggestion: Copy the implementation of NPC.SpawnAllowed_Merchant in vanilla if you to count money, and be sure to set a flag when unlocked, so you don't count every tick. */
        {
            if (NPC.downedBoss1) { return AlchemistNPCRebornAgain.modConfiguration.TinkererSpawn; }
            return false;
        }


        public override List<string> SetNPCNameList()
        {
            string Alexander = Language.GetTextValue("Mods.AlchemistNPCRebornAgain.Alexander");
            string Peter = Language.GetTextValue("Mods.AlchemistNPCRebornAgain.Peter");

            return new List<string>() {
                Alexander,
                Peter
            };
        }

        public override void TownNPCAttackStrength(ref int damage, ref float knockback)
        {
            damage = 20;
            knockback = 4f;
        }

        public override void TownNPCAttackCooldown(ref int cooldown, ref int randExtraCooldown)
        {
            cooldown = 10;
            randExtraCooldown = 5;
        }

        public override void TownNPCAttackProj(ref int projType, ref int attackDelay)
        {
            projType = 14;
            attackDelay = 5;
        }

        public override void TownNPCAttackProjSpeed(ref float multiplier, ref float gravityCorrection, ref float randomOffset)
        {
            multiplier = 16f;
        }

        public override void DrawTownAttackGun(ref Texture2D item, ref Rectangle itemFrame, ref float scale, ref int horizontalHoldoutOffset)/* tModPorter Note: closeness is now horizontalHoldoutOffset, use 'horizontalHoldoutOffset = Main.DrawPlayerItemPos(1f, itemtype) - originalClosenessValue' to adjust to the change. See docs for how to use hook with an item type. */ //Allows you to customize how this town NPC's weapon is drawn when this NPC is shooting (this NPC must have an attack type of 1). Scale is a multiplier for the item's drawing size, item is the ID of the item to be drawn, and closeness is how close the item should be drawn to the NPC.
        {
            scale = 1f;
            horizontalHoldoutOffset = 2;
            item = TextureAssets.Item[95].Value;
        }


        public override string GetChat()
        {                                           //npc chat
            showTradeMenu = false;
            string EntryT1 = Language.GetTextValue("Mods.AlchemistNPCRebornAgain.EntryT1");
            string EntryT2 = Language.GetTextValue("Mods.AlchemistNPCRebornAgain.EntryT2");
            string EntryT3 = Language.GetTextValue("Mods.AlchemistNPCRebornAgain.EntryT3");
            string EntryT4 = Language.GetTextValue("Mods.AlchemistNPCRebornAgain.EntryT4");
            string EntryT5 = Language.GetTextValue("Mods.AlchemistNPCRebornAgain.EntryT5");
            switch (Main.rand.Next(5))
            {
                case 0:
                    return EntryT1;
                case 1:
                    return EntryT2;
                case 2:
                    return EntryT3;
                case 3:
                    return EntryT4;
                default:
                    return EntryT5;
            }
        }

        private static bool CanClaimReward(Player player) =>
            Main.netMode == NetmodeID.SinglePlayer && player.active && !player.dead &&
            NPC.downedMoonlord && !AlchemistNPCRebornWorld.foundMP7 &&
            AlchemistNPCRebornWorld.foundT1 && AlchemistNPCRebornWorld.foundT2 && AlchemistNPCRebornWorld.foundT3;

        private static string ClaimReward(Player player)
        {
            if (!CanClaimReward(player))
                return "RewardUnavailable";
            int type = ItemType<Items.Weapons.MP7>();
            int empty = -1;
            for (int i = 0; i < Math.Min(50, player.inventory.Length); i++)
            {
                Item item = player.inventory[i];
                if (item.type == type && item.stack > 0)
                    return "RewardUnavailable";
                if (empty < 0 && item.IsAir)
                    empty = i;
            }
            if (empty < 0)
                return "TradeInventoryFull";
            Item reward = new Item(type);
            player.inventory[empty] = reward;
            AlchemistNPCRebornWorld.foundMP7 = true;
            return "RewardClaimed";
        }

        private static bool CanTrade(Player player) =>
            Main.netMode == NetmodeID.SinglePlayer && player.active && !player.dead;

        private static int TubeType(int tier) => tier switch
        {
            1 => ItemType<Items.Misc.PaperTube>(),
            2 => ItemType<Items.Misc.PaperTube2>(),
            3 => ItemType<Items.Misc.PaperTube3>(),
            _ => 0
        };

        private static int GoldPrice(int tier) => tier switch
        {
            1 => 2,
            2 => 5,
            3 => 8,
            _ => 0
        };

        private static bool TierComplete(int tier) => tier switch
        {
            1 => AlchemistNPCRebornWorld.foundT1,
            2 => AlchemistNPCRebornWorld.foundT2,
            3 => AlchemistNPCRebornWorld.foundT3,
            _ => false
        };

        private static int FindTube(Player player, int tier)
        {
            if (!CanTrade(player) || !TierComplete(tier))
                return -1;
            int type = TubeType(tier);
            for (int i = 0; i < Math.Min(50, player.inventory.Length); i++)
                if (player.inventory[i].type == type && player.inventory[i].stack > 0)
                    return i;
            return -1;
        }

        private static int FindSaleTier(Player player)
        {
            for (int tier = 1; tier <= 3; tier++)
                if (FindTube(player, tier) >= 0)
                    return tier;
            return -1;
        }

        private static int FindGoldSpace(Player player, int tubeSlot, int price)
        {
            // Normal inventory and coin slots only. Prefer existing compatible stacks.
            for (int i = 0; i < Math.Min(54, player.inventory.Length); i++)
            {
                Item item = player.inventory[i];
                if (item.type == ItemID.GoldCoin && item.stack > 0 && item.maxStack - item.stack >= price)
                    return i;
            }
            for (int i = 0; i < Math.Min(54, player.inventory.Length); i++)
                if (player.inventory[i].IsAir || (i == tubeSlot && player.inventory[i].stack == 1))
                    return i;
            return -1;
        }

        private static string SellTube(Player player, int tier)
        {
            int tubeSlot = FindTube(player, tier);
            if (tubeSlot < 0)
                return "SaleUnavailable";
            int price = GoldPrice(tier);
            int goldSlot = FindGoldSpace(player, tubeSlot, price);
            if (goldSlot < 0)
                return "TradeInventoryFull";
            Item tube = player.inventory[tubeSlot];
            Item destination = player.inventory[goldSlot];
            int tubeStack = tube.stack;
            int goldStack = destination.stack;
            int goldType = destination.type;
            // Respect consume vetoes and recheck all reserved slots before writing inventory.
            if (!ItemLoader.ConsumeItem(tube, player))
                return "SaleUnavailable";
            if (!CanTrade(player) || !TierComplete(tier) ||
                !ReferenceEquals(player.inventory[tubeSlot], tube) || tube.type != TubeType(tier) || tube.stack != tubeStack ||
                !ReferenceEquals(player.inventory[goldSlot], destination) || destination.type != goldType || destination.stack != goldStack ||
                FindGoldSpace(player, tubeSlot, price) != goldSlot)
                return "SaleUnavailable";
            Item coins = new Item(ItemID.GoldCoin, price);
            if (--tube.stack == 0)
                tube.TurnToAir();
            if (goldType == ItemID.GoldCoin && goldStack > 0)
                destination.stack += price;
            else
                player.inventory[goldSlot] = coins;
            return "SaleComplete";
        }

        public override void SetChatButtons(ref string button, ref string button2)
        {
            if (showTradeMenu)
            {
                button = Language.GetTextValue("Mods.AlchemistNPCRebornAgain.TinkererButton2");
                button2 = selectedTradeTier == 0
                    ? Language.GetTextValue(Mod.GetLocalizationKey("TinkererReward"))
                    : Language.GetTextValue(Mod.GetLocalizationKey("TinkererSellTube"), selectedTradeTier, GoldPrice(selectedTradeTier));
                return;
            }
            button = Language.GetTextValue("Mods.AlchemistNPCRebornAgain.TinkererButton1");
            button2 = CanClaimReward(Main.LocalPlayer) || FindSaleTier(Main.LocalPlayer) > 0
                ? Language.GetTextValue(Mod.GetLocalizationKey("TinkererCombatTrade"))
                : Language.GetTextValue("Mods.AlchemistNPCRebornAgain.TinkererButton2");
        }

        public override void OnChatButtonClicked(bool firstButton, ref string shopName)
        {
            if (showTradeMenu)
            {
                showTradeMenu = false;
                if (firstButton)
                    shopName = Shop2;
                else
                {
                    string result = selectedTradeTier == 0
                        ? ClaimReward(Main.LocalPlayer)
                        : SellTube(Main.LocalPlayer, selectedTradeTier);
                    Main.npcChatText = Language.GetTextValue(Mod.GetLocalizationKey("Tinkerer" + result));
                }
            }
            else if (firstButton)
                shopName = Shop1;
            else
            {
                selectedTradeTier = CanClaimReward(Main.LocalPlayer) ? 0 : FindSaleTier(Main.LocalPlayer);
                if (selectedTradeTier >= 0)
                    showTradeMenu = true;
                else
                    shopName = Shop2;
            }
        }

        // Blueprint discovery is evaluated when the shop is opened, not at registration.
        private static Condition BlueprintFound(Func<bool> isFound) =>
            new Condition("Mods.AlchemistNPCRebornAgain.TinkererBlueprintRequired", isFound);

        public override void AddShops()
        {
            var shop = new NPCShop(Type, Shop1)
                .Add(new Item(ItemID.Aglet) { shopCustomPrice = 20000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundAglet))
                .Add(new Item(ItemID.AnkletoftheWind) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundAnklet))
                .Add(new Item(ItemID.ClimbingClaws) { shopCustomPrice = 20000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundClimbingClaws))
                .Add(new Item(ItemID.ShoeSpikes) { shopCustomPrice = 30000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundShoeSpikes))
                .Add(new Item(ItemID.HermesBoots) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundHermesBoots))
                .Add(new Item(ItemID.WaterWalkingBoots) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundWWB))
                .Add(new Item(ItemID.FlowerBoots) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundFlowerBoots))
                .Add(new Item(ItemID.IceSkates) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundIceSkates))
                .Add(new Item(ItemID.FlyingCarpet) { shopCustomPrice = 150000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundFlyingCarpet))
                .Add(new Item(ItemID.Tabi) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundTabi))
				.Add(new Item(ItemID.BlackBelt) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundBlackBelt))
                .Add(new Item(ItemID.FrogLeg) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundFrogLeg))
                .Add(new Item(ItemID.JellyfishNecklace) { shopCustomPrice = 30000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundJFNeck))
                .Add(new Item(ItemID.Flipper) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundFlippers))
                .Add(new Item(ItemID.DivingHelmet) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundDivingHelmet))
                .Add(new Item(ItemID.NeptunesShell) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundNeptuneShell))
                .Add(new Item(ItemID.LuckyHorseshoe) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundHorseshoe))
                .Add(new Item(ItemID.ShinyRedBalloon) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundBalloon))
                .Add(new Item(ItemID.CloudinaBottle) { shopCustomPrice = 30000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundCloud))
                .Add(new Item(ItemID.BlizzardinaBottle) { shopCustomPrice = 40000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundBlizzard))
                .Add(new Item(ItemID.SandstorminaBottle) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundSandstorm))
                .Add(new Item(ItemID.BalloonPufferfish) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundPuffer))
                .Add(new Item(ItemID.TsunamiInABottle) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundTsunami))
                .Add(new Item(ItemID.LavaCharm) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundLavaCharm))
                .Add(new Item(ItemID.FlameWakerBoots) { shopCustomPrice = 50000 },
                    Condition.DownedSkeletron)
                .Add(new Item(ItemID.CelestialMagnet) { shopCustomPrice = 200000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundCMagnet))
                .Add(new Item(ItemID.PhilosophersStone) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundPStone))
                .Add(new Item(ItemID.HighTestFishingLine) { shopCustomPrice = 100000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundHTFL))
                .Add(new Item(ItemID.AnglerEarring) { shopCustomPrice = 100000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundAnglerEarring))
                .Add(new Item(ItemID.TackleBox) { shopCustomPrice = 100000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundTackleBox))
                .Add(new Item(ItemID.GoldRing) { shopCustomPrice = 330000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundGoldRing))
                .Add(new Item(ItemID.LuckyCoin) { shopCustomPrice = 330000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundLuckyCoin))
                .Add(new Item(ItemID.DiscountCard) { shopCustomPrice = 330000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundDiscountCard))
				.Add(new Item(ItemID.Shackle) { shopCustomPrice = 30000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundShackle))
				.Add(new Item(ItemID.ObsidianRose) { shopCustomPrice = 150000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundObsidianRose))
                .Add(new Item(ItemType<Items.Misc.MenacingToken>()), Condition.Hardmode)
                .Add(new Item(ItemType<Items.Misc.LuckyToken>()), Condition.Hardmode)
                .Add(new Item(ItemType<Items.Misc.ViolentToken>()), Condition.Hardmode)
                .Add(new Item(ItemType<Items.Misc.WardingToken>()), Condition.Hardmode);
            shop.Register();

            shop = new NPCShop(Type, Shop2)
                .Add(new Item(ItemID.WhiteString) { shopCustomPrice = 30000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundString))
                .Add(new Item(ItemID.GreenCounterweight) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundGreenCW))
                .Add(new Item(ItemID.YoYoGlove) { shopCustomPrice = 500000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundYoyoGlove))
                .Add(new Item(ItemID.Blindfold) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundBlindfold))
                .Add(new Item(ItemID.PocketMirror) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundPMirror))
                .Add(new Item(ItemID.ArmorPolish) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundArmorPolish))
                .Add(new Item(ItemID.Vitamins) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundVitamins))
                .Add(new Item(ItemID.Bezoar) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundBezoar))
                .Add(new Item(ItemID.AdhesiveBandage) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundAdhesiveBandage))
                .Add(new Item(ItemID.FastClock) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundFastClock))
                .Add(new Item(ItemID.TrifoldMap) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundTrifoldMap))
                .Add(new Item(ItemID.Megaphone) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundMegaphone))
                .Add(new Item(ItemID.Nazar) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundNazar))
                .Add(new Item(ItemID.SorcererEmblem) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundSorcE))
                .Add(new Item(ItemID.WarriorEmblem) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundWE))
                .Add(new Item(ItemID.RangerEmblem) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundRE))
                .Add(new Item(ItemID.SummonerEmblem) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundSumE))
                .Add(new Item(ItemID.FeralClaws) { shopCustomPrice = 150000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundFeralClaw))
                .Add(new Item(ItemID.TitanGlove) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundTitanGlove))
                .Add(new Item(ItemID.MagmaStone) { shopCustomPrice = 150000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundMagmaStone))
                .Add(new Item(ItemID.SharkToothNecklace) { shopCustomPrice = 100000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundSharkTooth))
                .Add(new Item(ItemID.MoonCharm) { shopCustomPrice = 300000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundMoonCharm))
                .Add(new Item(ItemID.SunStone) { shopCustomPrice = 350000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundSunStone))
                .Add(new Item(ItemID.MoonStone) { shopCustomPrice = 350000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundMoonStone))
                .Add(new Item(ItemID.RifleScope) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundRifleScope))
                .Add(new Item(ItemID.CobaltShield) { shopCustomPrice = 100000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundCobaltShield))
                .Add(new Item(ItemID.PaladinsShield) { shopCustomPrice = 150000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundPaladinShield))
                .Add(new Item(ItemID.FrozenTurtleShell) { shopCustomPrice = 350000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundFrozenTurtleShell))
                .Add(new Item(ItemID.PutridScent) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundPutridScent))
                .Add(new Item(ItemID.FleshKnuckles) { shopCustomPrice = 250000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundFleshKnuckles))
                .Add(new Item(ItemID.MagicQuiver) { shopCustomPrice = 200000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundMagicQuiver))
                .Add(new Item(ItemID.PanicNecklace) { shopCustomPrice = 50000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundPanicNecklace))
                .Add(new Item(ItemID.CrossNecklace) { shopCustomPrice = 100000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundCrossNecklace))
                .Add(new Item(ItemID.StarCloak) { shopCustomPrice = 150000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundStarCloak))
                .Add(new Item(ItemID.HerculesBeetle) { shopCustomPrice = 330000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundHerculesBeetle))
                .Add(new Item(ItemID.PygmyNecklace) { shopCustomPrice = 330000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundPygmyNecklace))
                .Add(new Item(ItemID.NecromanticScroll) { shopCustomPrice = 330000 }, BlueprintFound(() => AlchemistNPCRebornWorld.foundNecromanticScroll));
            shop.Register();
        }
    }
}
