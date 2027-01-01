using System.Collections.Generic;
using Microsoft.Xna.Framework;
using Terraria;
using Terraria.Audio;
using Terraria.GameContent.Creative;
using Terraria.DataStructures;
using Terraria.ID;
using Terraria.ModLoader;
using static Terraria.ModLoader.ModContent;
using Terraria.Localization;

namespace AlchemistNPCRebornAgain.Items
{
    public class TeleportClass : GlobalItem
    {

        public static bool IsSinglePlayer => Main.netMode == NetmodeID.SinglePlayer;

        public override void ModifyTooltips(Item item, List<TooltipLine> tooltips)
        {
            if (!IsSinglePlayer && item.ModItem is (BeachTeleporterPotion or JungleTeleporterPotion or
                OceanTeleporterPotion or UnderworldTeleportationPotion or DungeonTeleportationPotion or
                TempleTeleportationPotion or BeaconTeleportator or Misc.StatsChecker2))
                tooltips.Add(new TooltipLine(Mod, "MultiplayerTeleportUnavailable",
                    Language.GetTextValue(Mod.GetLocalizationKey("MultiplayerSafety.TeleportUnavailable"))));
        }

        public static void HandleTeleport(int teleportType = 0)
        {
            if (!IsSinglePlayer)
                return;

            Player player = Main.LocalPlayer;
            switch (teleportType)
            {
                case 0:
                    HandleDungeonTeleport(player);
                    break;
                case 1:
                    HandleOceanTeleport(player);
                    break;
                case 2:
                    HandleOceanTeleportLeft(player);
                    break;
                case 3:
                    HandleBeachTeleportRight(player);
                    break;
                case 4:
                    HandleBeachTeleportLeft(player);
                    break;
                case 5:
                    HandleHellTeleport(player);
                    break;
                case 6:
                    HandleHellTeleportLeft(player);
                    break;
                case 7:
                    HandleTempleTeleport(player);
                    break;
                case 8:
                    HandleBeaconTeleport(player);
                    break;
                case 9:
                    HandleJungleTeleport(player);
                    break;
                case 10:
                    HandleJungleTeleportLeft(player);
                    break;
                default:
                    break;
            }
        }

        private static void HandleDungeonTeleport(Player player)
        {
            RunTeleport(player, new Vector2(Main.dungeonX, Main.dungeonY), true);
        }

        private static void HandleOceanTeleport(Player player)
        {
            Vector2 prePos = player.position;
            Vector2 pos = prePos;
            for (int x = 0; x < Main.tile.Width; ++x)
            {
                for (int y = 0; y < Main.tile.Height; ++y)
                {
                    if (Main.tile[x, y] == null) continue;
                    if (Main.tile[x, y].TileType != 81) continue;
                    pos = new Vector2((x + 1) * 16, (y - 16) * 16);
                    break;
                }
            }
            if (pos != prePos)
            {
                RunTeleport(player, new Vector2(pos.X, pos.Y), false);
            }
            else return;
        }

        private static void HandleBeaconTeleport(Player player)
		{
            Mod mod = ModLoader.GetMod("AlchemistNPCRebornAgain");
			Vector2 prePos = player.position;
			Vector2 pos = prePos;
			for (int x = 0; x < Main.tile.Width; ++x)
			{
				for (int y = 0; y < Main.tile.Height; ++y)
				{
					if (Main.tile[x, y] == null) continue;
					if (Main.tile[x, y].TileType != mod.Find<ModTile>("Beacon").Type) continue;
					pos = new Vector2((x-1) * 16, (y-2) * 16);
					break;
				}
			}
			if (pos != prePos)
			{
				RunTeleport(player, new Vector2(pos.X, pos.Y), false);
			}
			else return;
		}

        private static void HandleOceanTeleportLeft(Player player)
        {
            Vector2 prePos = player.position;
            Vector2 pos = prePos;
            for (int x = 8400; x > 0; --x)
            {
                for (int y = 0; y < Main.tile.Height; ++y)
                {
                    if (Main.tile[x, y] == null) continue;
                    if (Main.tile[x, y].TileType != 81) continue;
                    pos = new Vector2((x - 1) * 16, (y - 16) * 16);
                    break;
                }
            }
            if (pos != prePos)
            {
                RunTeleport(player, new Vector2(pos.X, pos.Y), false);
            }
            else return;
        }

        private static void HandleHellTeleport(Player player)
        {
            Vector2 prePos = player.position;
            Vector2 pos = prePos;
            for (int x = 0; x < Main.tile.Width; ++x)
            {
                for (int y = 0; y < Main.tile.Height; ++y)
                {
                    if (Main.tile[x, y] == null) continue;
                    if (Main.tile[x, y].TileType != 75) continue;
                    pos = new Vector2((x - 3) * 16, (y + 2) * 16);
                    break;
                }
            }
            if (pos != prePos)
            {
                RunTeleport(player, new Vector2(pos.X, pos.Y), false);
            }
            else return;
        }

        private static void HandleHellTeleportLeft(Player player)
        {
            Vector2 prePos = player.position;
            Vector2 pos = prePos;
            for (int x = 8400; x > 0; --x)
            {
                for (int y = 0; y < Main.tile.Height; ++y)
                {
                    if (Main.tile[x, y] == null) continue;
                    if (Main.tile[x, y].TileType != 75) continue;
                    pos = new Vector2((x + 3) * 16, (y + 2) * 16);
                    break;
                }
            }
            if (pos != prePos)
            {
                RunTeleport(player, new Vector2(pos.X, pos.Y), false);
            }
            else return;
        }

