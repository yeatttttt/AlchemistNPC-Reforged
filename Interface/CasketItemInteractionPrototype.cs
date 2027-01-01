using System;
using System.Linq;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Microsoft.Xna.Framework.Input;
using Terraria;
using Terraria.GameContent.UI.Elements;
using Terraria.ID;
using Terraria.Localization;
using Terraria.ModLoader;
using Terraria.UI;
using AlchemistNPCRebornAgain.Items.Misc;

namespace AlchemistNPCRebornAgain.Interface
{
    // Dormant fixture-only controller. No item override, global UI host or ModSystem
    // calls this class. Only an explicit validated Casket interaction may create UI;
    // only selection of the native-tested Merchant route can install a range lease.
    internal sealed class CasketItemInteractionPrototype : IDisposable
    {
        private const string MerchantCallback = "2";
        private const string TextPrefix = "Mods.AlchemistNPCRebornAgain.CasketPrototype.";
        private UserInterface ui;
        private Player owner;
        private Item casket;
        private object world, playerFile;
        private NPC target;
        private int targetIndex = -1, casketSlot = -1;
        private CasketSelector selector;
        private DimensionalCasketRangeProof proof;
        private bool selecting, cancelRequested, disposed, previousEscape;
        private volatile bool disposeRequested;

        internal bool SelectorVisible => selector != null;
        internal bool HasOwnedShop => proof?.IsOwned == true;
        internal int DisplayedNpcIndex => targetIndex;

        private static bool ValidItem(Player p, Item item) =>
            Terraria.Program.IsMainThread && !Main.dedServ && !Main.gameMenu &&
            Main.netMode == NetmodeID.SinglePlayer && p != null && p == Main.LocalPlayer &&
            p.active && !p.dead && item != null && !item.IsAir &&
            item.type == ModContent.ItemType<DimensionalCasket>() && item.stack > 0 &&
            p.inventory != null && p.inventory.Take(50).Any(i => ReferenceEquals(i, item));

        private static bool Idle(Player p) => p.chest == -1 && p.talkNPC < 0 &&
            p.sign < 0 && Main.npcShop == 0 && !Main.InReforgeMenu && !Main.hairWindow;

        private bool SameContext() => !disposed && !disposeRequested && !cancelRequested && ValidItem(owner, casket) &&
            casketSlot >= 0 && casketSlot < owner.inventory.Length && ReferenceEquals(owner.inventory[casketSlot], casket) &&
            ReferenceEquals(Main.ActiveWorldFileData, world) &&
            ReferenceEquals(Main.ActivePlayerFileData, playerFile);

        private bool ExactMerchant() => targetIndex >= 0 && Main.npc != null &&
            targetIndex < Main.npc.Length && ReferenceEquals(Main.npc[targetIndex], target) &&
            target != null && target.active && target.friendly && target.townNPC &&
            target.whoAmI == targetIndex && target.type == NPCID.Merchant;

        internal bool TryPresentItem(Player player, Item usedItem)
        {
            if (disposed || disposeRequested || selecting || selector != null || proof != null ||
                !ValidItem(player, usedItem) || !Idle(player) ||
                !DimensionalCasketRangeProof.CanBegin || Main.ActiveWorldFileData == null ||
                Main.ActivePlayerFileData == null || Main.npc == null)
                return false;

            owner = player;
            casket = usedItem;
            casketSlot = Array.FindIndex(player.inventory, 0, Math.Min(50, player.inventory.Length),
                item => ReferenceEquals(item, usedItem));
            world = Main.ActiveWorldFileData;
            playerFile = Main.ActivePlayerFileData;
            previousEscape = Main.keyState.IsKeyDown(Keys.Escape);
            targetIndex = Array.FindIndex(Main.npc, npc => npc != null && npc.active &&
                npc.friendly && npc.townNPC && npc.type == NPCID.Merchant &&
                npc.whoAmI >= 0 && npc.whoAmI < Main.npc.Length &&
                ReferenceEquals(Main.npc[npc.whoAmI], npc));
            target = targetIndex >= 0 ? Main.npc[targetIndex] : null;
            bool available = ExactMerchant() &&
                CasketRouteManifest.TryResolve(MerchantCallback, targetIndex, out _, out _);
            ui = new UserInterface();
            selector = new CasketSelector(this, usedItem.Name, available);
            ui.SetState(selector);
            return true;
        }

        // This is the precise entry invoked by the real button. The displayed NPC
        // identity and current resolved name must still agree; never fall back to
        // another Merchant, a different route, an empty native shop or a guessed price.
        internal bool TrySelect(UIState displayed, string callbackId)
        {
            if (!Terraria.Program.IsMainThread || disposed || disposeRequested || selecting ||
                selector == null || !ReferenceEquals(selector, displayed) || !selector.MerchantAvailable || proof != null || callbackId != MerchantCallback ||
                !SameContext() || !Idle(owner) || !ExactMerchant() ||
                !DimensionalCasketRangeProof.CanBegin ||
                !CasketRouteManifest.TryResolve(callbackId, targetIndex, out string name, out _))
                return false;
            selecting = true;
            var session = new DimensionalCasketShopSession();
            try
            {
                // Bind exact item slot and shown NPC, then let the range proof
                // observe all native writes before arming. No unowned cancel.
                if (!SameContext() || !ExactMerchant() ||
                    !DimensionalCasketRangeProof.TryOpenOwned(session, owner, casket, casketSlot, targetIndex,
                        target, NPCID.Merchant, name, () => SameContext() && ExactMerchant(), out proof, out _))
                {
                    HideSelector(); ClearContext();
                    return false;
                }
                if (!SameContext())
                {
                    proof.Dispose(); proof = null;
                    HideSelector(); ClearContext();
                    return false;
                }
                HideSelector();
                return true;
            }
            finally
            {
                selecting = false;
                if (cancelRequested || disposeRequested) Cancel();
            }
        }

