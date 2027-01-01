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
using AlchemistNPCRebornAgain.NPCs;

namespace AlchemistNPCRebornAgain.Interface
{
    // Dormant fixture-only controller. No item override, global UI host or ModSystem
    // calls this class. Only an explicit validated Casket interaction may create UI;
    // Only seventeen explicit ordinary vanilla fixture routes and Architect Torch may request a range lease.
    internal sealed class CasketItemInteractionPrototype : IDisposable
    {
        private const string MerchantCallback = "2", DemolitionistCallback = "3";
        private const string TextPrefix = "Mods.AlchemistNPCRebornAgain.CasketPrototype.";
        private UserInterface ui;
        private Player owner;
        private Item casket;
        private object world, playerFile;
        private RouteTarget[] routes;
        private int casketSlot = -1;
        private CasketSelector selector;
        private DimensionalCasketRangeProof proof;
        private bool selecting, cancelRequested, disposed, previousEscape;
        private volatile bool disposeRequested;

        internal bool SelectorVisible => selector != null;
        internal bool HasOwnedShop => proof?.IsOwned == true;
        internal int DisplayedNpcIndex => routes?.FirstOrDefault(r => r.Callback == MerchantCallback)?.Index ?? -1;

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

        private sealed class RouteTarget
        {
            internal readonly string Callback;
            internal readonly int Type, Index;
            internal readonly NPC Npc;
            internal readonly bool Available;
            private readonly ModNPC ownInstance;
            private readonly Mod ownMod;
            private readonly AbstractNPCShop ownShop;
            internal Func<bool> TargetAdmission => architectTorch ? Exact : null;
            private readonly bool architectTorch;
            private const string ArchitectFullShop = "AlchemistNPCRebornAgain/Architect/Torch";

            internal string Label => architectTorch
                ? Language.GetTextValue(TextPrefix + "ArchitectTorch")
                : Lang.GetNPCNameValue(Type);

            internal static int ArchitectType()
            {
                try { return ModContent.NPCType<Architect>(); }
                catch (Exception) { return -1; }
            }

            private bool OwnArchitect()
            {
                if (!architectTorch) return true;
                try
                {
                    Architect registered = ModContent.GetInstance<Architect>();
                    return Type > 0 && registered != null && registered.Type == Type &&
                        ownMod != null && ReferenceEquals(registered.Mod, ownMod) && registered.Mod.Name == "AlchemistNPCRebornAgain" &&
                        ModLoader.TryGetMod("AlchemistNPCRebornAgain", out Mod loaded) && ReferenceEquals(loaded, ownMod) &&
                        ownInstance != null && ownInstance.GetType() == typeof(Architect) &&
                        ReferenceEquals(Npc.ModNPC, ownInstance) && ReferenceEquals(ownInstance.NPC, Npc) &&
                        ownInstance.Type == Type && ReferenceEquals(ownInstance.Mod, ownMod) &&
                        ownShop != null && NPCShopDatabase.TryGetNPCShop(ArchitectFullShop, out AbstractNPCShop currentShop) &&
                        ReferenceEquals(ownShop, currentShop) && currentShop.NpcType == Type &&
                        currentShop.Name == "Torch" && currentShop.FullName == ArchitectFullShop &&
                        currentShop.ActiveEntries?.Any() == true;
                }
                catch (Exception) { return false; }
            }

            internal bool Resolve(out string name)
            {
                name = null;
                if (!Exact() || !CasketRouteManifest.TryResolve(Callback, Index, out string actual, out _))
                    return false;
                if (architectTorch && !string.Equals(actual, ArchitectFullShop, StringComparison.Ordinal))
                    return false;
                name = actual;
                return true;
            }

            internal RouteTarget(string callback, int type, bool architectTorch = false)
            {
                Callback = callback; Type = type; this.architectTorch = architectTorch;
                Index = type <= 0 ? -1 : Array.FindIndex(Main.npc, npc => npc != null && npc.active &&
                    npc.friendly && npc.townNPC && npc.type == type &&
                    npc.whoAmI >= 0 && npc.whoAmI < Main.npc.Length &&
                    ReferenceEquals(Main.npc[npc.whoAmI], npc));
                Npc = Index >= 0 ? Main.npc[Index] : null;
                ownInstance = architectTorch ? Npc?.ModNPC : null;
                ownMod = ownInstance?.Mod;
                if (architectTorch)
                {
                    try { NPCShopDatabase.TryGetNPCShop(ArchitectFullShop, out ownShop); }
                    catch (Exception) { ownShop = null; }
                }
                Available = Resolve(out _);
            }

