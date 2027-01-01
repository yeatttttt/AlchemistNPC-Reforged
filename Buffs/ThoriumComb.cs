using System.Linq;
using System;
using Microsoft.Xna.Framework;
using System.Linq;
using Microsoft.Xna.Framework;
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
using Terraria;
using Terraria.Audio;
using Terraria.ModLoader;
using static Terraria.ModLoader.ModContent;
using Terraria.ModLoader.IO;
using AlchemistNPCReforged;
using Terraria.ModLoader;
using static Terraria.ModLoader.ModContent;
using Terraria.ID;
using Terraria.Localization;

namespace AlchemistNPCReforged.Buffs
{
	public class ThoriumComb : ModBuff
	{
		public override bool IsLoadingEnabled(Mod mod)
		{
			ModLoader.TryGetMod("ThoriumMod", out Mod Thorium);
			return Thorium != null;
		}
		
		public override void SetStaticDefaults()
		{
			Main.debuff[Type] = false;
			BuffID.Sets.NurseCannotRemoveDebuff[Type] = true;
        }
        
        // Resolve the original nine component potions after their content defaults are loaded.
        // Old Thorium buff names are not stable; the registered potion identifies its own buff.
        private static readonly string[] ComponentPotions =
        {
            "AssassinPotion", "BloodPotion", "FrenzyPotion", "GlowingPotion", "HolyPotion",
            "CreativityPotion", "EarwormPotion", "InspirationReachPotion", "HydrationPotion"
        };

        private Mod resolvedMod;
        private ModBuff[] components;

        private static ModBuff[] ResolveComponents(Mod thorium)
        {
            if (thorium == null || thorium.Name != "ThoriumMod")
                return null;

            var resolved = new ModBuff[ComponentPotions.Length];
            var seen = new HashSet<int>();
            for (int i = 0; i < ComponentPotions.Length; i++)
            {
                if (!thorium.TryFind<ModItem>(ComponentPotions[i], out var potion) ||
                    potion == null || !ReferenceEquals(potion.Mod, thorium) || potion.Item == null)
                    return null;

                int type = potion.Item.buffType;
                if (type <= 0 || !seen.Add(type))
                    return null;

                ModBuff buff = BuffLoader.GetBuff(type);
                if (buff == null || buff.Type != type || !ReferenceEquals(buff.Mod, thorium))
                    return null;

                resolved[i] = buff;
            }
            return resolved;
        }

        public override void Update(Player player, ref int buffIndex)
        {
            if (!ModLoader.TryGetMod("ThoriumMod", out Mod thorium) || thorium == null)
            {
                resolvedMod = null;
                components = null;
                return;
            }

            // Update runs after content setup. Cache only for this exact loaded Mod instance.
            if (!ReferenceEquals(resolvedMod, thorium))
            {
                components = ResolveComponents(thorium);
                resolvedMod = thorium;
            }

            if (components == null || player == null || player.buffImmune == null)
                return;

            // Check every component before applying any immunity or effect.
            foreach (var buff in components)
                if (buff.Type <= 0 || buff.Type >= player.buffImmune.Length)
                    return;

            foreach (var buff in components)
                player.buffImmune[buff.Type] = true;

            foreach (var buff in components)
                buff.Update(player, ref buffIndex);
        }
	}
}
