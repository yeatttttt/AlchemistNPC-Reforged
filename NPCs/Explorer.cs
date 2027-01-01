using System.Linq;
using Terraria;
using Terraria.Audio;
using Terraria.ID;
using Terraria.ModLoader;
using static Terraria.ModLoader.ModContent;
using Terraria.Localization;
using System;
using Microsoft.Xna.Framework;
using Terraria;
using Terraria.Audio;
using Terraria.ID;
using Terraria.ModLoader;
using Terraria.Localization;
using System.Collections.Generic;
using AlchemistNPCRebornAgain.Extensions;
using Terraria.GameContent.Bestiary;
using Terraria.GameContent.Personalities;

namespace AlchemistNPCRebornAgain.NPCs
{
    [AutoloadHead]
    public class Explorer : ModNPC
    {
        // Only the recipe actually displayed to the current single-player client may be claimed.
        private int displayedResearch;
        private Player displayedResearchPlayer;

        public override string Texture
        {
            get { return "AlchemistNPCRebornAgain/NPCs/Explorer"; }
        }

        public override void SetStaticDefaults()
        {
            Main.npcFrameCount[NPC.type] = 23;
            NPCID.Sets.AttackFrameCount[NPC.type] = 4;
            NPCID.Sets.DangerDetectRange[NPC.type] = 500;
            NPCID.Sets.AttackType[NPC.type] = 1;
            NPCID.Sets.AttackTime[NPC.type] = 20;
            NPCID.Sets.AttackAverageChance[NPC.type] = 30;
            NPCID.Sets.HatOffsetY[NPC.type] = -4;
            NPC.netUpdate = true;


            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Names.Elizabeth"), () => "Elizabeth");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Names.Dora"), () => "Dora");

            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Create1"), () => "Create #1");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Create2"), () => "Create #2");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Create3"), () => "Create #3");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Create4"), () => "Create #4");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Create5"), () => "Create #5");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Create6"), () => "Create #6");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Create7"), () => "Create #7");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Create8"), () => "Create #8");

            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A1"), () => "So, were my notes of any use to you?");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A2"), () => "I know about special materials which can help you.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A3"), () => "You want to try Blade with power of Determination? Just make Extractor and get some Soul Essences and Hate Vials.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A4"), () => "''There's a legendary yoyo known as the Sasscade.''... I am pretty sure you heard about that before. But I know how you can get it.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A5"), () => "If you want to take part in my researches, then grab my notes and check if you can help. All results will belong to you.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A6"), () => "Luckily, I get my Interdimensional Casket with me, so I can make potions. My inventions, of course.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A7"), () => "Celestial's Particles are pretty interesting... You can use them for crafting some special accessories and equipment or simply for making Celestial Fragments.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A8"), () => "If you've already found the Otherworldly Amulet, then you can ask ");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A9"), () => " to sell Celestial Fragments.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A10"), () => "That was the most powerful and dangerous creature in the jungle, but you killed it. Does that mean that you are now the most dangerous creature in the jungle?");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A11"), () => "Otherworldly Amulet has much more uses than you ever thought... It could help Alchemist to make Celestial's Particles, it could summon mount Poro for you and it is required for making Autoinjector or Watcher Amulet.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A12"), () => "If you managed to create Watcher Amulet, then you could buy Flask of Rainbows from Young Brewer. It is a very powerful imbuement, which can help you overcome great enemies.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A13"), () => "I once met a man that traveled on top an alicorn. He looked truly FABulous!");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A14"), () => "Can you bring me the Unicorn for examination? I am sure that your bug net is strong enough for that.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A15"), () => "Messing with the quantic shroud is no fun-time business, hero. Be careful when choosing what power to pick on.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A16"), () => "The time-space continuum is possibly the worst combination in this existance: both a delicate but mastercrafted estructure in a skillfully achieved but pathetically fragile balance and at the same time an absolute and undeniable force of nature that posseses total control of our everything and composes what we call ''reality and fiction'', volatile as you wouldn't believe.");
            Language.GetOrRegister(Mod.GetLocalizationKey("NPC.Explorer.Text.A17"), () => "Take it from someone with experience on it, friend: ''A flying giant divine cosmic worm of the heavens of who-damn-knows-what-deities is the most normal thing you'll find out there compared to what lurks in the darkness of deep space.''");
            

            NPCID.Sets.NPCBestiaryDrawModifiers drawModifiers = new NPCID.Sets.NPCBestiaryDrawModifiers { Velocity = -1f, Direction = -1 };
            NPCID.Sets.NPCBestiaryDrawOffset.Add(Type, drawModifiers);

            NPC.Happiness.SetNPCAffection(NPCID.Guide, AffectionLevel.Love);
            NPC.Happiness.SetNPCAffection(NPCID.TaxCollector, AffectionLevel.Hate);
        }

        public override List<string> SetNPCNameList() => new List<string>()
        {
            Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Names.Elizabeth")),
            Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Names.Dora"))
        };

        public override void SetBestiary(BestiaryDatabase database, BestiaryEntry bestiaryEntry)
        {
            bestiaryEntry.Info.AddRange(new IBestiaryInfoElement[]
            {
                BestiaryDatabaseNPCsPopulator.CommonTags.SpawnConditions.Biomes.Surface,
                new FlavorTextBestiaryInfoElement(Mod.GetLocalizationKey("Bestiary.Explorer"))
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
            NPC.defense = 500;
            NPC.lifeMax = 500;
            NPC.HitSound = SoundID.NPCHit1;
            NPC.DeathSound = SoundID.NPCDeath1;
            NPC.knockBackResist = 0.5f;
            AnimationType = NPCID.Mechanic;
        }

        public override bool CanTownNPCSpawn(int numTownNPCs) => false;


        public override void TownNPCAttackStrength(ref int damage, ref float knockback)
        {
            damage = 100;
            knockback = 16f;
        }

        public override void TownNPCAttackCooldown(ref int cooldown, ref int randExtraCooldown)
        {
            cooldown = 15;
            randExtraCooldown = 5;
        }

        public override void TownNPCAttackProj(ref int projType, ref int attackDelay)
        {
            projType = ProjectileID.MoonlordBullet;
            attackDelay = 5;
        }

        public override void TownNPCAttackProjSpeed(ref float multiplier, ref float gravityCorrection, ref float randomOffset)
        {
            multiplier = 32f;
        }

        //public override void DrawTownAttackGun(ref float scale, ref Item item, ref int closeness) //Allows you to customize how this town NPC's weapon is drawn when this NPC is shooting (this NPC must have an attack type of 1). Scale is a multiplier for the item's drawing size, item is the ID of the item to be drawn, and closeness is how close the item should be drawn to the NPC.
        //{
        //	scale = 1f;
        //	closeness = 15;
        //	item = ModContent.ItemType<AlchemistNPCReborn.Items.Weapons.Nyx>();
        //}

        public override string GetChat()
        {
            //npc chat

            
            int Operator = NPC.FindFirstNPC(ModContent.NPCType<NPCs.Operator>());
            if (Operator >= 0 && Main.rand.Next(4) == 0)
            {
                return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A8")) + Main.npc[Operator].GivenName + Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A9"));
            }

            
            if (ExternalModCache.findMod("CalamityMod", out var Calamity))
            {
                if ((bool)Calamity.Call("Downed", "dog") && Main.rand.NextBool(10))
                {
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A17"));
                }
            }

            switch (Main.rand.Next(14))
            {
                case 0:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A1"));
                case 1:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A2"));
                case 2:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A3"));
                case 3:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A4"));
                case 4:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A5"));
                case 5:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A6"));
                case 6:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A7"));
                case 7:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A11"));
                case 8:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A12"));
                case 9:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A13"));
                case 10:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A14"));
                case 11:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A15"));
                case 12:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A16"));
                default:
                    return Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Text.A10"));
            }
        }

        private sealed class ResearchTrade
        {
            public readonly int Number, Output;
            public readonly int[] Inputs;
            public ResearchTrade(int number, int output, params int[] inputs)
            {
                Number = number;
                Output = output;
                Inputs = inputs;
            }
        }

        // Preserve the eight existing exchange recipes: one of each input for one result.
        private static ResearchTrade[] ResearchTrades() => new[]
        {
            new ResearchTrade(1, ModContent.ItemType<Items.Weapons.Sasscade>(), ItemID.Terrarian, ModContent.ItemType<Items.Materials.AlchemicalBundle>(), ItemID.RodofDiscord, ItemID.YoyoBag, ModContent.ItemType<Items.Notes.ResearchNote1>()),
            new ResearchTrade(2, ModContent.ItemType<Items.Weapons.MagicWand>(), ItemID.RainbowRod, ItemID.LastPrism, ItemID.AngelWings, ItemID.ButterflyDust, ModContent.ItemType<Items.Summoning.CaughtUnicorn>(), ModContent.ItemType<Items.Notes.ResearchNote2>()),
            new ResearchTrade(3, ModContent.ItemType<Items.Weapons.QuantumDestabilizer>(), ItemID.ChargedBlasterCannon, ItemID.HeatRay, ModContent.ItemType<Items.Materials.AlchemicalBundle>(), ItemID.SniperScope, ModContent.ItemType<Items.Notes.ResearchNote3>()),
            new ResearchTrade(4, ModContent.ItemType<Items.Weapons.EyeOfJudgement>(), ModContent.ItemType<Items.Materials.AlchemicalBundle>(), ItemID.SkeletronTrophy, ModContent.ItemType<Items.Materials.HateVial>(), ModContent.ItemType<Items.RainbowFlask>(), ModContent.ItemType<Items.Notes.ResearchNote4>()),
            new ResearchTrade(5, ModContent.ItemType<Items.Weapons.PandoraPF422>(), ItemID.PiranhaGun, ModContent.ItemType<Items.Materials.AlchemicalBundle>(), ModContent.ItemType<Items.RainbowFlask>(), ItemID.MoonStone, ModContent.ItemType<Items.Notes.ResearchNote5>()),
            new ResearchTrade(6, ModContent.ItemType<Items.Weapons.Akumu>(), ItemID.DeathSickle, ModContent.ItemType<Items.Materials.HateVial>(), ModContent.ItemType<Items.Materials.AlchemicalBundle>(), ItemID.CelestialStone, ModContent.ItemType<Items.Notes.ResearchNote6>()),
            new ResearchTrade(7, ModContent.ItemType<Items.Weapons.PortalGun>(), ItemID.PortalGun, ModContent.ItemType<Items.Materials.AlchemicalBundle>(), ItemID.MoonlordTurretStaff, ItemID.REK, ModContent.ItemType<Items.Notes.ResearchNote7>()),
            new ResearchTrade(8, ModContent.ItemType<Items.Weapons.TurretStaff>(), ItemID.PortalGun, ItemID.CompanionCube, ItemID.DD2FlameburstTowerT3Popper, ModContent.ItemType<Items.Notes.ResearchNote8>())
        };

        private static bool IsResearchPlayer(Player player) =>
            Main.netMode == NetmodeID.SinglePlayer && player != null &&
            player == Main.LocalPlayer && player.active && !player.dead;

        private static bool TryPlanResearch(Item[] inventory, ResearchTrade trade, out int[] slots, out int destination)
        {
            slots = null;
            destination = -1;
            if (inventory == null || trade == null || trade.Number < 1 || trade.Number > 8 ||
                trade.Output <= 0 || trade.Inputs.Length == 0 || trade.Inputs.Contains(trade.Output) ||
                trade.Inputs.Any(type => type <= 0) || trade.Inputs.Distinct().Count() != trade.Inputs.Length)
                return false;
            int limit = Math.Min(50, inventory.Length);
            slots = new int[trade.Inputs.Length];
            for (int i = 0; i < slots.Length; i++)
            {
                slots[i] = Array.FindIndex(inventory, 0, limit, item =>
                    item != null && !item.IsAir && item.type == trade.Inputs[i] && item.stack > 0);
                if (slots[i] < 0)
                    return false;
            }

            // Prefer a free inventory slot, otherwise one deliberately freed by the exchange.
            destination = Array.FindIndex(inventory, 0, limit, item => item != null && item.IsAir);
            if (destination < 0)
                destination = slots.FirstOrDefault(slot => inventory[slot].stack == 1, -1);
            return destination >= 0;
        }

        private static ResearchTrade FindResearchTrade(Item[] inventory)
        {
            // Legacy SetChatButtons overwrote the label in ascending order, so the highest wins.
            return ResearchTrades().Reverse().FirstOrDefault(trade =>
                TryPlanResearch(inventory, trade, out _, out _));
        }

        private static bool ExchangeResearch(Player player, ResearchTrade trade)
        {
            if (!IsResearchPlayer(player))
                return false;
            Item[] inventory = player.inventory;
            if (!TryPlanResearch(inventory, trade, out int[] slots, out int destination))
                return false;

            Item[] inputs = slots.Select(slot => inventory[slot]).ToArray();
            int[] stacks = inputs.Select(item => item.stack).ToArray();
            Item destinationBefore = inventory[destination];
            int destinationType = destinationBefore.type;
            int destinationStack = destinationBefore.stack;
            // Prepare independent item objects and run all consume hooks before our first write.
            Item output = new Item(trade.Output);
            if (output.IsAir || output.type != trade.Output || output.stack != 1)
                return false;
            // Only spent slots need replacement. Retain the identity and arbitrary metadata
            // of partially consumed items, including modifications made by consume hooks.
            Item[] emptySlots = inputs.Select(item => item.stack == 1 ? new Item() : null).ToArray();

            bool InputsUnchanged()
            {
                if (!IsResearchPlayer(player) || !ReferenceEquals(player.inventory, inventory))
                    return false;
                for (int i = 0; i < inputs.Length; i++)
                    if (!ReferenceEquals(inventory[slots[i]], inputs[i]) ||
                        inputs[i].type != trade.Inputs[i] || inputs[i].stack != stacks[i])
                        return false;
                return ReferenceEquals(inventory[destination], destinationBefore) &&
                    destinationBefore.type == destinationType && destinationBefore.stack == destinationStack;
            }

            try
            {
                for (int i = 0; i < inputs.Length; i++)
                    if (!InputsUnchanged() || !ItemLoader.ConsumeItem(inputs[i], player))
                        return false;
            }
            catch (Exception)
            {
                // A failed external consume hook must not grant a reward or decrement our inputs.
                return false;
            }
            if (!InputsUnchanged())
                return false;

            // Scalar/array assignments only: nothing fallible runs after mutation starts.
            for (int i = 0; i < slots.Length; i++)
            {
                if (stacks[i] == 1)
                    inventory[slots[i]] = emptySlots[i];
                else
                    inputs[i].stack = stacks[i] - 1;
            }
            inventory[destination] = output;
            return true;
        }

        public override void SetChatButtons(ref string button, ref string button2)
        {
            button = Language.GetTextValue("LegacyInterface.28");
            button2 = "";
            displayedResearch = 0;
            displayedResearchPlayer = null;
            if (Main.netMode != NetmodeID.SinglePlayer)
                return;
            Player player = Main.LocalPlayer;
            if (!IsResearchPlayer(player))
                return;
            ResearchTrade trade = FindResearchTrade(player.inventory);
            if (trade != null)
            {
                displayedResearch = trade.Number;
                displayedResearchPlayer = player;
                button2 = Language.GetTextValue(Mod.GetLocalizationKey("NPC.Explorer.Create" + trade.Number));
            }
        }

        public override void AddShops()
        {
            new NPCShop(Type, "Shop").Register(); // empty shop we will fill this with the modifyactiveshop!
        }

        private static void addModItemToShop(Mod sourceMod, string id, int cost, ref Item[] items, ref int nextSlot)
        {
            if (ExternalModCache.GetOrCreateModItem(sourceMod, id, out var item) && item != null)
            {
                items[nextSlot].type = (item.Type);
                items[nextSlot].shopCustomPrice = cost;
                nextSlot += 1;
            }
        }


        public override void OnChatButtonClicked(bool firstButton, ref string shop)
        {
            if (firstButton)
            {
                displayedResearch = 0;
                displayedResearchPlayer = null;
                shop = "Shop";
                return;
            }

            int number = displayedResearch;
            Player player = displayedResearchPlayer;
            displayedResearch = 0;
            displayedResearchPlayer = null;
            if (!IsResearchPlayer(player) || number < 1 || number > 8)
                return;
            ResearchTrade trade = ResearchTrades()[number - 1];
            // Revalidate this exact displayed recipe, never another newly eligible exchange.
            ExchangeResearch(player, trade);
        }

        public override void ModifyActiveShop(string shopName, Item[] items)
        {
            // An empty registered shop supplies null slots, not initialized Items.
            // Populate fully constructed entries and never repeat ammo for duplicate weapons.
            int nextSlot = 0;
            void Add(int type, int? customPrice = null)
            {
                if (nextSlot >= items.Length)
                    return;
                items[nextSlot++] = new Item(type) { shopCustomPrice = customPrice };
            }

            Add(ModContent.ItemType<Items.ExplorersBrew>(), 250000);
            Add(ModContent.ItemType<Items.PerfectDiscordPotion>(), 330000);
            Add(ModContent.ItemType<Items.Misc.GlobalTeleporterUp>());
            Add(ModContent.ItemType<Items.Materials.ChromaticCrystal>(), 500000);
            Add(ModContent.ItemType<Items.Materials.NyctosythiaCrystal>(), 500000);
            Add(ModContent.ItemType<Items.Materials.SunkroveraCrystal>(), 500000);
            Add(ModContent.ItemType<Items.Notes.ResearchNote1>());
            Add(ModContent.ItemType<Items.Notes.ResearchNote2>());
            Add(ModContent.ItemType<Items.Notes.ResearchNote3>());
            Add(ModContent.ItemType<Items.Notes.ResearchNote4>());
            Add(ModContent.ItemType<Items.Notes.ResearchNote5>());
            Add(ModContent.ItemType<Items.Notes.ResearchNote6>());
            Add(ModContent.ItemType<Items.Notes.ResearchNote7>());
            Add(ModContent.ItemType<Items.Notes.ResearchNote8>());
            Player player = Main.LocalPlayer;
            if (player.active)
            {
                if (player.HasItem(ModContent.ItemType<Items.Weapons.QuantumDestabilizer>()))
                    Add(ModContent.ItemType<Items.Weapons.EnergyCell>());
                if (player.HasItem(ModContent.ItemType<Items.Weapons.Tritantrum>()))
                    Add(ModContent.ItemType<Items.Weapons.PlasmaRound>());
                if (player.HasItem(ModContent.ItemType<Items.Weapons.ChaingunMeatGrinder>()))
                    Add(ModContent.ItemType<Items.Weapons.MGB>());
                if (player.HasItem(ModContent.ItemType<Items.Weapons.PortalGun>()) || player.HasItem(ModContent.ItemType<Items.Weapons.OverloadedPortalGun>()))
                    Add(ModContent.ItemType<Items.Weapons.EnergyCapsule>());
            }
            Add(ModContent.ItemType<Items.Summoning.RealityPiercer>());
        }
    }
}
