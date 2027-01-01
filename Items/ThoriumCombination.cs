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
 
namespace AlchemistNPCReforged.Items
{
    public class ThoriumCombination : ModItem
    {
		public override bool IsLoadingEnabled(Mod mod)
		 {
			 ModLoader.TryGetMod("ThoriumMod", out Mod Thorium);
			 return Thorium != null;
		}
		
		public override void SetStaticDefaults()
		{
			CreativeItemSacrificesCatalog.Instance.SacrificeCountNeededByItemId[Type] = 20;
		}    

		public override void SetDefaults()
        {
            Item.UseSound = SoundID.Item3;                 //this is the sound that plays when you use the item
            Item.useStyle = 2;                 //this is how the item is holded when used
            Item.useTurn = true;
            Item.useAnimation = 17;
            Item.useTime = 17;
            Item.maxStack = 99;                 //this is where you set the max stack of item
            Item.consumable = true;           //this make that the item is consumable when used
            Item.width = 32;
            Item.height = 32;
            Item.value = Item.sellPrice(0, 8, 0, 0);
            Item.rare = 10;
            Item.buffType = ModContent.BuffType<Buffs.ThoriumComb>();           //this is where you put your Buff
            Item.buffTime = 52000;    //this is the buff duration        10 = 10 Second
        }
		
        public override void AddRecipes()
        {
            if (!ModLoader.TryGetMod("ThoriumMod", out Mod thorium) ||
                thorium == null || thorium.Name != "ThoriumMod" ||
                Type <= 0 || Type >= ItemLoader.ItemCount ||
                TileID.AlchemyTable < 0 || TileID.AlchemyTable >= TileLoader.TileCount)
                return;

            // Original recipe: all nine component potions are required, not optional.
            string[] names =
            {
                "AssassinPotion", "BloodPotion", "FrenzyPotion", "CreativityPotion",
                "EarwormPotion", "InspirationReachPotion", "GlowingPotion", "HolyPotion",
                "HydrationPotion"
            };
            var types = new int[names.Length];
            var seen = new System.Collections.Generic.HashSet<int>();
            for (int i = 0; i < names.Length; i++)
            {
                if (!thorium.TryFind<ModItem>(names[i], out var ingredient) ||
                    ingredient == null || !ReferenceEquals(ingredient.Mod, thorium) ||
                    ingredient.Type <= 0 || ingredient.Type >= ItemLoader.ItemCount ||
                    ingredient.Type == Type || !seen.Add(ingredient.Type))
                    return;

                types[i] = ingredient.Type;
            }

            Recipe recipe = Recipe.Create(Type);
            foreach (int ingredientType in types)
                recipe.AddIngredient(ingredientType, 1);
            recipe.AddTile(TileID.AlchemyTable);
            recipe.Register();
        }
    }
}