        private static void HandleBeachTeleportRight(Player player)
        {
            Vector2 prePos = player.position;
            Vector2 pos = prePos;
            int x = Main.maxTilesX - 32;
            for (int y = 0; y < Main.maxTilesY; y += 16)
            {
                if (Main.tile[x, y] == null) continue;
                if (Main.tile[x, y].LiquidAmount != 255) continue;
                if (Main.tile[x, y].LiquidAmount == 255)
                {
                    do
                    {
                        x -= 16;
                    } while (Main.tile[x, y].LiquidAmount == 255);
                }
                if (Main.tile[x, y] != null && Main.tile[x, y].LiquidAmount == 0 && Main.tile[x, y].HasTile)
                {
                    do
                    {
                        y -= 16;
                    } while (Main.tile[x, y] != null && Main.tile[x, y].LiquidAmount == 0 && Main.tile[x, y].HasTile);
                }
                pos = new Vector2((x) * 16, (y - 2) * 16);
                break;
            }
            if (pos != prePos)
            {
                RunTeleport(player, new Vector2(pos.X, pos.Y), false);
            }
            else return;
        }

        private static void HandleBeachTeleportLeft(Player player)
        {
            Vector2 prePos = player.position;
            Vector2 pos = prePos;
            int x = 16;
            for (int y = 0; y < Main.maxTilesY; y += 16)
            {
                if (Main.tile[x, y] == null) continue;
                if (Main.tile[x, y].LiquidAmount != 255) continue;
                if (Main.tile[x, y].LiquidAmount == 255)
                {
                    do
                    {
                        x += 16;
                    } while (Main.tile[x, y].LiquidAmount == 255);
                }
                if (Main.tile[x, y] != null && Main.tile[x, y].LiquidAmount == 0 && Main.tile[x, y].HasTile)
                {
                    do
                    {
                        y -= 16;
                    } while (Main.tile[x, y] != null && Main.tile[x, y].LiquidAmount == 0 && Main.tile[x, y].HasTile);
                }
                pos = new Vector2((x) * 16, (y - 2) * 16);
                break;
            }
            if (pos != prePos)
            {
                RunTeleport(player, new Vector2(pos.X, pos.Y), false);
            }
            else return;
        }

        private static void HandleJungleTeleport(Player player)
        {
            Vector2 prePos = player.position;
            Vector2 pos = prePos;
            for (int y = Main.maxTilesY; y > Main.worldSurface - 150; --y)
            {
                for (int x = 0; x < Main.maxTilesX; ++x)
                {
                    if (Main.tile[x, y] == null) continue;
                    if (Main.tile[x, y].TileType != 233) continue;
                    pos = new Vector2((x) * 16, (y - 2) * 16);
                    break;
                }
            }
            if (pos != prePos)
            {
                RunTeleport(player, new Vector2(pos.X, pos.Y), false);
            }
            else return;
        }

        private static void HandleJungleTeleportLeft(Player player)
        {
            Vector2 prePos = player.position;
            Vector2 pos = prePos;
            for (int y = Main.maxTilesY; y > 0; --y)
            {
                for (int x = Main.maxTilesX; x > 0; --x)
                {
                    if (Main.tile[x, y] == null) continue;
                    if (Main.tile[x, y].TileType != 384) continue;
                    pos = new Vector2((x) * 16, (y - 2) * 16);
                    break;
                }
            }
            if (pos != prePos)
            {
                RunTeleport(player, new Vector2(pos.X, pos.Y), false);
            }
            else return;
        }

        private static void HandleTempleTeleport(Player player)
        {
            Vector2 prePos = player.position;
            Vector2 pos = prePos;
            for (int x = 0; x < Main.tile.Width; ++x)
            {
                for (int y = 0; y < Main.tile.Height; ++y)
                {
                    if (Main.tile[x, y] == null) continue;
                    if (Main.tile[x, y].TileType != 237) continue;
                    pos = new Vector2((x + 2) * 16, y * 16);
                    break;
                }
            }
            if (pos != prePos)
            {
                RunTeleport(player, new Vector2(pos.X, pos.Y), false);
            }
            else return;
        }

        private static void RunTeleport(Player player, Vector2 pos, bool convertFromTiles = false)
        {
            bool postImmune = player.immune;
            int postImmunteTime = player.immuneTime;

            if (convertFromTiles)
                pos = new Vector2(pos.X * 16 + 8 - player.width / 2, pos.Y * 16 - player.height);

            LeaveDust(player);

            //Kill hooks
            player.grappling[0] = -1;
            player.grapCount = 0;
            for (int index = 0; index < 1000; ++index)
            {
                if (Main.projectile[index].active && Main.projectile[index].owner == player.whoAmI && Main.projectile[index].aiStyle == 7)
                    Main.projectile[index].Kill();
            }

            player.Teleport(pos, 2, 0);
            player.velocity = Vector2.Zero;
            player.immune = postImmune;
            player.immuneTime = postImmunteTime;

            LeaveDust(player);
        }

        private static void LeaveDust(Player player)
        {
            //Leave dust
            for (int index = 0; index < 70; ++index)
                Main.dust[Dust.NewDust(player.position, player.width, player.height, 15, player.velocity.X * 0.2f, player.velocity.Y * 0.2f, 150, Color.Cyan, 1.2f)].velocity *= 0.5f;
            Main.TeleportEffect(player.getRect(), 1);
            Main.TeleportEffect(player.getRect(), 3);
        }
    }
}
