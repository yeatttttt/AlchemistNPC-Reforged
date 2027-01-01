using Terraria;
using Terraria.Audio;
using Terraria.ID;
using Terraria.ModLoader;
using static Terraria.ModLoader.ModContent;
using Terraria.Localization;
using Terraria.GameContent.Creative;

namespace AlchemistNPCReforged.Items.Placeable
{
	public class MateriaTransmutatorMK2 : ModItem
	{
		public override bool IsLoadingEnabled(Mod mod)
		{
			ModLoader.TryGetMod("CalamityMod", out Calamity);
			return Calamity != null;
		}
		
		public override void SetStaticDefaults()
		{
			CreativeItemSacrificesCatalog.Instance.SacrificeCountNeededByItemId[Type] = 1;
		}

		public override void SetDefaults()
		{
			Item.width = 32;
			Item.height = 32;
			Item.maxStack = 99;
			Item.useTurn = true;
			Item.autoReuse = true;
			Item.useAnimation = 15;
			Item.useTime = 10;
			Item.useStyle = 1;
			Item.consumable = true;
			Item.rare = 11;
			Item.value = 1000000;
			Item.createTile = ModContent.TileType<Tiles.MateriaTransmutatorMK2>();
		}

		public override void AddRecipes()
		{
			if (Calamity == null || !Calamity.TryFind<ModItem>("DraedonsForge", out ModItem currItem)
			    || currItem == null || currItem.Type <= 0)
				return;

			Recipe recipe = Recipe.Create(Item.type);
			recipe.AddIngredient(Mod, "MateriaTransmutator");
			recipe.AddIngredient(currItem.Type);
			recipe.Register();
		}
		private Mod Calamity;
	}
}
