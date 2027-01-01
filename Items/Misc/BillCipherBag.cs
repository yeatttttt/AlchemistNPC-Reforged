using Terraria;
using Microsoft.Xna.Framework;
using System.Linq;
using AlchemistNPCRebornAgain.Extensions;
using Terraria.ID;
using Terraria.ModLoader;
using static Terraria.ModLoader.ModContent;
using Terraria.Localization;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Terraria;
using Terraria.GameContent;
using Terraria.GameContent.Creative;
using Terraria.GameContent.ItemDropRules;

namespace AlchemistNPCRebornAgain.Items.Misc
{
    public class BillCipherBag : ModItem
    {
        public override void SetStaticDefaults()
        {
            // Use the native endgame boss-bag path, including developer armor.
            ItemID.Sets.BossBag[Type] = true;
        }

        public override void SetDefaults()
        {
            Item.maxStack = 999;
            Item.consumable = true;
            Item.width = 24;
            Item.height = 24;
            Item.rare = 9;
            Item.expert = true;
        }

        public override bool CanRightClick()
        {
            return true;
        }

        public override void ModifyItemLoot(ItemLoot itemLoot)
        {
            itemLoot.Add(ItemDropRule.Common(Mod.FindItem("GoldenKnuckles").Type));
            itemLoot.Add(ItemDropRule.Common(Mod.FindItem("WrathOfTheCelestial").Type));
            itemLoot.Add(ItemDropRule.Common(Mod.FindItem("LaserCannon").Type));
            itemLoot.Add(ItemDropRule.Common(Mod.FindItem("GrapplingHookGunItem").Type));
            itemLoot.Add(ItemDropRule.Common(Mod.FindItem("IlluminatiGift").Type));
            itemLoot.Add(ItemDropRule.Common(Mod.FindItem("BillSoul").Type));
            // Grim Reaper and Revengeance are independent opening-time paths.
            var grimReaper = new LeadingConditionRule(new GrimReaperDropCondition());
            grimReaper.OnSuccess(ItemDropRule.NotScalingWithLuck(ItemType<Equippable.MysticAmulet>(), 5));
            itemLoot.Add(grimReaper);

            var revengeance = new LeadingConditionRule(new RevengeanceDropCondition());
            revengeance.OnSuccess(ItemDropRule.NotScalingWithLuck(ItemType<Equippable.MysticAmulet>()));
            itemLoot.Add(revengeance);
            itemLoot.Add(ItemDropRule.Common(ItemID.PlatinumCoin, chanceDenominator: 1, minimumDropped: 10, maximumDropped: 10));
        }
        private sealed class GrimReaperDropCondition : IItemDropRuleCondition
        {
            public bool CanDrop(DropAttemptInfo info) =>
                info.player != null && info.player.HasBuff(BuffType<Buffs.GrimReaper>());
            public bool CanShowItemDropInUI() => true;
            public string GetConditionDescription() => GetInstance<Buffs.GrimReaper>().DisplayName.Value;
        }

        private sealed class RevengeanceDropCondition : IItemDropRuleCondition
        {
            public bool CanDrop(DropAttemptInfo info)
            {
                // Optional integration must fail closed without losing the bag's other rewards.
                try
                {
                    return ModLoader.TryGetMod("CalamityMod", out Mod calamity)
                        && calamity.Call("GetDifficultyActive", "revengeance") is bool enabled && enabled;
                }
                catch (System.Exception)
                {
                    return false;
                }
            }

            public bool CanShowItemDropInUI() => ModLoader.TryGetMod("CalamityMod", out _);
            public string GetConditionDescription() => "Revengeance";
        }
    }
}
