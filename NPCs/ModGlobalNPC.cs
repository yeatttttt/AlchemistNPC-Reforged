using System.Linq;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Microsoft.Xna.Framework.Input;
using ReLogic.Utilities;
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using Terraria.Audio;
using Terraria.DataStructures;
using Terraria.Enums;
using Terraria.GameContent;
using Terraria.GameContent.Achievements;
using Terraria.GameContent.Events;
using Terraria.GameContent.Tile_Entities;
using Terraria.GameContent.UI;
using Terraria.GameInput;
using Terraria.Graphics.Capture;
using Terraria.Graphics.Effects;
using Terraria.Graphics.Shaders;
using Terraria.ID;
using Terraria.IO;
using Terraria.Localization;
using Terraria.ObjectData;
using Terraria.Social;
using Terraria.UI;
using Terraria.UI.Chat;
using Terraria.UI.Gamepad;
using Terraria.Utilities;
using Terraria.WorldBuilding;
using Terraria;
using Terraria.Audio;
using Terraria.ModLoader;
using static Terraria.ModLoader.ModContent;
using Terraria.ModLoader.IO;
using Terraria.GameContent.ItemDropRules;
using AlchemistNPCRebornAgain;
using AlchemistNPCRebornAgain.Extensions;
using AlchemistNPCRebornAgain.Extensions.SubMods;

namespace AlchemistNPCRebornAgain.NPCs
{
    public class ModGlobalNPC : GlobalNPC
    {
		public bool banned = false;
		public bool light = false;
		public bool chaos = false;
		public bool electrocute = false;
        public bool corrosion = false;
		public bool justitiapale = false;
		public static int kc = 0;
		public static bool ks = false;
		public static bool ksu = false;
		public static int gr = 0;
		public static bool gu = false;
		public static bool geru = false;
		public bool start = false;
        public bool rainbowdust = false;
		public bool cheat = false;
		public static bool bsu = false;
		public bool i1 = false;
		public bool i2 = false;
		public bool i3 = false;
		public int bc = 0;
		public int bc2 = 0;
		public bool intermission1 = false;
		public bool stop1 = false;
		public bool intermission2 = false;
		public bool stop2 = false;
		public bool phase2 = false;
		public bool phase3 = false;
		public bool twilight = false;
        public override bool InstancePerEntity
        {
            get
            {
                return true;
            }
        }

        public override void ResetEffects(NPC npc)
		{
			banned = false;
			light = false;
			corrosion = false;
			chaos = false;
			rainbowdust = false;
			electrocute = false;
			twilight = false;
			justitiapale = false;
			//N1 = false;
			//N2 = false;
			//N3 = false;
			//N4 = false;
			//N5 = false;
			//N6 = false;
			//N7 = false;
			//N8 = false;
			//N9 = false;
		}

		public override void UpdateLifeRegen(NPC npc, ref int damage)
		{
			/*if (chaos)
			{
				npc.lifeRegen -= 10000 + S*1500;
				if (damage < 999 + S*150)
				{
					damage = 1000 + S*150;
				}
			}
			if (light)
			{
				if (!Main.hardMode)
				{
					npc.lifeRegen -= 5 + C;
					if (damage < 1 + C)
					{
						damage = 1 + C;
					}
				}
				if (Main.hardMode && !NPC.downedMoonlord)
				{
					npc.lifeRegen -= 50 + C*2;
					if (damage < 5 + C)
					{
						damage = 5 + C;
					}
				}
				if (Main.hardMode && NPC.downedMoonlord)
				{
					npc.lifeRegen -= 500 + C*4;
					if (damage < 50 + C*2)
					{
						damage = 50 + C*2;
					}
				}
			}
			if (banned)
			{
				npc.lifeRegen -= 999999;
				if (damage < 9999)
				{
					damage = 9999;
				}
			}
			if (corrosion)
			{
				npc.lifeRegen -= 500;
				if (damage < 49)
				{
					damage = 50;
				}
			}
			if (justitiapale)
			{
				npc.lifeRegen -= 2000;
				if (damage < 199)
				{
					damage = 200;
				}
			}
			if (electrocute)
			{
				npc.lifeRegen -= 1000;
				if (damage < 99)
				{
					damage = 100;
				}
			}*/
			if (twilight)
			{
				npc.lifeRegen -= 5000;
				if (damage < 499)
				{
					damage = 500;
				}
			}
		}

         public override void ModifyActiveShop(NPC npc, string shopName, Item[] items)
        {
            Player player = Main.LocalPlayer;
            if (player.active && player == Main.player[Main.myPlayer])
            {
                if (npc.type == ModContent.NPCType<Tinkerer>())
                {
                    foreach (Item item in items) 
					{
						if (item == null || item.type == ItemID.None) continue;
                        item.shopCustomPrice *= 2;
                    }
                }
                if (npc.type == ModContent.NPCType<Brewer>() ||
                    npc.type == ModContent.NPCType<Alchemist>() ||
                    npc.type == ModContent.NPCType<YoungBrewer>())
                {
                    foreach (Item item in items)
                    {
						if (item == null || item.type == ItemID.None) continue;
                        item.shopCustomPrice *= AlchemistNPCRebornAgain.modConfiguration.PotsPriceMulti;
                        if (ModLoader.TryGetMod("CalamityMod", out Mod Calamity))
                        {
                            if (AlchemistNPCRebornAgain.modConfiguration.RevPrices && CalamityModRevengeance)
                            {
                                item.shopCustomPrice += item.shopCustomPrice / 2;
                            }
                        }
                        if ((player.GetModPlayer<AlchemistNPCRebornPlayer>()).AlchemistCharmTier4)
                        {
                            item.shopCustomPrice -= item.shopCustomPrice / 2;
                        }
                        else if ((player.GetModPlayer<AlchemistNPCRebornPlayer>()).AlchemistCharmTier3)
                        {
                            item.shopCustomPrice -= ((item.shopCustomPrice / 20) * 7);
                        }
                        else if ((player.GetModPlayer<AlchemistNPCRebornPlayer>()).AlchemistCharmTier2)
                        {
                            item.shopCustomPrice -= item.shopCustomPrice / 4;
                        }
                        else if ((player.GetModPlayer<AlchemistNPCRebornPlayer>()).AlchemistCharmTier1)
                        {
                            item.shopCustomPrice -= item.shopCustomPrice / 10;
                        }
                    }
                }
            }
            // IMPLEMENT WHEN WEAKREFERENCES FIXED
            /*
            if (ModLoader.GetMod("Tremor") != null)
            {
                if (type == ModLoader.GetMod("Tremor").NPCType("Lady Moon"))
                {
                    addModItemToShop(Tremor, "DarkMass", 7500, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "CarbonSteel", 10000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "Doomstone", 25000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "NightmareBar", 25000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "VoidBar", 50000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "AngryShard", 50000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "Phantaplasm", 50000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "ClusterShard", 50000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "DragonCapsule", 50000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "HuskofDusk", 100000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "NightCore", 100000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "GoldenClaw", 100000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "StoneDice", 100000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "ConcentratedEther", 100000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "Squorb", 250000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "ToothofAbraxas", 250000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "CosmicFuel", 1000000, ref shop, ref nextSlot);
                    addModItemToShop(Tremor, "EyeofOblivion", 3000000, ref shop, ref nextSlot);
                }
            }
			*/
        }
         