            internal bool Exact() => Index >= 0 && Main.npc != null && Index < Main.npc.Length &&
                ReferenceEquals(Main.npc[Index], Npc) && Npc != null && Npc.active &&
                Npc.friendly && Npc.townNPC && Npc.whoAmI == Index && Npc.type == Type && OwnArchitect();
        }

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
            // Fixed independently verified legacy callbacks only. Never enumerate
            // eligible manifest routes or silently enable special/modded shops.
            routes = new[]
            {
                new RouteTarget(MerchantCallback, NPCID.Merchant),
                new RouteTarget(DemolitionistCallback, NPCID.Demolitionist),
                new RouteTarget("1", NPCID.ArmsDealer),
                new RouteTarget("4", NPCID.Dryad),
                new RouteTarget("8", NPCID.Mechanic),
                new RouteTarget("10", NPCID.Wizard),
                new RouteTarget("5", NPCID.Painter),
                new RouteTarget("6", NPCID.DyeTrader),
                new RouteTarget("9", NPCID.Steampunker),
                new RouteTarget("11", NPCID.WitchDoctor),
                new RouteTarget("12", NPCID.Cyborg),
                new RouteTarget("7", NPCID.GoblinTinkerer),
                new RouteTarget("13", NPCID.Pirate),
                new RouteTarget("14", NPCID.Clothier),
                new RouteTarget("15", NPCID.Truffle),
                new RouteTarget("16", NPCID.Stylist),
                new RouteTarget("17", NPCID.PartyGirl),
                new RouteTarget("205", RouteTarget.ArchitectType(), architectTorch: true)
            };
            ui = new UserInterface();
            selector = new CasketSelector(this, usedItem.Name, routes);
            ui.SetState(selector);
            return true;
        }

        // This is the precise entry invoked by the real button. The displayed NPC
        // identity and current resolved name must still agree; never fall back to
        // another vendor, a different route, an empty native shop or a guessed price.
        internal bool TrySelect(UIState displayed, string callbackId)
        {
            if (!Terraria.Program.IsMainThread || disposed || disposeRequested || selecting ||
                selector == null || !ReferenceEquals(selector, displayed) || proof != null) return false;
            RouteTarget chosen = routes?.FirstOrDefault(r => r.Callback == callbackId);
            if (chosen == null || !chosen.Available || !SameContext() || !Idle(owner) || !chosen.Exact() ||
                !DimensionalCasketRangeProof.CanBegin ||
                !chosen.Resolve(out string name))
                return false;
            selecting = true;
            var session = new DimensionalCasketShopSession();
            try
            {
                // Bind exact item slot and shown NPC, then let the range proof
                // observe all native writes before arming. No unowned cancel.
                if (!SameContext() || !chosen.Exact() ||
                    !DimensionalCasketRangeProof.TryOpenOwned(session, owner, casket, casketSlot, chosen.Index,
                        chosen.Npc, chosen.Type, name, () => SameContext() && chosen.Exact(), out proof, out _, chosen.TargetAdmission))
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
            routes = null; casketSlot = -1;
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
            private readonly RouteTarget[] routes;
            private UIPanel panel;
            private UIText status;

            internal CasketSelector(CasketItemInteractionPrototype interaction, string title, RouteTarget[] routes)
            {
                this.interaction = interaction;
                this.title = title;
                this.routes = routes;
            }

            public override void OnInitialize()
            {
                panel = new UIPanel();
                panel.Width.Set(570f, 0f);
                int rows = (routes.Length + 1) / 2;
                panel.Height.Set(139f + 46f * rows, 0f);
                panel.HAlign = 0.5f;
                panel.VAlign = 0.35f;
                panel.BackgroundColor = new Color(73, 94, 171);
                Append(panel);

                var heading = new UIText(title);
                heading.HAlign = 0.5f;
                heading.Top.Set(8f, 0f);
                panel.Append(heading);

                for (int i = 0; i < routes.Length; i++)
                    AddRoute(routes[i], 36f + 46f * (i / 2),
                        i == routes.Length - 1 && routes.Length % 2 != 0 ? 0.5f : i % 2 == 0 ? 0f : 1f);

                status = new UIText(Language.GetTextValue(TextPrefix + "OtherRoutesDisabled"), 0.75f);
                status.Top.Set(38f + 46f * rows, 0f);
                status.HAlign = 0.5f;
                panel.Append(status);
                var close = new UITextPanel<string>(Language.GetTextValue(TextPrefix + "Close"));
                close.Width.Set(130f, 0f);
                close.Height.Set(36f, 0f);
                close.HAlign = 0.5f;
                close.Top.Set(66f + 46f * rows, 0f);
                close.OnLeftClick += (_, __) => interaction.CancelSelector(this);
                panel.Append(close);
            }

            private void AddRoute(RouteTarget route, float top, float align)
            {
                var button = new UITextPanel<string>(route.Label);
                button.Width.Set(250f, 0f);
                button.Height.Set(40f, 0f);
                button.HAlign = align;
                button.Top.Set(top, 0f);
                if (route.Available)
                    button.OnLeftClick += (_, __) =>
                    {
                        if (!interaction.TrySelect(this, route.Callback) && status != null)
                            status.SetText(Language.GetTextValue(TextPrefix + "RouteUnavailable"));
                    };
                else button.BackgroundColor = Color.DimGray;
                panel.Append(button);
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
