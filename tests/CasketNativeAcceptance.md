# Dimensional Casket dormant native acceptance receipt

Source: `3df4f002d93932d3fa22f3bb19532cbd89c124ec`. These runs were performed in a disposable, isolated single-player Expert profile with a separately built diagnostic-only package; the main item/UI host remains inactive.

## Native Merchant purchase

Package SHA-256: `DEB07A58DB4917DB0109073360EE46E8509CB7478A3D198C3B5B402D1B0E4D80`.

Actual held-item use and Merchant UI click opened the named native Merchant shop at 2653.9 px. Actual hover displayed Torch (type 8, shop slot 6), engine quote 44 copper, balance 1000 copper. One physical left click (no repeat, shift/control, or right-click) acquired one Torch and debited exactly 44 copper, leaving 956 copper. The purchased item was physically placed into an empty hotbar slot. The native cursor/inventory mirror is a clone and was not double-counted. No hardcoded price assertion.

## Native map close and isolation

Package SHA-256: `9FFA1DD6468FC931B5DFAD961820AB97EC0B90EA23F411E47A25C7D896F978FA`.

Actual item use, Merchant button, fullscreen map button and native map return button were clicked. Native map entry: `talk=-1 shop=0 inventory=False`. All 22 focused checks passed: owned lease released, no item or currency mutation, stale selector callbacks cannot operate on its replacement, exact Casket moved to a different slot cannot retain the lease, ordinary same-vendor replacement closes at normal range, and failed opening after a same-vendor native replacement preserves the replacement shop. Final markers: `NATIVE_CASKET_ACTUAL_MAP_CLOSE_PASS`, `NATIVE_CASKET_FAILED_OPEN_PRESERVES_SHOP`, `ACTUAL_CASKET_UI_DONE checks=22`.

Both isolated clients closed normally; ordinary profile config/input/enabled-file hashes and times and Mods-directory modification time matched the pre-run metadata. No multiplayer or Workshop publication, no intentional achievement action, no purchase replay on the map-close run.

Limits: physical Escape was not verified. Other shop routes were not native-tested; this is not full original Casket parity or authorization to activate the prototype. The fixture hooks and input were confined to the disposable test clients.

## Second route: Demolitionist (source candidate, native pending)

Original behavior: [legacy callback 3](https://github.com/VVV101/AlchemistNPC/blob/96065b4863d06890ba0a6314688b7ae5de203125/Interface/DimensionalCasketUI.cs#L717-L735) (blob `5879a7b691942ff2ebcf4cfc1cb3ad53da3b0b3a`) opens vanilla shop index 4 when a Demolitionist exists. No extra progression gate or alternative vendor in the callback. [Pinned tModLoader shop database](https://github.com/tModLoader/tModLoader/blob/v2026.10.3.1/patches/tModLoader/Terraria/ModLoader/NPCShopDatabase.cs) (blob `61bf394d73475d5e7d66ebf0942e95b87ef6574d`) registers the default named Demolitionist shop and index 4. The prototype independently resolves that exact NPC type and registered nonempty shop, retains the exact displayed NPC instance/slot and opening item context, and sends only the selected route through the existing guarded native opening transaction. It does not expose a third route or alter prices, eligibility, or the native shop inventory.

Controller fixture: 50 checks, including independent Merchant and Demolitionist selections, absent/late/stale Demolitionist rejection, no cross-route or same-type fallback, and unchanged stale-view guards. Range 193, session 79, route manifest 313 mocked checks, pinned 732-source compile successful. Actual Demolitionist UI/purchase/close has not yet been verified; the candidate remains dormant.
