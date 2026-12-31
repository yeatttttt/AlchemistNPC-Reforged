using System;
using System.IO;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Terraria;
using Terraria.Audio;
using Terraria.GameContent.Creative;
using Terraria.ID;
using Terraria.ModLoader;
using static Terraria.ModLoader.ModContent;
using Terraria.Localization;
using AlchemistNPCRebornAgain.Items;

namespace AlchemistNPCRebornAgain.Items
{
    public class OceanTeleporterPotion : ModItem
    {
        public override void SetStaticDefaults()
        {
            CreativeItemSacrificesCatalog.Instance.SacrificeCountNeededByItemId[Type] = 20;
        }
        public override void SetDefaults()
        {
            Item.CloneDefaults(ItemID.RecallPotion);
            Item.maxStack = 99;
            Item.consumable = true;
            return;
        }

        public override bool ConsumeItem(Player player) => TeleportClass.IsSinglePlayer;

        public override bool? UseItem(Player player)
        {
            if (!TeleportClass.IsSinglePlayer) return false;
            if (Main.myPlayer == player.whoAmI)
            {
                return true;
            }
            return false;
        }

        public override bool AltFunctionUse(Player player)
        {
            if (!TeleportClass.IsSinglePlayer) return false;
            if (Main.myPlayer == player.whoAmI)
            {
                return true;
            }
            return false;
        }

        public override bool CanUseItem(Player player)
        {
            if (!TeleportClass.IsSinglePlayer) return false;
            if (player.altFunctionUse == 2)
            {
                if (Main.myPlayer == player.whoAmI)
                {
                    TeleportClass.HandleTeleport(1);
                    return true;
                }
            }
            if (player.altFunctionUse != 2)
            {
                if (Main.myPlayer == player.whoAmI)
                {
                    TeleportClass.HandleTeleport(2);
                    return true;
                }
            }
            return false;
        }

        public override bool CanRightClick()
        {
            return TeleportClass.IsSinglePlayer;
        }

        public override void RightClick(Player player)
        {
            if (!TeleportClass.IsSinglePlayer) return;
            TeleportClass.HandleTeleport(1);
        }
    }
}
