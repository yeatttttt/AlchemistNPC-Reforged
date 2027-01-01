using Terraria.Localization;
using Terraria;
using Terraria.Audio;
using Terraria.GameContent.Creative;
using Terraria.ID;
using Terraria.ModLoader;
using Terraria.Audio;
using static Terraria.ModLoader.ModContent;

namespace AlchemistNPCReforged.Items.Summoning
{
	public class HorrifyingSkull : ModItem
	{
		public override void SetStaticDefaults()
		{
			CreativeItemSacrificesCatalog.Instance.SacrificeCountNeededByItemId[Type] = 3;
		}

		public override void SetDefaults()
		{
			Item.width = 20;
			Item.height = 20;
			Item.maxStack = 20;
			Item.value = 100;
			Item.rare = 1;
			Item.useAnimation = 30;
			Item.useTime = 30;
			Item.useStyle = 4;
			Item.consumable = true;
		}

		public override bool? UseItem(Player player)
		{
			if (player.whoAmI == Main.myPlayer) {
				int type = NPCID.DungeonGuardian;

				if (Main.netMode == NetmodeID.SinglePlayer) {
					// Preserve the original fixed world-coordinate spawn request; do not clamp or search for an alternative.
					double x = player.position.X;
					double y = (double)player.position.Y - 350d;
					if (!double.IsFinite(x) || !double.IsFinite(y) || x < 0 || y < 0 ||
						x >= Main.maxTilesX * 16d || y >= Main.maxTilesY * 16d)
						return false;

					int slot = NPC.NewNPC(player.GetSource_ItemUse(Item), (int)x, (int)y, type);
					return slot >= 0 && slot < Main.maxNPCs;
				}
				else if (Main.netMode != NetmodeID.MultiplayerClient) {
					NPC.SpawnOnPlayer(player.whoAmI, type);
				}
				else {
					// NPCID.Sets.MPAllowedEnemies[type] is set in ModGlobalNPC
					NetMessage.SendData(MessageID.SpawnBossUseLicenseStartEvent, number: player.whoAmI, number2: type);
				}
			}
			return true;
		}
	}
}