        public override void SetDefaults(NPC npc)
        {

	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.UgandanKnucklesChat1"), () => "I have a question to ask from you...");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat4"), () => "WHAT? You again? I was already defeated with your help! What else do you want from me?");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat5"), () => "You dared summon me? This is going to be fun!");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat6"), () => "Hey catch this!");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat7"), () => "Do you really think that you would be able to defeat me? That's hilarious!");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat8"), () => "Hey you! Yes, you! I am asking the one who is controlling this 'puppet'!");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat9"), () => "Enough playing around, now you are gonna die!");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat10"), () => "Madness is unleashed!");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat11"), () => "You are starting to annoy me, worm!");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat12"), () => "Don't start thinking you're safe behind that screen...");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat13"), () => "I will come to your dreams and will turn them into the horrible nightmare!");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat14"), () => "I will not get defeated again!");
	        Language.GetOrRegister(Mod.GetLocalizationKey("GlobalNPC.Chat.BillCipherChat15"), () => "Prepare to suffer!");

            if (npc.type == NPCID.DungeonGuardian)
                NPCID.Sets.MPAllowedEnemies[NPCID.DungeonGuardian] = true;
            if (NPC.downedMoonlord && (npc.type == NPCID.Steampunker || npc.type == NPCID.Wizard || npc.type == NPCID.Guide || npc.type == NPCID.Nurse || npc.type == NPCID.Demolitionist || npc.type == NPCID.Merchant || npc.type == NPCID.DyeTrader || npc.type == NPCID.Dryad || npc.type == NPCID.DD2Bartender || npc.type == NPCID.ArmsDealer || npc.type == NPCID.Stylist || npc.type == NPCID.Painter || npc.type == NPCID.Angler || npc.type == NPCID.GoblinTinkerer || npc.type == NPCID.WitchDoctor || npc.type == NPCID.Clothier || npc.type == NPCID.Mechanic || npc.type == NPCID.PartyGirl || npc.type == NPCID.TaxCollector || npc.type == NPCID.Truffle || npc.type == NPCID.Pirate || npc.type == NPCID.Cyborg || npc.type == NPCID.SantaClaus))
				npc.lifeMax = 500;
            if (NPC.downedMoonlord && (npc.type == ModContent.NPCType<Alchemist>() || npc.type == ModContent.NPCType<Brewer>() || npc.type == ModContent.NPCType<YoungBrewer>() || npc.type == ModContent.NPCType<Jeweler>() || npc.type == ModContent.NPCType<Architect>() || npc.type == ModContent.NPCType<Musician>() || npc.type == ModContent.NPCType<Tinkerer>()|| npc.type == ModContent.NPCType<Explorer>()))
				npc.lifeMax = 500;
            
            if (npc.type == NPCID.Unicorn)
			{
				Main.npcCatchable[npc.type] = true;
				npc.catchItem = (short)ModContent.ItemType<Items.Summoning.CaughtUnicorn>();
			}
            if (npc.type == ModContent.NPCType<Alchemist>())
            {
                Main.npcCatchable[npc.type] = true;
                npc.catchItem = (short)ModContent.ItemType<Items.Summoning.AlchemistHorcrux>();
            }
            if (npc.type == ModContent.NPCType<Brewer>())
            {
                Main.npcCatchable[npc.type] = true;
                npc.catchItem = (short)ModContent.ItemType<Items.Summoning.BrewerHorcrux>();
            }
            if (npc.type == ModContent.NPCType<Architect>())
            {
                Main.npcCatchable[npc.type] = true;
                npc.catchItem = (short)ModContent.ItemType<Items.Summoning.ArchitectHorcrux>();
            }
            if (npc.type == ModContent.NPCType<Jeweler>())
            {
                Main.npcCatchable[npc.type] = true;
                npc.catchItem = (short)ModContent.ItemType<Items.Summoning.JewelerHorcrux>();
            }
			if (npc.type == ModContent.NPCType<Explorer>())
            {
                Main.npcCatchable[npc.type] = true;
                npc.catchItem = (short)ModContent.ItemType<Items.Summoning.RealityPiercer>();
            }
            if (npc.type == ModContent.NPCType<Operator>())
            {
                Main.npcCatchable[npc.type] = true;
                npc.catchItem = (short)ModContent.ItemType<Items.Summoning.APMC>();
            }
            if (npc.type == ModContent.NPCType<Musician>())
            {
                Main.npcCatchable[npc.type] = true;
                npc.catchItem = (short)ModContent.ItemType<Items.Summoning.MusicianHorcrux>();
            }
			if (npc.type == ModContent.NPCType<OtherworldlyPortal>())
            {
                Main.npcCatchable[npc.type] = true;
                npc.catchItem = (short)ModContent.ItemType<Items.Summoning.NotesBook>();
            }
            if (npc.type == ModContent.NPCType<Tinkerer>())
            {
                Main.npcCatchable[npc.type] = true;
                npc.catchItem = (short)ModContent.ItemType<Items.Summoning.TinkererHorcrux>();
            }
        }
		
		public override void ModifyHitNPC(NPC npc, NPC target, ref NPC.HitModifiers modifiers)
		{
			if (npc.type == ModContent.NPCType<Knuckles>())
			{
				var pl = Player.FindClosest(npc.position, npc.width, npc.height);
				if (pl <= 0) return;
				
				Player player = Main.player[pl];
				if (player.HeldItem.type == ItemID.SlapHand)
				{
					modifiers.Defense *= 0;
					npc.life = 1;
				}
				return;
			}
		}
		
		public override void AI(NPC npc)
		{
			Player player = Main.player[(int)Player.FindClosest(npc.position, npc.width, npc.height)];
			if (npc.type == ModContent.NPCType<Knuckles>())
			{
				if (!start)
				{
					npc.position.Y = player.position.Y - 350;
					npc.position.X = player.position.X;
					start = true;
				}
				if (ks == false)
				{
					kc++;
				}
				if (kc == 2)
				{
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.UgandanKnucklesChat1"), 255, 255, 255);
				}
				if (kc < 180)
				{
					npc.velocity.X = 0f;
					npc.velocity.Y = 0f;
					npc.dontTakeDamage = true;
				}
				if (kc == 180)
				{
					Main.NewText("DEW U NO DE WEI?", 255, 0, 0);
					ks = true;
					npc.dontTakeDamage = false;
					kc++;
				}
			}

			if (npc.type == ModContent.NPCType<GameError>())
			{
				if (!start)
				{
					npc.position.Y = player.position.Y - 350;
					npc.position.X = player.position.X;
					start = true;
				}
				if (gu == false)
				{
					gr++;
				}
				if (gr == 2)
				{
					Main.NewText("*$%7#74213!#34%$@", 255, 255, 255);
				}
				if (gr < 180)
				{
					npc.velocity.X = 0f;
					npc.velocity.Y = 0f;
					npc.dontTakeDamage = true;
				}
				if (gr == 180)
				{
					Main.NewText(":JLSJFOWEP:FJDS:M;vkf,o[irgt]", 255, 0, 0);
					gu = true;
					npc.dontTakeDamage = false;
					gr++;
				}
			}
			
			if (npc.type == ModContent.NPCType<NPCs.BillCipher>())
			{
				if (npc.life == npc.lifeMax && !start && player.name != "Bill")
				{
					npc.position.Y = player.position.Y - 300;
					npc.position.X = player.position.X;
					if (player.name == "Dipper" || player.name == "Mabel" || player.name == "Stanford" || player.name == "Stanlee" || player.name == "Stan")
					{
						Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat4"), 10, 255, 10);	
					}
					else
					{
						Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat5"), 10, 255, 10);
					}
					start = true;
				}
				var source = npc.GetSource_FromAI();
				if (npc.life <= npc.lifeMax*0.6f && !i1)
				{
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat6"), 10, 255, 10);
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("VoodooDoll").Type);
					i1 = true;
				}
				if (npc.life <= npc.lifeMax*0.4f && !i2)
				{
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat6"), 10, 255, 10);
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("ScreamingHead").Type);
					i2 = true;
				}
				if (npc.life <= npc.lifeMax*0.2f && !i3)
				{
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat6"), 10, 255, 10);
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("CursedMirror").Type);
					i3 = true;
				}
				if (npc.life <= (npc.lifeMax - npc.lifeMax/4) && !intermission1 && !stop1)
				{
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat7"), 30, 255, 30);
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat8"), 30, 255, 30);
					npc.dontTakeDamage = true;
					intermission1 = true;
				}
				if (intermission1 && !stop1)
				{
					npc.velocity.X = 0f;
					npc.velocity.Y = 0f;
					bc++;
					if (bc >= 300)
					{
						npc.life += 50000;
						npc.HealEffect(50000, true);
						npc.dontTakeDamage = false;
						stop1 = true;
						intermission1 = false;
					}
				}
				if (npc.life <= npc.lifeMax/2 && !phase2)
				{
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat9"), 150, 100, 30);
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat10"), 150, 100, 30);
					phase2 = true;
					for (int index1 = 0; index1 < 30; ++index1)
					{
					float X = npc.Center.X + Main.rand.Next(-2500, 2500);
					float Y = npc.Center.Y + Main.rand.Next(-2500, 2500);
					Projectile.NewProjectile(((Entity) npc).GetSource_FromThis((string) null),X, Y, 0f, 0f, Mod.Find<ModProjectile>("Madness").Type, 200, 0, Main.myPlayer);
					}
				}
				if (npc.life <= npc.lifeMax/4 && !intermission2 && !stop2)
				{
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat11"), 210, 50, 20);
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat12"), 210, 50, 20);
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat13"), 210, 50, 10);
					npc.dontTakeDamage = true;
					intermission2 = true;
				}
				if (intermission2 && !stop2)
				{
					npc.velocity.X = 0f;
					npc.velocity.Y = 0f;
					bc2++;
					if (bc2 >= 300)
					{
						npc.life += 50000;
						npc.HealEffect(50000, true);
						npc.dontTakeDamage = false;
						stop2 = true;
						intermission2 = false;
					}
				}
				if (npc.life <= npc.lifeMax*0.15f && !phase3)
				{
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat14"), 255, 0, 0);
					Main.NewText(Language.GetTextValue("Mods.AlchemistNPCRebornAgain.BillCipherChat15"), 255, 0, 0);
					phase3 = true;
				}
			}
			
		}

        public override void TownNPCAttackStrength(NPC npc, ref int damage, ref float knockback)
        {
            if (npc.type == NPCID.Steampunker || npc.type == NPCID.Wizard || npc.type == NPCID.Guide || npc.type == NPCID.Nurse || npc.type == NPCID.Demolitionist || npc.type == NPCID.Merchant || npc.type == NPCID.DyeTrader || npc.type == NPCID.Dryad || npc.type == NPCID.DD2Bartender || npc.type == NPCID.ArmsDealer || npc.type == NPCID.Stylist || npc.type == NPCID.Painter || npc.type == NPCID.Angler || npc.type == NPCID.GoblinTinkerer || npc.type == NPCID.WitchDoctor || npc.type == NPCID.Clothier || npc.type == NPCID.Mechanic || npc.type == NPCID.PartyGirl || npc.type == NPCID.TaxCollector || npc.type == NPCID.Truffle || npc.type == NPCID.Pirate || npc.type == NPCID.Cyborg || npc.type == NPCID.SantaClaus)
            {
                if (Main.hardMode && !NPC.downedMoonlord)
                {
                    damage += 20;
                }
                if (NPC.downedMoonlord)
                {
                    damage = 100;
                }
            }
        }

        public override void TownNPCAttackCooldown(NPC npc, ref int cooldown, ref int randExtraCooldown)
        {
            if (npc.type == NPCID.Steampunker)
            {
                if (NPC.downedMoonlord)
                {
                    cooldown = 4;
                    randExtraCooldown = 4;
                }
            }
            if (npc.type == NPCID.Steampunker)
            {
                if (NPC.downedMoonlord)
                {
                    cooldown = 3;
                    randExtraCooldown = 3;
                }
            }
            if (npc.type == NPCID.Guide)
            {
                if (NPC.downedMoonlord)
                {
                    cooldown = 3;
                }
            }
        }

        public override void TownNPCAttackProj(NPC npc, ref int projType, ref int attackDelay)
        {
            if (npc.type == NPCID.ArmsDealer)
            {
                if (NPC.downedMoonlord)
                {
                    attackDelay = 4;
                    projType = ProjectileID.MoonlordBullet;
                }
            }
            if (npc.type == NPCID.Steampunker)
            {
                if (NPC.downedMoonlord)
                {
                    attackDelay = 3;
                    projType = ProjectileID.MoonlordBullet;
                }
            }
            if (npc.type == NPCID.Cyborg)
            {
                if (NPC.downedMoonlord)
                {
                    attackDelay = 3;
                    projType = ProjectileID.RocketSnowmanI;
                }
            }
            if (npc.type == NPCID.Wizard)
            {
                if (NPC.downedMoonlord)
                {
                    projType = ProjectileID.CursedFlameFriendly;
                }
            }
            if (npc.type == NPCID.Guide)
            {
                if (NPC.downedMoonlord)
                {
                    projType = ProjectileID.MoonlordArrow;
                }
            }
        }
        
        
        public override void DrawTownAttackGun(NPC npc, ref Texture2D item, ref Rectangle itemFrame, ref float scale, ref int horizontalHoldoutOffset)/* tModPorter Note: closeness is now horizontalHoldoutOffset, use 'horizontalHoldoutOffset = Main.DrawPlayerItemPos(1f, itemtype) - originalClosenessValue' to adjust to the change. See docs for how to use hook with an item type. */
        {
	        if (npc.type == NPCID.ArmsDealer)
	        {
		        if (NPC.downedMoonlord)
		        {
			        item = TextureAssets.Item[ItemID.Megashark].Value;
		        }
	        }
	        if (npc.type == NPCID.Steampunker)
	        {
		        if (NPC.downedMoonlord)
		        {
			        scale = 1f;
			        horizontalHoldoutOffset = 4;
			        item = TextureAssets.Item[ItemID.SDMG].Value;
		        }
	        }
        }

        public override void BuffTownNPC(ref float damageMult, ref int defense)
        {
            if (Main.hardMode && !NPC.downedMoonlord)
            {
                defense += 30;
            }
            if (NPC.downedMoonlord)
            {
                defense += 80;
            }
        }

        public override void DrawEffects(NPC npc, ref Color drawColor)
        {
            for (int k = 0; k < 255; k++)
            {
                Player player = Main.player[k];
                if (player.active && player.HasBuff(ModContent.BuffType<Buffs.GreaterDangersense>()))
                {
                    if (npc.type == 112)
                    {
                        npc.color = new Color(255, 255, 0, 100);
                        Lighting.AddLight(npc.position, 1f, 1f, 0f);
                    }
                }

				if (twilight)
				{
					if (Main.rand.Next(4) < 2)
					{
						int dust = Dust.NewDust(npc.position - new Vector2(2f, 2f), npc.width + 4, npc.height + 4, ModContent.DustType<Dusts.JustitiaPale>(), npc.velocity.X * 0.4f, npc.velocity.Y * 0.4f, 100, default(Color), 3.5f);
						Main.dust[dust].noGravity = true;
						Main.dust[dust].velocity *= 1.8f;
						Main.dust[dust].velocity.Y -= 0.5f;
						if (Main.rand.Next(3) == 0)
						{
							Main.dust[dust].noGravity = false;
							Main.dust[dust].scale *= 0.5f;
						}
					}
				}
            }
        }
        // National Ugandan Treasure is earned by each active player wearing the Pink Guy set.
        private static void DropUgandaDollsForPinkGuyPlayers(NPC npc, IEntitySource source)
        {
            if (npc.type != NPCID.MoonLordCore || Main.netMode == NetmodeID.MultiplayerClient)
                return;

            for (int index = 0; index < Main.maxPlayers; index++)
            {
                Player wearer = Main.player[index];
                if (wearer?.active != true || !wearer.GetModPlayer<AlchemistNPCRebornPlayer>().PGSWear)
                    continue;

                Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height,
                    ItemType<Items.Summoning.KnucklesUgandaDoll>(), 1);
            }
        }

        public override void OnKill(NPC npc)
        {
			var source = npc.GetSource_FromAI();
			Player player = Main.player[Main.myPlayer];

			if (AlchemistNPCRebornWorld.foundAntiBuffMode)
			{
				if (npc.type == NPCID.KingSlime)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.KingSlimeBooster>(), 1);
				}
				if (npc.type == NPCID.EyeofCthulhu)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.EyeOfCthulhuBooster>(), 1);
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.BrokenBooster1>(), 1);
				}
				if (npc.type == NPCID.EaterofWorldsHead && !NPC.AnyNPCs(NPCID.EaterofWorldsTail))
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.EaterOfWorldsBooster>(), 1);
				}
				if (npc.type == NPCID.EaterofWorldsTail && !NPC.AnyNPCs(NPCID.EaterofWorldsHead))
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.EaterOfWorldsBooster>(), 1);
				}
				if (npc.type == NPCID.BrainofCthulhu)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.BrainOfCthulhuBooster>(), 1);
				}
				if (npc.type == NPCID.QueenBee)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.QueenBeeBooster>(), 1);
				}
				if (npc.type == NPCID.SkeletronHead)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.SkeletronBooster>(), 1);
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.BrokenBooster2>(), 1);
				}
				if (npc.type == NPCID.WallofFlesh)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.WoFBooster>(), 1);
				}
				if (npc.type == NPCID.SkeletronPrime)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.PrimeBooster>(), 1);
				}
				if (npc.type == NPCID.Spazmatism && !NPC.AnyNPCs(NPCID.Retinazer))
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.TwinsBooster>(), 1);
				}
				if (npc.type == NPCID.Retinazer && !NPC.AnyNPCs(NPCID.Spazmatism))
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.TwinsBooster>(), 1);
				}
				if (npc.type == NPCID.TheDestroyer)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.DestroyerBooster>(), 1);
				}
				if (npc.type == NPCID.Plantera)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.PlanteraBooster>(), 1);
				}
				if (npc.type == NPCID.Golem)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.GolemBooster>(), 1);
				}
				if (npc.type == NPCID.DukeFishron)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.FishronBooster>(), 1);
				}
				if (npc.type == NPCID.CultistBoss)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.CultistBooster>(), 1);
				}
				if (npc.type == NPCID.MoonLordCore)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.MoonLordBooster>(), 1);
				}
				if (npc.type == NPCID.DD2DarkMageT1 || npc.type == NPCID.DD2DarkMageT3)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.DarkMageBooster>(), 1);
				}
				if (npc.type == NPCID.DD2OgreT2 || npc.type == NPCID.DD2OgreT3)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.OgreBooster>(), 1);
				}
				if (npc.type == NPCID.DD2Betsy)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.BetsyBooster>(), 1);
				}
				if (npc.type == NPCID.GoblinSummoner)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.GSummonerBooster>(), 1);
				}
				if (npc.type == NPCID.IceGolem)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.IceGolemBooster>(), 1);
				}
				if (npc.type == NPCID.PigronCorruption || npc.type == NPCID.PigronCrimson || npc.type == NPCID.PigronHallow)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.PigronBooster>(), 1);
				}
				if (npc.type == NPCID.MartianSaucerCore)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<Items.Boosters.MartianSaucerBooster>(), 1);
				}
				for (int k = 0; k < 255; k++)
				{
					Player recipient = Main.player[k];
					if (recipient.active)
					{
						AlchemistNPCRebornPlayer modPlayer = recipient.GetModPlayer<AlchemistNPCRebornPlayer>();
						if (modPlayer.CultistBooster == 1)
						{
							if ((npc.type == NPCID.StardustWormHead || npc.type == NPCID.StardustCellBig || npc.type == NPCID.StardustJellyfishBig || npc.type == NPCID.StardustSpiderBig || npc.type == NPCID.StardustSoldier) && Main.rand.NextBool(5))
							{
								source = npc.GetSource_FromAI();
								Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ItemID.FragmentStardust, 1);
							}
							if ((npc.type == NPCID.SolarCrawltipedeHead || npc.type == NPCID.SolarDrakomire || npc.type == NPCID.SolarDrakomireRider || npc.type == NPCID.SolarSroller || npc.type == NPCID.SolarCorite || npc.type == NPCID.SolarSolenian) && Main.rand.NextBool(5))
							{
								Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ItemID.FragmentSolar, 1);
							}
							if ((npc.type == NPCID.NebulaBrain || npc.type == NPCID.NebulaHeadcrab || npc.type == NPCID.NebulaBeast || npc.type == NPCID.NebulaSoldier) && Main.rand.NextBool(5))
							{
								Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ItemID.FragmentNebula, 1);
							}
							if ((npc.type == NPCID.VortexRifleman || npc.type == NPCID.VortexHornetQueen || npc.type == NPCID.VortexHornet || npc.type == NPCID.VortexSoldier) && Main.rand.NextBool(5))
							{
								Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ItemID.FragmentVortex, 1);
							}
						}
					}
				}
			}

			if (npc.type == NPCID.Plantera)
			{
				if (Main.rand.Next(20) == 0)
				{
					source = npc.GetSource_FromAI();
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("Hive").Type, 1, false, 83);
				}
			}
			if (npc.type == NPCID.Golem)
			{
				if (Main.rand.Next(10) == 0)
				{
					source = npc.GetSource_FromAI();
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("Fuaran").Type);
				}
			}

			
			if (player.HeldItem.type == Mod.FindItem("ChristmasW").Type && Main.rand.NextBool(33))
			{
				source = npc.GetSource_FromAI();
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ItemID.Present);
			}
			if (Main.netMode == NetmodeID.SinglePlayer && player.HasBuff(Mod.Find<ModBuff>("Snatcher").Type) && !npc.friendly && npc.type != 14 && npc.type != 135 && !npc.SpawnedFromStatue && npc.type != 1 && npc.type != 535)
			{
				// Optional mods and renamed content may not exist. GetMod/Find throw, preventing
				// the NPC death event from completing; exclude OozeBlob only if actually present.
				bool excluded = ModLoader.TryGetMod("Redemption", out Mod redemption) &&
					redemption.TryFind<ModNPC>("OozeBlob", out ModNPC oozeBlob) && npc.type == oozeBlob.Type;
				if (!excluded)
				{
					AlchemistNPCRebornPlayer counter = player.GetModPlayer<AlchemistNPCRebornPlayer>();
					if (counter.SnatcherCounter < int.MaxValue)
						counter.SnatcherCounter++;
				}
			}

			if ((player.GetModPlayer<AlchemistNPCRebornPlayer>()).Extractor && npc.boss == true && npc.lifeMax >= 50000 && (Main.rand.Next(3) == 0))
			{
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("SoulEssence").Type);
			}
			if ((player.GetModPlayer<AlchemistNPCRebornPlayer>()).Extractor && npc.boss == true && npc.lifeMax >= 55000 && (Main.rand.Next(10) == 0))
			{
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("HateVial").Type);
			}
			// Reroll item drop rules only. NPCLoot calls OnKill and processes world progression again.
			if (Main.netMode != NetmodeID.MultiplayerClient && !npc.boss && !npc.friendly && !npc.SpawnedFromStatue &&
				npc.lastInteraction >= 0 && npc.lastInteraction < Main.maxPlayers)
			{
				Player looter = Main.player[npc.lastInteraction];
				if (looter.active && looter.GetModPlayer<AlchemistNPCRebornPlayer>().TimeTwist && Main.rand.NextBool(4))
				{
					Main.ItemDropSolver.TryDropping(new DropAttemptInfo
					{
						npc = npc,
						player = looter,
						rng = Main.rand,
						IsExpertMode = Main.expertMode,
						IsMasterMode = Main.masterMode,
						IsInSimulation = false
					});
				}
			}

			if (WorldGen.crimson)
			{
				if ((npc.type == 239 || npc.type == 240) && Main.rand.NextBool(10))
				{
					source = npc.GetSource_FromAI();
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("SpiderFangarang").Type);
				}
			}
			if (!WorldGen.crimson)
			{
				if ((npc.type == 164 || npc.type == 165) && Main.rand.NextBool(10))
				{
					source = npc.GetSource_FromAI();
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("SpiderFangarang").Type);
				}
			}
			if ((npc.type == 236 || npc.type == 237) && Main.rand.NextBool(20))
			{
				source = npc.GetSource_FromAI();
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("FangBallista").Type);
			}
			if ((npc.type == 164 || npc.type == 165) && Main.rand.NextBool(20))
			{
				source = npc.GetSource_FromAI();
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("SwordofArachna").Type);
			}
			if (npc.lifeMax >= 25000 && npc.boss && Main.rand.Next(20) == 0)
			{
				source = npc.GetSource_FromAI();
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("PerfectionToken").Type);
			}
			if (npc.lifeMax >= 75000 && npc.boss && NPC.downedMoonlord && Main.rand.Next(200) == 0)
			{
				source = npc.GetSource_FromAI();
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("Devilsknife").Type);
			}
			if (npc.lifeMax >= 75000 && npc.boss && NPC.downedMoonlord && Main.rand.Next(33) == 0)
			{
				source = npc.GetSource_FromAI();
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("WailOfBanshee").Type);
			}
			if (npc.lifeMax >= 75000 && npc.boss && NPC.downedMoonlord && Main.rand.Next(33) == 0)
			{
				source = npc.GetSource_FromAI();
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("ExecutionersEyes").Type);
			}
			if (npc.lifeMax >= 75000 && npc.boss && NPC.downedMoonlord && Main.rand.Next(33) == 0)
			{
				source = npc.GetSource_FromAI();
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("SymbolOfPain").Type);
			}
			if (npc.lifeMax >= 75000 && npc.boss && NPC.downedMoonlord && Main.rand.Next(33) == 0)
			{
				source = npc.GetSource_FromAI();
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("MeteorSwarm").Type);
			}
			if (npc.lifeMax >= 75000 && npc.boss && NPC.downedMoonlord && Main.rand.Next(33) == 0)
			{
				source = npc.GetSource_FromAI();
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("CloakOfFear").Type);
			}
			if (npc.type == NPCID.WallofFlesh)
			{
				source = npc.GetSource_FromAI();
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("LuckCharm").Type);
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("PHD").Type);
				Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("BrokenDimensionalCasket").Type);
				if (NPC.downedDeerclops)
                {
                    Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, ModContent.ItemType<References.CodexUmbra>());
                }
			}
			if (!npc.SpawnedFromStatue)
			{
				if (Main.rand.Next(25000) == 0)
				{
					source = npc.GetSource_FromAI();
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("HolyAvenger").Type, 1, false, 81);
				}
				if (Main.rand.Next(25000) == 0)
				{
					source = npc.GetSource_FromAI();
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("Penetrator").Type, 1, false, 82);
				}
				if (Main.rand.Next(25000) == 0)
				{
					source = npc.GetSource_FromAI();
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("TomeOfOrder").Type, 1, false, 83);
				}
				if (Main.rand.Next(25000) == 0)
				{
					source = npc.GetSource_FromAI();
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("FlaskoftheAlchemist").Type, 1, false, 82);
				}
				if (Main.rand.Next(25000) == 0)
				{
					source = npc.GetSource_FromAI();
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("CounterMatter").Type, 1, false);
				}
				if (Main.rand.Next(33333) == 0)
				{
					source = npc.GetSource_FromAI();
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("CrackedCrown").Type, 1, false);
				}
			}
			
			if (npc.type == NPCID.DungeonGuardian)
			{
				source = npc.GetSource_FromAI();
				if (!Main.expertMode)
				{
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("EmagledFragmentation").Type, Main.rand.Next(20, 30));
					if (Main.rand.Next(10) == 0)
					{
						Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("OtherworldlyAmulet").Type);
					}
				}
				else
				{
					Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("EmagledFragmentation").Type, Main.rand.Next(40, 50));
					if (Main.rand.Next(5) == 0)
					{
						Item.NewItem(source, (int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("OtherworldlyAmulet").Type);
					}
				}
			}

            ModLoader.TryGetMod("CalamityMod", out Mod Calamity);
            if (Calamity != null)
            {
                if ((bool)Calamity.Call("Downed", "dog") && npc.type == 327)
                {
                    if (!AlchemistNPCRebornWorld.downedDOGPumpking)
                    {
                        AlchemistNPCRebornWorld.downedDOGPumpking = true;
                        if (Main.netMode == NetmodeID.Server)
                        {
                            NetMessage.SendData(MessageID.WorldData); // Immediately inform clients of new world state.
                        }
                    }
                }

                if ((bool)Calamity.Call("Downed", "dog") && npc.type == 345)
                {
                    if (!AlchemistNPCRebornWorld.downedDOGIceQueen)
                    {
                        AlchemistNPCRebornWorld.downedDOGIceQueen = true;
                        if (Main.netMode == NetmodeID.Server)
                        {
                            NetMessage.SendData(MessageID.WorldData); // Immediately inform clients of new world state.
                        }
                    }
                }
            }

            DropUgandaDollsForPinkGuyPlayers(npc, source);

			if (npc.type == NPCID.MoonLordCore)
			{
				if (NPC.downedMoonlord && Main.bloodMoon)
				{
					Item.NewItem(source,(int)npc.position.X, (int)npc.position.Y, npc.width, npc.height, Mod.FindItem("TheSecretVR").Type, 1);
				}
			}

            if (npc.type == NPCID.SandElemental)
            {
                if (!AlchemistNPCRebornWorld.downedSandElemental)
                {
                    AlchemistNPCRebornWorld.downedSandElemental = true;
                    if (Main.netMode == NetmodeID.Server)
                    {
                        NetMessage.SendData(MessageID.WorldData);
                    }
                }
            }
        }

        // Register once; Expert mode, configuration and boss completion are evaluated per drop.
        private sealed class ReversivityCoinCondition : IItemDropRuleCondition
        {
            public bool CanDrop(DropAttemptInfo info) =>
                info.IsExpertMode && AlchemistNPCRebornAgain.modConfiguration?.CoinsDrop == true;
            public bool CanShowItemDropInUI() => true;
            public string GetConditionDescription() => new Terraria.GameContent.ItemDropRules.Conditions.IsExpert().GetConditionDescription();
        }

        private static void AddVanillaCoinDrop(NPCLoot loot, int item, int minimum, int maximum,
            IItemDropRuleCondition completion = null)
        {
            IItemDropRule coins = ItemDropRule.NotScalingWithLuck(item, 1, minimum, maximum);
            LeadingConditionRule allowed = new(new ReversivityCoinCondition());
            if (completion == null)
                allowed.OnSuccess(coins);
            else
            {
                LeadingConditionRule completed = new(completion);
                completed.OnSuccess(coins);
                allowed.OnSuccess(completed);
            }
            loot.Add(allowed);
        }

        private static void RegisterVanillaReversivityCoins(int type, NPCLoot loot)
        {
            int tier1 = ItemType<Items.Misc.ReversivityCoinTier1>();
            int tier2 = ItemType<Items.Misc.ReversivityCoinTier2>();
            int tier3 = ItemType<Items.Misc.ReversivityCoinTier3>();
            int tier4 = ItemType<Items.Misc.ReversivityCoinTier4>();
            switch (type)
            {
                case NPCID.KingSlime: AddVanillaCoinDrop(loot, tier1, 1, 2); break;
                case NPCID.EyeofCthulhu: AddVanillaCoinDrop(loot, tier1, 3, 5); break;
                case NPCID.BrainofCthulhu: AddVanillaCoinDrop(loot, tier1, 6, 8); break;
                case NPCID.EaterofWorldsHead:
                case NPCID.EaterofWorldsBody:
                case NPCID.EaterofWorldsTail:
                    AddVanillaCoinDrop(loot, tier1, 6, 8, new Terraria.GameContent.ItemDropRules.Conditions.LegacyHack_IsABoss()); break;
                case NPCID.Deerclops: AddVanillaCoinDrop(loot, tier1, 5, 7); break;
                case NPCID.QueenBee: AddVanillaCoinDrop(loot, tier1, 9, 11); break;
                case NPCID.SkeletronHead: AddVanillaCoinDrop(loot, tier1, 12, 14); break;
                case NPCID.DD2DarkMageT1:
                case NPCID.DD2DarkMageT3: AddVanillaCoinDrop(loot, tier1, 12, 14); break;
                case NPCID.WallofFlesh: AddVanillaCoinDrop(loot, tier2, 4, 5); break;
                case NPCID.QueenSlimeBoss: AddVanillaCoinDrop(loot, tier2, 6, 7); break;
                case NPCID.SkeletronPrime:
                case NPCID.TheDestroyer: AddVanillaCoinDrop(loot, tier3, 2, 2); break;
                case NPCID.Spazmatism:
                case NPCID.Retinazer:
                    AddVanillaCoinDrop(loot, tier3, 2, 2, new Terraria.GameContent.ItemDropRules.Conditions.MissingTwin()); break;
                case NPCID.DD2OgreT2:
                case NPCID.DD2OgreT3: AddVanillaCoinDrop(loot, tier3, 3, 5); break;
                case NPCID.Plantera: AddVanillaCoinDrop(loot, tier3, 5, 5); break;
                case NPCID.Golem: AddVanillaCoinDrop(loot, tier4, 2, 2); break;
                case NPCID.DD2Betsy: AddVanillaCoinDrop(loot, tier4, 3, 5); break;
                case NPCID.HallowBoss: AddVanillaCoinDrop(loot, tier4, 5, 9); break;
                case NPCID.DukeFishron:
                case NPCID.CultistBoss: AddVanillaCoinDrop(loot, tier4, 6, 8); break;
                case NPCID.MoonLordCore: AddVanillaCoinDrop(loot, tier4, 12, 14); break;
            }
        }

        // Loot runs before the world first-defeat flag changes.
        private sealed class FirstEyeDefeatCondition : IItemDropRuleCondition
        {
            public bool CanDrop(DropAttemptInfo info) => !NPC.downedBoss1;
            public bool CanShowItemDropInUI() => true;
            public string GetConditionDescription() => null;
        }

        private sealed class TornNotesEnabledCondition : IItemDropRuleCondition
        {
            public bool CanDrop(DropAttemptInfo info) => AlchemistNPCRebornAgain.modConfiguration?.TornNotesDrop == true;
            public bool CanShowItemDropInUI() => true;
            public string GetConditionDescription() => null;
        }

        private static void AddTornNoteDrop(NPCLoot loot, int item, IItemDropRuleCondition completion = null)
        {
            LeadingConditionRule notesEnabled = new(new TornNotesEnabledCondition());
            IItemDropRule note = ItemDropRule.NotScalingWithLuck(item, 1);
            if (completion == null)
                notesEnabled.OnSuccess(note);
            else
            {
                LeadingConditionRule completed = new(completion);
                completed.OnSuccess(note);
                notesEnabled.OnSuccess(completed);
            }
            loot.Add(notesEnabled);
        }
        private sealed class TinkererEnabledCondition : IItemDropRuleCondition
        {
            public bool CanDrop(DropAttemptInfo info) => AlchemistNPCRebornAgain.modConfiguration?.TinkererSpawn == true;
            public bool CanShowItemDropInUI() => true;
            public string GetConditionDescription() => null;
        }

        private static void AddOptionalPaperTubeRule(NPCLoot loot, IItemDropRule existingRule)
        {
            LeadingConditionRule allowed = new(new TinkererEnabledCondition());
            allowed.OnSuccess(existingRule);
            loot.Add(allowed);
        }

        private static void AddVanillaPaperTubeDrop(NPCLoot loot, int item, int count,
            IItemDropRuleCondition completion = null)
        {
            IItemDropRule tubes = ItemDropRule.NotScalingWithLuck(item, 1, count, count);
            LeadingConditionRule allowed = new(new TinkererEnabledCondition());
            if (completion == null)
                allowed.OnSuccess(tubes);
            else
            {
                LeadingConditionRule completed = new(completion);
                completed.OnSuccess(tubes);
                allowed.OnSuccess(completed);
            }
            loot.Add(allowed);
        }

        private static void RegisterVanillaPaperTubes(int type, NPCLoot loot)
        {
            int tier1 = ItemType<Items.Misc.PaperTube>();
            int tier2 = ItemType<Items.Misc.PaperTube2>();
            int tier3 = ItemType<Items.Misc.PaperTube3>();
            switch (type)
            {
                case NPCID.KingSlime: AddVanillaPaperTubeDrop(loot, tier1, 1); break;
                case NPCID.EyeofCthulhu:
                case NPCID.BrainofCthulhu: AddVanillaPaperTubeDrop(loot, tier1, 2); break;
                case NPCID.EaterofWorldsHead:
                case NPCID.EaterofWorldsBody:
                case NPCID.EaterofWorldsTail:
                    AddVanillaPaperTubeDrop(loot, tier1, 2, new Terraria.GameContent.ItemDropRules.Conditions.LegacyHack_IsABoss()); break;
                case NPCID.QueenBee:
                case NPCID.SkeletronHead: AddVanillaPaperTubeDrop(loot, tier1, 3); break;
                case NPCID.WallofFlesh: AddVanillaPaperTubeDrop(loot, tier2, 2); break;
                case NPCID.SkeletronPrime:
                case NPCID.TheDestroyer: AddVanillaPaperTubeDrop(loot, tier2, 3); break;
                case NPCID.Spazmatism:
                case NPCID.Retinazer:
                    AddVanillaPaperTubeDrop(loot, tier2, 3, new Terraria.GameContent.ItemDropRules.Conditions.MissingTwin()); break;
                case NPCID.Plantera: AddVanillaPaperTubeDrop(loot, tier3, 1); break;
                case NPCID.Golem:
                case NPCID.DukeFishron: AddVanillaPaperTubeDrop(loot, tier3, 2); break;
                case NPCID.MoonLordCore: AddVanillaPaperTubeDrop(loot, tier3, 3); break;
            }
        }

        private static bool MatchesOptionalLootNpc(Mod sourceMod, string name, int npcType)
        {
            return sourceMod != null && sourceMod.TryFind<ModNPC>(name, out ModNPC match) &&
                match != null && npcType == match.Type;
        }
        public override void ModifyNPCLoot(NPC npc, NPCLoot npcLoot)
        {
            base.ModifyNPCLoot(npc, npcLoot);

			ModLoader.TryGetMod("CalamityMod", out Mod Calamity);
			ModLoader.TryGetMod("ThoriumMod", out Mod Thorium);
			ModLoader.TryGetMod("SpiritMod", out Mod Spirit);

            if (npc.type == NPCID.EyeofCthulhu)
            {
                LeadingConditionRule firstEye = new(new FirstEyeDefeatCondition());
                firstEye.OnSuccess(ItemDropRule.NotScalingWithLuck(ItemType<Items.Misc.AlchemistCharmTier1>(), 1));
                npcLoot.Add(firstEye);
            }

            RegisterVanillaPaperTubes(npc.type, npcLoot);

			if (npc.boss)
			{
				if (Calamity != null)
				{
					if (MatchesOptionalLootNpc(Calamity, "DesertScourgeHead", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type));
					if (MatchesOptionalLootNpc(Calamity, "Crabulon", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 2));
					if (MatchesOptionalLootNpc(Calamity, "HiveMind", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 2));
					if (MatchesOptionalLootNpc(Calamity, "PerforatorHive", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 2));
					if (MatchesOptionalLootNpc(Calamity, "SlimeGodCore", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 3));
					if (MatchesOptionalLootNpc(Calamity, "Cryogen", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 3));
					if (MatchesOptionalLootNpc(Calamity, "BrimstoneElemental", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 3));
					if (MatchesOptionalLootNpc(Calamity, "AquaticScourgeHead", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 3));
					if (MatchesOptionalLootNpc(Calamity, "SoulSeeker", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube2").Type));
					if (MatchesOptionalLootNpc(Calamity, "Leviathan", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 3));
					if (MatchesOptionalLootNpc(Calamity, "AstrumAureus", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube3").Type, 2));
					if (MatchesOptionalLootNpc(Calamity, "PlaguebringerGoliath", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube3").Type, 2));
				}
				
				if (Thorium != null)
				{
					if (MatchesOptionalLootNpc(Thorium, "TheGrandThunderBirdv2", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type));
					if (MatchesOptionalLootNpc(Thorium, "QueenJelly", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 2));
					if (MatchesOptionalLootNpc(Thorium, "Viscount", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 3));
					if (MatchesOptionalLootNpc(Thorium, "GraniteEnergyStorm", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 3));
					if (MatchesOptionalLootNpc(Thorium, "TheBuriedWarrior", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 3));
					if (MatchesOptionalLootNpc(Thorium, "ThePrimeScouter", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 3));
					if (MatchesOptionalLootNpc(Thorium, "BoreanStriderPopped", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 2));
					if (MatchesOptionalLootNpc(Thorium, "FallenDeathBeholder2", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 2));
					if (MatchesOptionalLootNpc(Thorium, "LichHeadless", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 3));
					if (MatchesOptionalLootNpc(Thorium, "AbyssionReleased", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube3").Type, 2));
				}
				//if (ModLoader.GetMod("Redemption") != null)
				//{
				//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("KingChicken").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube")));
				//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("Thorn").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube")));
				//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("TheKeeper").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube"), 2));
				//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("XenomiteCrystalPhase2").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube"), 3));
				//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("InfectedEye").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube2"), 2));
				//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("KSCharge").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube2"), 3));
				//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("VlitchCleaver").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube2"), 4));
				//	if (npc.type == (ModLoader.GetMod("Redemption").Find<ModNPC>("VlitchWormHead").Type)) npcLoot.Add(ItemDropRule.Common(mod.ItemType("PaperTube3"), 2));
				//}
				if (Spirit != null)
				{
					if (MatchesOptionalLootNpc(Spirit, "Scarabeus", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type));
					if (MatchesOptionalLootNpc(Spirit, "ReachBoss", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 2));
					if (MatchesOptionalLootNpc(Spirit, "AncientFlyer", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 3));
					if (MatchesOptionalLootNpc(Spirit, "SteamRaiderHead", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube").Type, 3));
					if (MatchesOptionalLootNpc(Spirit, "Dusking", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 3));
					//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("SpiritCore").Type)) npcLoot.Add(ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 3));
					//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("IlluminantMaster").Type)) npcLoot.Add(ItemDropRule.Common(Mod.FindItem("PaperTube2").Type, 3));
					if (MatchesOptionalLootNpc(Spirit, "Atlas", npc.type)) AddOptionalPaperTubeRule(npcLoot, ItemDropRule.Common(Mod.FindItem("PaperTube3").Type, 2));
				}
			}
			
			if (npc.type == NPCID.EyeofCthulhu)
			{
                AddTornNoteDrop(npcLoot, ModContent.ItemType<Items.Notes.TornNote1>());
			}
            // Original progression awards the complete second note on evil-boss defeat.
            // Use the same modern final-segment condition as the existing Paper Tube rule.
            if (npc.type == NPCID.BrainofCthulhu)
                AddTornNoteDrop(npcLoot, ModContent.ItemType<Items.Notes.TornNote2>());
            if (npc.type == NPCID.EaterofWorldsHead || npc.type == NPCID.EaterofWorldsBody || npc.type == NPCID.EaterofWorldsTail)
                AddTornNoteDrop(npcLoot, ModContent.ItemType<Items.Notes.TornNote2>(),
                    new Terraria.GameContent.ItemDropRules.Conditions.LegacyHack_IsABoss());
			if (npc.type == NPCID.SkeletronHead)
			{
				AddTornNoteDrop(npcLoot, ModContent.ItemType<Items.Notes.TornNote3>());
			}
			if (npc.type == NPCID.SkeletronPrime)
			{
				AddTornNoteDrop(npcLoot, ModContent.ItemType<Items.Notes.TornNote4>());
			}

            if (npc.type == NPCID.Spazmatism || npc.type == NPCID.Retinazer)
            {
                LeadingConditionRule notesEnabled = new(new TornNotesEnabledCondition());
                LeadingConditionRule finalTwin = new(new Terraria.GameContent.ItemDropRules.Conditions.MissingTwin());
                finalTwin.OnSuccess(ItemDropRule.NotScalingWithLuck(ItemType<Items.Notes.TornNote5>(), 1));
                notesEnabled.OnSuccess(finalTwin);
                npcLoot.Add(notesEnabled);
            }
			if (npc.type == NPCID.TheDestroyer)
			{
				AddTornNoteDrop(npcLoot, ModContent.ItemType<Items.Notes.TornNote6>());
			}
			if (npc.type == NPCID.Plantera)
			{
				AddTornNoteDrop(npcLoot, ModContent.ItemType<Items.Notes.TornNote7>());
			}
			if (npc.type == NPCID.Golem)
			{
				AddTornNoteDrop(npcLoot, ModContent.ItemType<Items.Notes.TornNote8>());
			}


            RegisterVanillaReversivityCoins(npc.type, npcLoot);

			if (Calamity != null)
			{
				if (MatchesOptionalLootNpc(Calamity, "DesertScourgeHead", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(1,3)));}
				if (MatchesOptionalLootNpc(Calamity, "Crabulon", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(3,6)));}
				if (MatchesOptionalLootNpc(Calamity, "HiveMind", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(6,9)));}
				if (MatchesOptionalLootNpc(Calamity, "PerforatorHive", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(6,9)));}
				if (MatchesOptionalLootNpc(Calamity, "SlimeGodCore", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier2>(), Main.rand.Next(2,3)));}
				if (MatchesOptionalLootNpc(Calamity, "Cryogen", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier2>(), Main.rand.Next(6,9)));}
				if (MatchesOptionalLootNpc(Calamity, "BrimstoneElemental", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(3,6)));}
				if (MatchesOptionalLootNpc(Calamity, "AquaticScourgeHead", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(3,6)));}
				if (MatchesOptionalLootNpc(Calamity, "SoulSeeker", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(2,3)));}
				if (MatchesOptionalLootNpc(Calamity, "Leviathan", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(12,15)));}
				if (MatchesOptionalLootNpc(Calamity, "AstrumAureus", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(9,12)));}
				if (MatchesOptionalLootNpc(Calamity, "PlaguebringerGoliath", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier4>(), Main.rand.Next(3,6)));}
				if (MatchesOptionalLootNpc(Calamity, "RavagerBody", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier4>(), Main.rand.Next(3,6)));}
				if (MatchesOptionalLootNpc(Calamity, "AstrumDeusHead", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier4>(), Main.rand.Next(5,7)));}
				if (MatchesOptionalLootNpc(Calamity, "ProfanedGuardianCommander", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier5>(), Main.rand.Next(6,9)));}
				if (MatchesOptionalLootNpc(Calamity, "ProfanedGuardianDefender", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier4>(), Main.rand.Next(6,9)));}
				if (MatchesOptionalLootNpc(Calamity, "ProfanedGuardianHealer", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier4>(), Main.rand.Next(6,9)));}
				if (MatchesOptionalLootNpc(Calamity, "Providence", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier5>(), Main.rand.Next(12,15)));}
				if (MatchesOptionalLootNpc(Calamity, "CeaselessVoid", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier6>(), 1));}
				if (MatchesOptionalLootNpc(Calamity, "StormWeaverHead", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier6>(), 1));}
				if (MatchesOptionalLootNpc(Calamity, "Signus", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier6>(), 1));}
				if (MatchesOptionalLootNpc(Calamity, "Polterghast", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier6>(), Main.rand.Next(4,6)));}
				if (MatchesOptionalLootNpc(Calamity, "OldDuke", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier6>(), Main.rand.Next(5,7)));}
				if (MatchesOptionalLootNpc(Calamity, "DevourerofGodsHead", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier6>(), Main.rand.Next(6,9)));}
				if (MatchesOptionalLootNpc(Calamity, "Bumblefuck", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier5>(), Main.rand.Next(3,6)));}
				if (MatchesOptionalLootNpc(Calamity, "Yharon", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier6>(), Main.rand.Next(12,15)));}
				if (MatchesOptionalLootNpc(Calamity, "SupremeCalamitas", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier6>(), 66));}
			}

			if (Thorium != null)
			{
				if (MatchesOptionalLootNpc(Thorium, "TheGrandThunderBirdv2", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(1,2)));}
				if (MatchesOptionalLootNpc(Thorium, "QueenJelly", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(3,6)));}
				if (MatchesOptionalLootNpc(Thorium, "Viscount", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(5,7)));}
				if (MatchesOptionalLootNpc(Thorium, "GraniteEnergyStorm", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(6,9)));}
				if (MatchesOptionalLootNpc(Thorium, "TheBuriedWarrior", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(6,9)));}
				if (MatchesOptionalLootNpc(Thorium, "ThePrimeScouter", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(9,12)));}
				if (MatchesOptionalLootNpc(Thorium, "BoreanStriderPopped", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier2>(), Main.rand.Next(2,3)));}
				if (MatchesOptionalLootNpc(Thorium, "FallenDeathBeholder2", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier2>(), Main.rand.Next(3,6)));}
				if (MatchesOptionalLootNpc(Thorium, "LichHeadless", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(3,6)));}
				if (MatchesOptionalLootNpc(Thorium, "AbyssionReleased", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier4>(), Main.rand.Next(3,6)));}
				if (MatchesOptionalLootNpc(Thorium, "RealityBreaker", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier4>(), 33));}
			}

			if (Spirit != null)
			{
				if (MatchesOptionalLootNpc(Spirit, "Scarabeus", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(2,3)));}
				if (MatchesOptionalLootNpc(Spirit, "ReachBoss", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(6,9)));}
				if (MatchesOptionalLootNpc(Spirit, "AncientFlyer", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier1>(), Main.rand.Next(9,12)));}
				if (MatchesOptionalLootNpc(Spirit, "SteamRaiderHead", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier2>(), Main.rand.Next(3,6)));}
				if (MatchesOptionalLootNpc(Spirit, "Dusking", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(3,6)));}
				//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("SpiritCore").Type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(3,6)));}
				//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("IlluminantMaster").Type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier3>(), Main.rand.Next(6,9)));}
				if (MatchesOptionalLootNpc(Spirit, "Atlas", npc.type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier4>(), Main.rand.Next(6,9)));}
				//if (npc.type == (ModLoader.GetMod("SpiritMod").Find<ModNPC>("Overseer").Type)) {npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Misc.ReversivityCoinTier4>(), 33));}
			}

            if (npc.type == NPCID.MoonLordCore)
			{
				AddTornNoteDrop(npcLoot, ModContent.ItemType<Items.Notes.TornNote9>());
			}
			
                
        
            //if (npc.type == ModContent.NPCType<Operator>())
            //{
            //    npcLoot.Add(ItemDropRule.Common(ModContent.ItemType<Items.Summoning.APMC>(), 1));
            //}
			
			

        }

		public bool CalamityModRevengeance
		{            
            get {
				ModLoader.TryGetMod("CalamityMod", out Mod Calamity);
                if(Calamity != null) {
                    return Calamity.Call("GetDifficultyActive", "revengeance") is bool enabled && enabled;
                }
                return false;
            }
        }
		
		// private readonly ModLoader.TryGetMod("CalamityMod", out Mod Calamity);
	}
}