        internal void Update(GameTime time)
        {
            if (!Terraria.Program.IsMainThread || disposed) return;
            if (disposeRequested) { Dispose(); return; }
            bool escape = Main.keyState.IsKeyDown(Keys.Escape);
            bool pressed = escape && !previousEscape;
            previousEscape = escape;
            if (!SameContext() || pressed)
            {
                Cancel();
                return;
            }
            if (proof != null)
            {
                if (!proof.ValidateOrRelease()) { proof = null; ClearContext(); }
                return;
            }
            if (selector != null)
            {
                if (!Idle(owner)) { Cancel(); return; }
                ui.Update(time);
            }
        }

        internal void Draw(SpriteBatch batch, GameTime time)
        {
            if (Terraria.Program.IsMainThread && !disposed && !disposeRequested && selector != null &&
                SameContext() && Idle(owner))
                ui.Draw(batch, time);
        }

        private void HideSelector()
        {
            ui.SetState(null);
            selector = null;
            ui = null;
        }

        private void ClearContext()
        {
            owner = null; casket = null; world = null; playerFile = null;
            target = null; targetIndex = -1; casketSlot = -1;
        }

        internal void CancelSelector(UIState displayed)
        {
            if (Terraria.Program.IsMainThread && selector != null && ReferenceEquals(selector, displayed))
                Cancel();
        }

        internal void Cancel()
        {
            if (!Terraria.Program.IsMainThread) return;
            if (selecting) { cancelRequested = true; return; }
            cancelRequested = false;
            if (selector != null) HideSelector();
            // The narrow native proof determines actual ownership, including
            // replacement, lost item and generation changes; don't reassert UI.
            proof?.Dispose();
            proof = null;
            ClearContext();
        }

        public void Dispose()
        {
            if (!Terraria.Program.IsMainThread)
            {
                disposeRequested = true;
                proof?.Dispose(); // native lease revokes and queues own main-thread teardown
                return;
            }
            if (disposed) return;
            disposeRequested = true;
            Cancel();
            if (!selecting) disposed = true;
        }

        private sealed class CasketSelector : UIState
        {
            private readonly CasketItemInteractionPrototype interaction;
            private readonly string title;
            private readonly bool merchantAvailable;
            internal bool MerchantAvailable => merchantAvailable;
            private UIPanel panel;
            private UIText status;

            internal CasketSelector(CasketItemInteractionPrototype interaction, string title, bool merchantAvailable)
            {
                this.interaction = interaction;
                this.title = title;
                this.merchantAvailable = merchantAvailable;
            }

            public override void OnInitialize()
            {
                panel = new UIPanel();
                panel.Width.Set(360f, 0f);
                panel.Height.Set(185f, 0f);
                panel.HAlign = 0.5f;
                panel.VAlign = 0.35f;
                panel.BackgroundColor = new Color(73, 94, 171);
                Append(panel);

                var heading = new UIText(title);
                heading.HAlign = 0.5f;
                heading.Top.Set(8f, 0f);
                panel.Append(heading);

                var merchant = new UITextPanel<string>(Lang.GetNPCNameValue(NPCID.Merchant));
                merchant.Width.Set(260f, 0f);
                merchant.Height.Set(40f, 0f);
                merchant.HAlign = 0.5f;
                merchant.Top.Set(36f, 0f);
                if (merchantAvailable)
                    merchant.OnLeftClick += (_, __) =>
                    {
                        if (!interaction.TrySelect(this, MerchantCallback) && status != null)
                            status.SetText(Language.GetTextValue(TextPrefix + "MerchantUnavailable"));
                    };
                else merchant.BackgroundColor = Color.DimGray;
                panel.Append(merchant);

                status = new UIText(Language.GetTextValue(TextPrefix +
                    (merchantAvailable ? "OtherRoutesDisabled" : "MerchantUnavailable")), 0.75f);
                status.Top.Set(88f, 0f);
                status.HAlign = 0.5f;
                panel.Append(status);
                var close = new UITextPanel<string>(Language.GetTextValue(TextPrefix + "Close"));
                close.Width.Set(130f, 0f);
                close.Height.Set(36f, 0f);
                close.HAlign = 0.5f;
                close.Top.Set(112f, 0f);
                close.OnLeftClick += (_, __) => interaction.CancelSelector(this);
                panel.Append(close);
            }

            public override void Update(GameTime gameTime)
            {
                if (panel?.IsMouseHovering == true && Main.LocalPlayer != null)
                    Main.LocalPlayer.mouseInterface = true;
                base.Update(gameTime);
            }
        }
    }
}
