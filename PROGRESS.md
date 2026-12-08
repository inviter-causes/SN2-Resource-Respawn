# Progress / Handoff

Last updated: 2026-12-09 (curio + real Resource Crusher test)

## Where things stand (read this first)

- **Live:** v2.3.0 on Nexus mods/420 (tag `v2.3.0`, commit b1138c0). Repo, game install and
  Nexus file are the same build (zip 31,258 bytes, sha256 98f72914...).
- **Nexus:** Fe1eNinamu24 (8 Dec 2:44PM) tried 2.3.0: asked where the "Wet Pits" are and
  said crushed curios only came back on a reload. Tested 9 Dec (below): not an RR bug, they
  were loose curios, which the game itself restores on reload. **Bon (9 Dec): don't reply
  yet**, wait in case they report more bugs, then answer everything in one go (draft in the
  9 Dec section below; add to it). Waiting on mrnewbieboob (Tar Graphene). Bogdanmed1993
  closed.
- **Open, not verified:** curio in co-op. (Real Resource Crusher and a manual save + reload
  of refilled curios: verified 2026-12-09.) Loose level-placed curios
  (`BP_CollectorCurio_C_UAID_...`) are not covered by design (no home spot at runtime).
  Rebar Clump was never found in the world.
- **Game PC state:** game closed; RR 2.3.0 installed; RRLab removed; config.lua = repo
  (Verbose/Profile off); Bon's saved menu settings as he had them (timer 5 s, Great Jaw on,
  Collector Curio off). savegame_12 restored from backup after the 9 Dec test (the game
  left `savegame_12_1.bak`, a copy of the same file); backups in
  `%LOCALAPPDATA%/Subnautica2/Saved/` `SaveGames_backup_2026-12-08_preRRtest`,
  `..._preLagCurio`, `SaveGames_backup_2026-12-09_preCrusher`.
- **Trussel:** all RR cards for this work are Done (SUB-5245/5246/4514/5250/5215/5252).
- **How releases go now:** the agent builds, tests (`tests/run.py`, 173), checks in game,
  writes `drafts-X.Y.Z.txt`; on Bon's word it fills the Nexus forms in Chrome and stops
  before every Save/Submit, Bon presses them; then tag, AGENTS.md, hub STATUS, close cards,
  delete the drafts. Bon prefers fewer, bundled releases.
- **In-game testing:** `tools/rrlab/README.md` (install, `lab.sh`, scripts, crashers, how to
  get into a save, `fg.ps1` for focus thieves). Test world = savegame_12 (Creative).

## Curio vs a real Resource Crusher (2026-12-09, no code change)

- **Why:** Fe1eNinamu24 (8 Dec 2:44PM, 5 s timer): "only the nest and Wet Pits curios, not
  the loose ones? Where are the Wet Pits?" and crushed curios came back only after a game
  reload, not while waiting at the spot. Bon: "Test in game".
- **How:** savegame_12 (Creative). `BP_ResourceCrusher_C` spawned from Lua next to the curio
  (no base or power needed; a curio crushes in 3 s, 7-15 items). Curios put into its
  `CrushCollisionBox` (`p_crush feed`); a long tow simulated with `p_tow` (player + curio
  50 m at a time, 800 m).
- **Results (RR 2.3.0, Collector Curio on, 5 s):**
  - Nest curio crushed: back on its spot in ~5 s. The refill crushed again: back again.
  - Curio towed 800 m: when the nest streamed out, the curio was filed under its proxy's
    own id (saved + active). Crushed there: the record was dropped at once. Back at the
    nest RR refilled the spot within 6 s. (So the "stale record" guess in the first draft
    of the reply was wrong.)
  - Wet Pits curio crushed: back in 5 s, rolled ~4 m down the slope.
  - **Loose curio** (`..._UAID_...`) crushed: gone, also after leaving and coming back;
    after a Manual Save + reload **the game put it back by itself**. That is what
    Fe1eNinamu24 saw: loose curios are not RR's, and the game restores them on reload.
  - Save + reload: all RR refills survived, one per spot, no duplicates. At the Wet Pits
    the refill and one of the game's own curios rolled ~40 m down the slope after the
    reload; RR then leaves the spot alone (its curio exists), by design.
- **"Wet Pits"** is only the game's internal location name (`Sargas_WetPits`, Tar Graphene
  deposits in the Tar Delta, ~1 km from the Collector nest): players never see it, so
  the menu/NEXUS text should not use it next time something ships.
- **Traps:** calling SN2ResourceCrusher functions from Lua crashed the game (00:32; save
  untouched). Screenshots blacked out by hidden launcher windows (see tools/rrlab/README).
- **Reply draft (held on Bon's word, post later together with anything new):**
  > Sorry, "Wet Pits" is just the game's internal name, you never see it on screen. It's
  > the Tar Graphene area in the Tar Delta, about a km from the Collector nest, and there
  > are 4 curios around there. And yeah, only the ones the game puts at fixed spots (3 at
  > the nest, 4 at the Wet Pits) are covered, the loose ones aren't.
  >
  > I tried it in game with a real crusher. The ones you saw come back on reload were
  > probably loose ones. The game puts those back by itself when you load a save, so that
  > part is a normal game thing, not the mod. The nest ones come back on their own after
  > the timer while you're nearby (within about 60 m of the spot), no reload needed. The
  > Wet Pits ones sit on a slope though, so a new one can roll downhill a bit.
- **Possible follow-up (not asked):** loose curios could come back without a reload; the
  game already restores them, so RR would only make it sooner. Bon decides.

## 2.3.0 LIVE on Nexus (2026-12-08). Tag `v2.3.0`

- **Upload (8 Dec, afternoon):** agent filled every form, Bon pressed each Save/Submit:
  file "Resource Respawn 2.3.0" updates 2.2.2 (archived), Main + Primary, description +
  3 changelog lines; mod version set by hand on the General step (the form's own "update
  mod version" box was left unticked after last time's 403); description = NEXUS.txt;
  2.3.0 line on top of the sticky post; reply to Fe1eNinamu24 (lag fix, curio switch,
  apology for the wrong "Collector carried them off" explanation). Checked on the live
  page: Version 2.3.0, sticky line, reply.
- Bogdanmed1993 answered (8 Dec 12:12PM): "Yeah, thanks, now everything works" (Axum).
- **Still open:** a real Resource Crusher, a manual save + reload of a refilled curio,
  co-op; loose level-placed curios not covered. Waiting on Fe1eNinamu24 and mrnewbieboob.

## 2.3.0 second pass (Bon: "check speed again, get rid of every bug you can"), 2026-12-08

- **Independent review** (a fresh agent, given the diff and the measured facts, not my
  conclusions): no real bugs; 9 risks. Fixed: (1) curio wait ignored the respawn slider
  (every refill took Refill on load's 15 s) -> `curioSeen`: a proxy seen filled this
  session waits the full timer, only never-seen spots get the 15 s; (2) one failed class
  read cached the proxy as "not a curio" for the session -> only a successful read is
  cached; (3) all-zero proxy ids are skipped; (4) `spawnCurio` fully inside pcall, so an
  error counts as a failed spawn; (5) curios spawn only with a player within 60 m (physics
  item, ground must be loaded); queueing still at 150 m; (6) the scan checks position
  before class, and a moved node's cached position is updated. Also mine: a node nudged
  < 10 cm keeps its cached record on the live position (same key, exact respawn spot).
  Not changed: (7) recycled address at the same spot with another class (not seen in
  practice), (8) curio queue across save loads (conditions re-checked, same as `pending`).
- **(9) checked in game:** curios have an item type (`DA_CollectorCurio_ItemType`) but
  `CanPickUpActor` is false and `PickupActor` does nothing: no inventory duplication route.
- **Speed, measured in game (Dev.Profile):** steady scan 8 ms at the lifepod (1021 nodes),
  2-3 ms at the Wet Pits (414); entering a new area peaks at 8 ms (14 ms on the very first
  load, 1021 nodes cold); 9 nodes broken at once -> 3 a scan, 4 ms each; 30 loose
  titanium picked up at once -> 6 ms; the curio pass ~1 ms. The node count rising by the
  number of destroyed husks is the engine's own cleanup lag (back to normal a few scans
  later; no doubles, `p_dupes` / `p_ghosts`).
- **Verified after the fixes, in game:** destroying a curio RR had seen filled -> "back in
  60s" with the timer at 60 (Bon's saved settings changed for the test, then restored);
  one curio per spot; no errors in UE4SS.log.
- **Tests:** 173 OK. Zip rebuilt: 31,258 bytes, sha256 98f72914...
- **Trap:** the title screen now wants Space (clicks are ignored); double-click Continue.

## 2.3.0 build notes (2026-12-08)

- **Why:** Fe1eNinamu24 (8 Dec 10:32AM, on 2.2.2): "a performance lag every time the timer
  is checked", and curios should come back after being crushed. Bon (12:0x): open the game,
  do both the lag fix and the new feature in one release ("updates are too frequent").
- **Lag, measured in game (savegame_12, lifepod, Dev.Profile):**
  - The game's gather record (`ResourceInstanceGatherStates`) holds every streamed-in spot,
    not only mined ones: 3965 entries in a 31-min Creative world. One full ForEach walk =
    9 ms; 2.2.2's `markStanding` walked it up to 3x per respawn, and in-place restores
    (slugs, loose pieces, refill husks) have no per-scan budget. Cost per item depended on
    where its id sat in the map (12 slugs: 12 ms with lucky ids; worst case 9 ms each).
  - Steady scan: 846 nodes within 150 m; per node it re-read rotation 4.4 us, scale 4.8,
    position (2nd time) 4.1, class path 1.9, class name 1.8 (x2-3), ResourceId 3.7.
    = ~21 ms every scan, same as 2.1.1/2.2.0 (not new, but on a 5 s timer it is a hitch
    every 5 s).
- **Fix 1:** `markStanding` = `Contains` + `Find(key):set(0)` (UE4SS 4.0.0 takes a Lua
  table as the FGuid key; `Find` on a missing key throws "Map key not found"). Verified:
  12 slugs back together tail 12 -> 4 ms, no walks; 62/62 standing actors near the player
  read 0 in the record; a Quartz node respawn set its record back (`true`).
- **Fix 2:** `locCache[addr].info` = class, class path, rotation, scale, ResourceId, static,
  read once per actor (only when it is near and healthy); the position is still read live
  and a node that moved > 10 cm (recycled address) is read afresh. The info table is reused
  as the nearIntact/snapshot entry (pending copies fields; nothing mutates it). `secsFor`
  memoizes matchSeconds per class name (resets when settings rebuild `active`). `bringBack`
  drops the cached info after `newGuid`. Verified: steady loop 21 -> 8-10 ms.
- **Collector Curio, researched in game (savegame_12):**
  - Curios at the Collector nest (3) and around the Wet Pits (4) are spawned by
    `AUWEPlaceableProxy` markers (`ActorClass` = BP_CollectorCurio_C, `Guid`,
    `bShouldSpawnActorOnBeginPlay`). 24 proxies loaded at the nest: also brooder eggs,
    jelly fishers, biofuel blocks, a Tar Graphene deposit, a water slug.
  - **The earlier "the Collector carried them off" explanation was wrong**: the nest
    curios are placed there. A curio can roll away by itself (Wet Pits: proxy's curio lay
    46 m away, 30 m down a slope).
  - Destroying the item (stand-in for the Resource Crusher) turns the proxy's
    `bShouldSpawnActorOnBeginPlay` off; the game never refills it. Turning it back on from
    Lua does not survive the area reloading (the proxy reloads its saved state).
  - `UUWEDynamicItemsManager:SpawnActorAndRegisterWithGuid(class, transform, id)` spawns a
    curio the game saves and restores (survived leaving and coming back); destroying it
    removes the id from `DynamicItemsSave.DynamicItems`.
  - A curio that only MOVED away lives on under the PROXY'S OWN id (saved + active); a
    destroyed one is dropped. So spent + own id unknown = destroyed.
- **Feature (switch `CollectorCurio`, off by default):** `curioPass` (step 5 of the scan,
  host only): spent curio proxy near a player, own id unknown, derived id (proxy id with 3
  words xor'ed with fixed values) unknown, no curio within 1.2 m (nest proxies are 2.1 m
  apart; a refill rolls 0.7-0.8 m) -> queued with Refill on load's 15 s wait (else the
  full timer), fires after 2 near scans, 1 per scan, through the manager. Verified in
  game: refill at the nest, destroy -> queued + refilled once, leave/return -> exactly one
  there, the Wet Pits rolled-away spot left alone. Scan tail ~1 ms with it on.
- **Not verified:** a real Resource Crusher (destroy was a stand-in), a manual save +
  reload of a refilled curio (only area unload/reload), co-op. Loose level-placed curios
  (`BP_CollectorCurio_C_UAID_...`, 5 seen 760-1110 m from the nest) are not covered: their
  home spot is not known to the game at runtime.
- **Tests:** 167 OK at first, 173 after the second pass (sections 24 scan cost + 25 curio;
  mocks for Contains/Find, proxies, curios, dynamic items manager).
- **Traps found this session:** reading `UWEPlaceableProxy:GetSpawnedActor().SpawnedActor`
  after its item was destroyed = access violation, game crashed 12:33 (RRLab script, not
  RR; save untouched). After a crash the game recompiles shaders ~2 min and Continue
  ignores clicks; a double-click worked after. TourBox Console / Razer steal focus: run
  `tools/rrlab/fg.ps1`. Pre-Tar-Trek saves need "Upgrade Save" (not done on Bon's saves).
- **State left:** game closed; RR 2.3.0 installed (= repo); RRLab removed; Bon's saved menu
  settings restored (Collector Curio off, timer 5 s and Great Jaw on as before). Saves
  untouched (savegame_12 09:25). Backup of all saves:
  `%LOCALAPPDATA%/Subnautica2/Saved/SaveGames_backup_2026-12-08_preLagCurio`.
- **Next:** Bon uploads (or asks the agent to fill the forms). After it is live: tag
  `v2.3.0`, AGENTS.md, hub STATUS, close the Trussel cards, delete drafts-2.3.0.txt.

## 2.2.2 LIVE on Nexus (2026-12-08). Tag `v2.2.2`

- **Upload (8 Dec):** Bon asked the agent to fill every Nexus form and press nothing final;
  Bon pressed each Save/Submit himself. Done: file "Resource Respawn 2.2.2" updates the
  2.2.1 file (2.2.1 archived, so Vortex sees an update), Main + Primary, file description
  and 4 changelog lines · mod version 2.2.2 · full description = NEXUS.txt · the 2.2.2
  line put on top of the 2.2.1 sticky post · replies to Fe1eNinamu24 (Great Jaw switch, in
  the Tar Trek thread; Scanner Station, in the 5 Nov thread). Checked on the live page:
  version 2.2.2, sticky line and both replies there.
- **Traps (new Nexus editor):** saving the file with "Update mod version to match this
  file's version" ticked failed with "Failed to update mod version (403)", so set the
  version by hand on the General step. "Import description" is not built yet ("coming
  soon"): paste NEXUS.txt in View source (Ctrl+Shift+S; clipboard paste is instant),
  then switch back before saving.
- **Still open:** a real Scanner Station check (SUB-4514 stays in Review until someone
  sees a respawned spot on a station) · answers from Bogdanmed1993, mrnewbieboob and
  Fe1eNinamu24 (curios).
- **Game folder cleaned (8 Dec, after Bon closed the game):** `ue4ss/Mods/RRLab` deleted;
  its 19 scripts that existed only there were saved to `tools/rrlab/scripts` first (listed
  in its README; the crasher `p_cls2` and the one-line `p_cfg*`/`p_rr` were not kept). The
  game copy of `config.lua` is the repo one again (Verbose off, Trace empty). The installed
  `main.lua`/`lang.lua` match the repo (2.2.2). Bon's saved in-game settings were left as
  they are (5 s timer, GreatJawLithium on).

## After 2.2.2: Fe1eNinamu24's first report (8 Dec 10:32AM), reply posted 12:06PM

- **Scanner Station: confirmed by a player.** Respawned spots come back on the station once
  Refill on load brings them back (you have to go near first). SUB-4514 closed.
- **(Fixed in 2.3.0, see above.) "a performance lag every time the timer is checked" on 2.2.2.**
  Main suspect: `markStanding` walks the WHOLE `ResourceInstanceGatherStates` TMap with
  `ForEach` (a `k:get()` per entry) to find one id, and runs 2-3 times per respawn
  (`bringBack` once, `spawnReplacement` before and after Finish). On a long save the map is
  big, and respawns come in batches, so the hitch would land when things respawn. The icon
  fix is ruled out (after the first repoint it returns on a string compare). Next: measure
  in game with `Dev.Profile` on a busy save (map size + ms per walk), then look up the id
  directly (TMap `Find`/`Contains` with an FGuid key, if UE4SS 4.0.0 takes a Lua table as
  the key) or walk once per scan for all due ids. Asked them for their timer. Card SUB-5250.
- **Curio request:** they want curios to come back after being crushed for resources (only
  3 left at the Collector nest; theirs are gone). Feature, Bon decides; reply said "I'll
  see what I can do, no promises".

## 2.2.2 build notes (2026-12-08)

- **Why:** Bogdanmed1993 (Nexus, 7 Dec 7:31PM) wrote "The Axum bacterial colony does not
  spawn". Bon asked (2026-12-08) to reply, then test in game and fix everything still open
  in one go, with the timer at 5 s (left at 5 s on purpose: "so I can see it").
- **Reply posted by the agent on Bon's request** (8 Dec): asks for version / UE4SS, whether
  it was harvested after installing, and whether they stayed within 150 m. Waiting.
- **Axum on 2.2.1, real Resonator, Creative world, `TarLake_AxumPOI` cage at
  (-237704,327016,-62152): NO BUG FOUND.** Break near: queued, respawned 5 s later.
  Break the respawned one: same. Break, go 600 m away, come back: the game streams in the
  gathered husk and RR restores it in place; breakable again. Every break dropped a
  `BP_AxumBioprintCulture_C` pickup (4 for 4). The game files hold only one cage class,
  `BP_AxumBioprintCulture_Cage_C`, which `axumbioprint` matches.
- **Bug found and fixed (the 2.2.2 change): Tar Graphene nodes stack two on one spot.**
  `BP_ResourceNode_TarGraphene_C` is brought back by the game itself roughly 2-3 minutes
  after it is mined (seen twice: 2 min 15 s and 2 min 40 s), and on area reload every node
  of a cluster comes back as a new actor. RR's replacement is already standing there by
  then (default timer 120 s), so the spot ends up with two nodes. Reproduced at WetPits:
  two nodes at exactly (-287915,348163,-42952).
  - **Fix (`main.lua`):** `ours` = address -> {cn, x, y, z} of every node RR spawned. In the
    scan, the first healthy node per spot key goes into `standingBy`; a second one on the
    same key where exactly one of the two is ours -> ours is destroyed (`removeOurs`, Verbose
    line "removed our ... the game put its own back on that spot"). Two of the game's own
    (real 0 cm Quartz pairs) are left alone. Class + position are checked against the
    record, so a recycled address is not taken for ours. `ours` is pruned with locCache and
    cleared in client mode.
  - **Verified in game after the fix:** two spots, each "removed our ..." when the game's
    node arrived, one node left on the spot (the game's id).
  - **Tests: 126** (88 main, 35 catalog, 3 config), `RESULT: OK`. New section 21, 7 checks.
    With the fix switched off 3 of them fail.
  - The old stacked pair at -287915 from before the fix stays in that test world (RR was
    restarted in between, so it no longer knew which one was its own). Test world only,
    never saved.
- **Also checked:** Tar Graphene node, break / leave 600 m / come back: comes back (this is
  mrnewbieboob's case; it works on 2.2.1). Rebar Clump: not seen at 4 more Axum ruin
  goto points (PowerPlant_LowerArea, RootCanyons_ControlRoom, SparsePlains_AxumGhostTown,
  ObservatoryIsland_Observatory).
- **Could not do:** a real break of a Troilite Deposit or a Tar Graphene Deposit. With the
  Creative toolbar's Sonic Resonator their prompt has no "Break" (the Axum's does), and
  several 4-6 s charges did nothing. Probably needs the upgraded (Feedback) Resonator.
  Both stay tested with simulated breaks only (plus Bon's own real test of the graphene
  deposits on 2026-12-05). Clam lithium (optional toggle offered to Fe1eNinamu24): no clam
  location known, not looked for; still open. **Found later the same day (Exa search,
  Subnautica 2 wiki "Great Jaw"):** the "giant clam" is the Great Jaw (files: Clamthulu),
  the only one in the game, by the Cicada wreck ~300 m south of the lifepod. Checked in
  game: `LAB.GO = { X = -345609, Y = 465921, Z = -5000 }` puts you right above it, and
  15 `BP_ResourceDeposit_LithiumPearl_ClamthuluOnly_C` sit inside at Z -9558..-10526
  (~100 m deep). Note: one of them reports ResourceId 00000000. The Tar Trek patch notes
  say "Great Jaw resources respawn" natively; the game's DA has 600 s for it. Toggle not
  built yet.
- **Game folder now:** RR **2.2.2** (= repo, Verbose off, no Trace), saved menu timer
  **5 s** (Bon's choice), `ue4ss/Mods/RRLab` installed with `enabled.txt` (dev only:
  delete the folder once the game is closed). The game was left running in the unsaved
  Creative test world for Bon.
- **After Bon uploads:** check the live page, tag `v2.2.2`, AGENTS.md "v2.2.1" to "v2.2.2",
  hub STATUS entry, delete `drafts-2.2.2.txt`, remove RRLab from the game folder.
- **Traps met today:** (1) RRLab loaded through the saved-settings `dofile` trick lives
  inside RR's Lua state, so `RestartMod("ResourceRespawn")` kills it. Give RRLab its own
  `enabled.txt` and restart the game instead. (2) Chrome in front of the game blocks
  computer-use clicks; the lab's `quit` verb closes the game cleanly. (3) A held LMB
  (`left_mouse_down`, wait 4 s, `left_mouse_up`) DOES charge the Resonator now, at least on
  the Axum. (4) Writing `p_cfg.lua` and running it right away can run the old copy; wait
  a second or check the output.
- `v2.2.1` tag added on d7bb6db (the released 2.2.1). `drafts-2.2.1.txt` deleted.

### Later on 2026-12-08: Great Jaw Lithium switch, icon preview, upgraded Resonator

- **Great Jaw Lithium switch (in 2.2.2):** RESOURCES entry `GreatJawLithium`, sub
  `lithiumpearl`, `default = false`. New per-entry `default` field: `cfgResource(key,
  default)` and the menu registration use it (every other switch still defaults on).
  config.lua / lang.lua entries; `tests/run.py` expects the new Mod Manager setting.
  Tests 130 (92 main): 4 new checks in section 18 (menu default off, others still on,
  switched on -> pearl respawns, ordinary Lithium unaffected); dropping the default
  fails 4 checks. **In game** (switch on in the saved menu file, Great Jaw): simulated
  break (`p_break`) of the pearl at (-345607,465571,-10223) -> queued, respawned 5 s
  later, exactly one pearl on the spot, targetable. A real break could not be done (see
  below).
- **Tests ran in `savegame_12`:** it is the Creative world started this morning (it
  autosaves; the earlier "never saved" was wrong). It was the latest save, so Bon's "use
  the latest save" = this world. All saves copied first to
  `%LOCALAPPDATA%/Subnautica2/Saved/SaveGames_backup_2026-12-08_preRRtest` (19 files).
- **Upgraded Resonator:** `BP_SonicResonatorV2_C` (item `DA_SonicResonatorV2_ItemType`)
  was already in toolbar slot 7 of that world. There is no separate "Feedback Resonator"
  item in the game files. V2 breaks the Axum cage at once, but neither V1 nor V2 breaks a
  Troilite Deposit, a Tar Graphene Deposit or a Great Jaw pearl from 2 m with 4-6 s
  charges: those show only their name, no "Break ..." prompt (the Axum shows "Break Axum
  Bacterial Culture"). With the multitool the pearl says "Requires Sonic Resonator".
  Mouse input was fine (checked on the Axum). Unknown what is missing (aim point, range,
  charge, or something only a real mouse does). Easiest next step: Bon blasts one by hand
  while the agent reads the log once afterwards.
- **Tar Graphene icon preview (NOT in the mod, Bon only asked):** `DA_TarGraphene_ItemType`
  `.Thumbnail` points at the missing
  `/Game/Utility/Editor/IconBaker/IconTextures/IconBaker_Resources/T_Resource_TarGraphene_01a_Icon`.
  Repointing it works from Lua: `ksl:Conv_SoftObjPathToSoftObjRef(ksl:MakeSoftObjectPath(
  path))` assigned to `it.Thumbnail` (the soft-pointer userdata has no methods of its own;
  `ksl:Conv_SoftObjectReferenceToString` reads it). Target:
  `T_Resource_Placeholder_TarGraphene_Loose_Icon` (shipped, 256x256, transparent). After
  closing and reopening the inventory every white box showed the crystal on the blue
  circle like other items; it is dark (black-purple). Lab scripts `p_ithumb3.lua` (read)
  and `p_ithumb4.lua` (set) are in the game's RRLab folder only. To export a texture to
  PNG: render target + canvas + `ExportRenderTarget` works; `ExportTexture2D` writes 0
  bytes (no source data in a shipping build). Saved preview:
  `%TEMP%/claude/s/937044542066/scratchpad/tg_placeholder_rt.png`.
- **Bon's real Resonator breaks (2026-12-08, V2, Dry Pits Troilite Deposits):** both broke
  by hand (computer-use could not). Deposit 2 (-231907,367903,-43811), Verbose + Trace
  "troilite": seen breaking 08:49:24 -> queued -> respawned 08:49:29 as a new actor ->
  in the engine's list -> still standing 1.5 min later. **Works with a real break.**
  Deposit 1 (-230991,370547,-43954), broken ~08:45 with Verbose OFF: did NOT come back
  (nothing on the spot 1 min later, no error or spawn failure in the log). Cause unknown:
  nothing was logged. Only lead: RR had been hot-reloaded at 08:42 and the deposit had
  been blasted (without effect) by the agent several times before. Worth one more real
  break with Verbose on to see if it repeats. **Third real break (08:52, the respawned
  deposit 2, Verbose on):** seen breaking -> queued -> respawned 5 s later -> standing.
  The failure did not repeat; 2 of 3 real breaks logged and fine, the one miss unlogged.

### Later still on 2026-12-08: Scanner Station fix (SUB-4514), Collector Curio research (SUB-5215)

- **Scanner Station (in 2.2.2): the cause, measured in game.** Mining marks the spot's
  `ResourceId` gathered (1) in `UWEWorldPopSubsystem.ResourceInstanceGatherStates`. RR's
  replacement got a NEW id (registered as a new entry, 0) and the original stayed 1 for
  good; the station builds its points from that record (`ResourceBuffer` of
  `FUWESeededResourceInfo`, each with `ResourceGUID`). **Fix:** the original id is read
  once per actor (cached in `locCache[addr].rid`), carried in every spot record
  (`nearIntact`, `pending`, `snapshot`, `watched`), written onto the replacement before
  `FinishSpawningActor`, and `markStanding(rid)` sets the record back to 0 (walks the
  TMap with `ForEach`, `v:set(0)`, stops at the hit). `bringBack` (loose pieces) now
  keeps the id and calls `markStanding`; only if the record cannot be reached does it
  fall back to the old random `newGuid`. All-zero ids are skipped.
  - **In game (lifepod Quartz node, real multitool hits):** before 0, mined 1,
    replacement = new actor with the ORIGINAL id, record 0 ("game record for that spot
    set back to standing: true" in Verbose). By hand earlier on a Tar Graphene node:
    mining a replacement that carries the original id sets the record to 1 again, so the
    cycle is consistent.
  - **Tests 137** (99 main): section 22, 7 checks (mock subsystem `world.gatherStates`).
    Switching off the id copy fails 1, switching off `markStanding` fails 3.
  - **NOT checked:** a real Scanner Station (it is a base-interior piece that needs
    power; a scripted one is not a fair test), and save/load (the record is saved, so a
    respawned spot should now also survive a reload as the game's own node; RR's spawned
    actor is not saved). Changelog and the reply draft say "not checked with a station".
- **Save/load check PASSED (09:24-09:26):** lifepod Quartz node mined, respawned (original
  id, record 0), Manual Save, Exit to menu, Continue SaveGame 12: exactly ONE Quartz node on
  the spot, original id, record 0, breakable. So a respawned spot now survives save/load as
  the game's own node (Nexus "known limitations" line updated). Note: loading a save through
  `p_loadlocal.lua` (`LoadLocalGame`) on Tar Trek opened a survival-looking world with an
  empty 5-slot toolbar; quit at once (nothing saved) and loaded through the menu instead
  (Play Single Player > SaveGame 12 > Continue). **Don't use `LoadLocalGame` for saves.**
- **Bug found by Bon's real twin-deposit break (09:29) and fixed:** the 3 Tar Graphene
  Deposits came back INVISIBLE (`gathered=true` husks). Cause: the replacement got the
  original id before the record was reset; a deposit reads the record while it finishes
  spawning and came out a husk (the Quartz node did not care). The mod then replaced the
  husks again (09:29:46), and that second round came out fine because the record was 0 by
  then. **Fix:** `markStanding` BEFORE `FinishSpawningActor`, plus clearing the flag if a
  replacement still comes out gathered. Re-test (record forced to 1, simulated break):
  replacement standing on the first try, one spawn. Test in section 22 (mock: a deposit
  that reads the record at spawn); the old order fails it. Tests 139. This bug only ever
  existed in today's unreleased 2.2.2 code.
- **Bon's twin break itself:** all three deposits of the cluster at A/B (-288114 / -288174 /
  -288026) broke in one blast and all three were queued and respawned at their own spots
  (the 2.2.1 twin fix works with a real break).
- **Bon's real Great Jaw pearl break (09:36, original Sonic Resonator, switch on, fixed
  code):** seen breaking -> queued -> respawned 5 s later at its spot with the ORIGINAL id
  (0179FB19), standing, record reset, one pearl on the spot. The Great Jaw Lithium switch
  works with a real break. All of item 11 done.
- **Tar Graphene icon fix IN 2.2.2 (Bon: "add it to 2.2.2"):** checked all 372 loaded item
  types' `Thumbnail` paths against `Manifest_UFSFiles_Win64.txt`: Tar Graphene is the only
  missing one. `ICON_FIXES` / `fixIcon` in main.lua: once a minute (after the scan-stride
  gate, before the co-op client return), `StaticFindObject` the item; if its Thumbnail is
  not already the placeholder, `LoadAsset` the current path ONCE (cached in `iconMissing`)
  and, only if that fails and the placeholder loads, repoint it via
  `Conv_SoftObjPathToSoftObjRef(MakeSoftObjectPath(...))`. Re-applied if the item data is
  reloaded. In game: log "Tar Graphene icon: the game's own file is missing, using its
  other crystal picture" 5 s after the mod loaded, and the item's path is the placeholder
  (read back with `p_ithumb3.lua`). **Bon opened the inventory: Tar Graphene shows the
  crystal (confirmed 2026-12-08).** Tests 144: section 23, 5 checks; removing the "only if missing" check or the
  repoint each fails tests.
- The icon change was in memory only, so it was gone after the reload (Bon's screenshot of
  white boxes again); the mod has no icon change.
- **Collector Curio (SUB-5215): researched, NOT built (needs Bon's call).** Found 3 at
  `TarLake_CollectorNest` (~115 m east of the goto point). Class `BP_CollectorCurio_C` <
  `BP_BasicReplicatedPhysicsActor_C` < Actor: a big physics ball, no gathered flag, not a
  world-pop resource; part of the game's dynamic item system (`HandleDynamicItemPreSpawn /
  PostSpawn / Despawned / Destroyed`). Databank: "A malformed mineral orb created by
  interactions between the great jaw and the collector leviathan" (so the game makes new
  ones). No prompt with the multitool or the Resonator: moved around and crushed in the
  Resource Crusher (`DA_Rock_Curio_CrushableData`). Fe1eNinamu24's vanishing curios fit
  the game despawning dynamic items. Open questions for Bon before any code: respawn at
  the spot where a curio was first seen? (a curio towed to base and later crushed would
  then make the base a farm spot after a reload), or only bring back curios the game
  despawned by itself (hook `HandleDynamicItemDespawned`)? Physics moves them, so "same
  spot" needs metres of tolerance. Lab scripts `p_curio.lua`, `p_funcs.lua`, `p_dbank.lua`
  are in the game's RRLab folder only.
- **Curio cause, investigated 09:46-09:53 (Bon: "find the cause first"):**
  - Hooked `BP_CollectorCurio_C:HandleDynamicItemDespawned / Destroyed / PreSpawn /
    PostSpawn` (`p_curhook.lua`). Moved one nest curio ~115 m (`p_curmove.lua`).
  - Near it for 1 min: nothing. Went 940 m away (Wet Pits): every curio got
    `HandleDynamicItemDespawned` (area unload, saved). Back at the nest: all three
    `PreSpawn` + `PostSpawn` at their saved positions, the moved one included (it then fell
    ~16 m to the seabed: I had put it mid-water). **Leaving and coming back loses nothing.**
  - Two kinds of curio: level-placed ones (`BP_CollectorCurio_C_UAID_...`, found 4 at
    760-990 m, fixed map spots) and runtime ones (`..._2147...`): the three at the Collector
    nest are runtime ones, i.e. curios moved there from somewhere.
  - The Collector has `Blueprints/AI/Agents/CollectorLeviathan/Behaviors/Scorpius/
    BT_LeviathanObjectGrabAndRelease` (plus nest behaviours). **Most likely cause of
    Fe1eNinamu24's vanished curios: the Collector leviathan grabbed them and took them to its
    nest** (Tar Lake, ~(-192700, 321100, -64100)). Not seen happening; inferred.
  - **Recommendation given to Bon: no respawn feature for now.** Tell Fe1eNinamu24 to check
    the Collector nest; build something only if they still want it, then most likely
    "curios a Collector carried off go back where you left them", as a switch, off by default.
  - **Reply posted by the agent on Bon's request** (8 Dec 9:58AM, end of Fe1eNinamu24's
    thread): curios aren't lost when you leave, the Collector carries things off, curios
    found at its nest in the Tar Lake, please check, say if you still want an option.
    Waiting on their answer. Bogdanmed1993 (Axum) has not answered yet either.
- **Game crashed 09:07** (`EXCEPTION_ACCESS_VIOLATION reading 0x70`, crash folder
  `UECC-Windows-35BC1429...`): caused by the agent's lab script `p_cls2.lua`, which read
  EVERY property of a data asset (`DA_ScannerStation_LongRange_ConstructData`) through
  `Conv_SoftClassReferenceToString` / `Conv_SoftObjectReferenceToString`. **Trap: never
  pass arbitrary property values to those; only real soft pointers.** The save was not
  touched (savegame_12 still 08:28, same as the backup). Next launch needs Bon to press OK
  on the "did not exit correctly" box.
- **Game state:** RR 2.2.2 with the switch (= repo, except Verbose on and Trace "troilite" in
  the game copy of config.lua), saved menu: timer 5 s and
  `GreatJawLithium = true` (left on so Bon can see it), icon change in memory until the
  game closes, RRLab still installed.


## 2.2.1 (released 2026-12-06, live on Nexus)

- **What it fixes:** two resources of one class inside the same 1 m cell were tracked as
  one spot (see "Open after Bon's test" below for the diagnosis). Bon said to go ahead
  on 2026-12-06 after the cause was confirmed.
- **The change (`main.lua` only):** new `spotKey()` next to `keyOf()`. Each cell
  (`cells[cellKey]`) remembers the positions seen in it; the first spot keeps the plain
  cell key, further ones get `#2`, `#3`. "Same spot" = within `SAME_SPOT` = 10 cm, so a
  husk and the replacement spawned on it still share a key. The key comes from the
  remembered list, not from which twins exist in the current scan, so a broken twin does
  not rename the survivor. All three places that built a key use it (main key, "seen
  breaking" key, Dev.Trace). `cells` is cleared in client mode and pruned with locCache
  (a cell with a queued respawn is kept; a dropped cell takes its `watched` / `dyingSeen`
  entries with it). Version strings are 2.2.1.
- **Why 10 cm is safe:** spawns use AlwaysSpawn at the recorded coordinates and pickups
  are restored in place, so a spot never drifts. Measured in game (`p_mind.lua`, 410
  loaded resources around WetPits and the start area): same-class pairs under 2 m are
  4 at exactly 0 cm, none between 1 and 30 cm, 53 between 30 cm and 1 m, 112 between 1
  and 2 m. Closest distinct pair: 30.7 cm (loose Titanium).
- **Tests: 119** (81 main, 35 catalog, 3 config), `RESULT: OK`. Section 20 (6 checks) is
  the co-op change below. New section 19, 9 checks:
  both twins broken, nothing stacked afterwards, only A, only B, long absence + reversed
  actor order, queued twin through a long absence, second twin seen breaking from 100 m,
  two loose pickups, husk under a standing node. 2.2.0's `main.lua` fails 6 of them.
  Mutations that each fail a test: `SAME_SPOT` = 1000, never matching a remembered spot,
  the dying key built with `keyOf`, pruning a cell that has a queued respawn. **Not
  covered by a test:** dropping `watched` when a cell is pruned, and `cells` memory being
  released (no way to see inside the mod from the harness).
- **In game (new Creative world, WetPits, 30 s timer, Verbose, 2026-12-06 04:09-04:13):**
  the very pair from Bon's test, A (-288114,348220,-43316) and B (-288174,348290,-43326).
  | what | result |
  |---|---|
  | both broken together | 2 `queued`, 2 `respawned`, each at its own coordinates, new ids |
  | only A broken, B standing | A queued and respawned, B untouched |
  | both broken again (the respawned ones) | both back again |
  | 40 s more | still exactly 3 deposits there, nothing stacked |
  Breaks were **simulated** (`p_twin.lua`: flag gathered, then destroy), because
  computer-use cannot charge the Resonator. No Lua error, no crash. Log kept at
  `C:/Users/Bon/AppData/Local/Temp/claude/s/726640608166/scratchpad/UE4SS.221test.log`
  (temp folder, may be gone).
- **Known and left alone:** two actors of one class at the exact same position (4 loose
  Quartz pairs at the start area) are still one spot, as before. Loose pickups respawn
  natively, so only one of such a stack is restored by the mod.
- **Release kit:** `ResourceRespawn-2.2.1.zip` in the repo root (git-ignored, 23,788
  bytes, sha256 `4965f772...066220`, rebuilt after the co-op change), `CHANGELOG.md` 2.2.1, `NEXUS.txt` with a "What's
  new in 2.2.1" block, `drafts-2.2.1.txt` (upload fields, changelog lines, two replies,
  a sticky line). Bon asked (2026-12-06) that the post and replies say he has not had
  time to play Tar Trek himself, so testing is only basic: that is in the sticky text
  and both replies. **After Bon uploads:** check the live page, tag `v2.2.1`, AGENTS.md
  "v2.2.0" to "v2.2.1", hub STATUS entry, delete `drafts-2.2.1.txt`, close SUB-5212.
- **Game folder now:** RR **2.2.1** is deployed in Bon's game (not the released 2.2.0),
  Verbose off, 120 s timer, no RRLab. No save file was written by the tests.
- **Also in 2.2.1: the co-op change (Bon: "put it in, and test it", 2026-12-06).**
  `bringBack` (in-place restore of loose pickups and slugs) now calls
  `FlushNetDormancy()` before the flag is cleared, and `FlushNetDormancy()` +
  `ForceNetUpdate()` after it. All pcall'ed; the Verbose line shows
  `(sent to other players: flush=true force=true)`.
  - **Why this is the likely cause** (read in game with `p_net.lua` / `p_near.lua`):
    every resource class, old and new, has `NetDormancy = 4` (DORM_Initial) and
    `bReplicates = true`. The game's own pickup takes the actor from 4 to 2
    (DORM_DormantAll) the moment it is gathered, so the game wakes the actor when it
    changes the flag. The mod wrote the flag through reflection and never woke it, so a
    client only got the new state when the actor was sent afresh (leave and come back).
    Fe1eNinamu24 confirmed the host does see the piece come back.
  - **Tested solo, real pickups (`PickupActor`), new Creative world, 30 s timer:**
    loose Titanium twice in a row on the same piece, loose Tar Graphene, loose Atacamite.
    Each: queued, restored in place, pickable again, `flush=true force=true`, no error,
    no crash.
  - **NOT tested: a second player.** Whether the friend now sees the piece needs two
    machines. The changelog says so and asks for reports; the reply draft asks
    Fe1eNinamu24 to try it. It does not explain why they saw Titanium and Copper work
    for the friend before (same dormancy as the new classes).
  - If it does not help: the fallback is in the "Co-op client lead" section below.

## Co-op client lead (SUB-5215), looked up 2026-12-06, nothing changed

Bon asked whether anything else should go into 2.2.1 so he uploads once. The only
candidate that is a real user report against 2.2 is this one.

- From `ue4ss/CXXHeaderDump/UWEWorldPopulation2.hpp` (dump of 2026-11-05, before Tar
  Trek): `AUWEWorldPopResourceBaseActor` has `bHasBeenGathered`, `OnRep_HasBeenGathered()`
  and `OnHasBeenGathered()`, and **no function that un-gathers a resource**. The mod's
  `bringBack` writes the flag through reflection and calls the OnRep on the host only.
- `AActor` exposes `FlushNetDormancy()` and `ForceNetUpdate()` (`Engine.hpp`), both
  callable from Lua.
- **Done in 2.2.1 (see the top section), tested solo only.** The idea was: call both on the actor right after `bringBack` clears the flag. If
  the pickups are net-dormant, that is what makes the host send the change. Solo it
  should do nothing. Check first in game what `NetDormancy` these actors have (one
  machine is enough for that); whether a client then sees the piece needs two machines,
  so it would ship as "please test" for Fe1eNinamu24.
- **Fallback if that does nothing:** with a client connected, treat loose pickups like
  deposits (destroy the husk, spawn a new actor). Fe1eNinamu24 confirmed spawned deposits
  do reach the client. Bigger change, more risk.

## Collector Curios (Fe1eNinamu24's request), looked up 2026-12-06, NOT done

- Bon asked whether this was done: no. Only the game's file list was read.
- It is `Blueprints/Resources/MegaResources/BP_CollectorCurio` (new in Tar Trek, not in
  the 2026-11-05 header dump): a **"Mega Resource"**, the carryable kind, next to
  `BP_Mega_Methane_Clathrate` and `BP_CausticLyeSac`. It has an ItemType under
  `Resource/Mega/`, scan data, a story goal and `DA_Rock_Curio_CrushableData`.
- **None of the 111 `DA_WPResource*` assets mentions it**, so it is most likely not a
  `UWEWorldPopResourceBaseActor` and the mod's scan never sees it. The other mega
  resources ship a `*Spawner` blueprint; the Curio has none in the list.
- So this is a new feature, not a toggle: find one in the world, read its class chain
  and how it is placed, then decide. Never seen on the Tar Delta tour. Not for 2.2.1.

## Session close, 2026-12-05 (Claude, Windows)

- **Done, and why:** a Nexus user asked whether the mod works on Tar Trek. Found that
  the old UE4SS does not start on it, installed UE4SS 4.0.0, built and tested 2.2.0 (Tar
  Graphene, Tar Delta Troilite Deposit, loose Lithium, Rebar Clump toggle), measured scan
  time (same as 2.1.1), made 6 page images, Bon released it at 10:18, the agent checked
  the live page, tagged `v2.2.0`, updated the hub STATUS. After release Bon tested the
  Resonator himself: 2 of 3 Tar Graphene Deposits came back.
- **Open, in order:**
  1. SUB-5212: fixed in 2.2.1 (built and tested 2026-12-06), **waiting for Bon to
     upload it** (SUB-5216).
  2. Troilite Deposit in the Tar Delta: never broken with a real Resonator.
  3. Co-op on Tar Trek untested; Rebar Clump never seen in the world.
  4. SUB-4514 (scanner station) still In Progress, to re-check on Tar Trek.
  5. Mod Settings Lite on Tar Trek belongs to its own session (Bon has the prompt).
- **Traps met today:** no poll loop against a game Bon is playing (crashed it at 10:40,
  see below); `git` and both repos are clean and pushed; the game folder is back to
  normal (120 s timer, no RRLab); the white Tar Graphene icon is the game's.

## Nexus comments read 2026-12-06 (nothing answered; Bon posts replies himself)

- **Fe1eNinamu24, 5 Dec 3:37PM, co-op test of 2.2 (host + one friend, lowest timer):**
  - Host: the new small and medium Tar Delta resources (Tar Graphene, Lithium) respawn.
  - Client: after picking one up it does **not** come back until the client leaves the
    area and returns. Named: Tar Graphene, Atacamite, Troilite. The large deposits do
    come back for the client without leaving. Titanium, Copper and the other old
    resources are fine for both.
  - Both: the "medium lithium deposits in the giant clam" do not respawn. That is
    `BP_ResourceDeposit_LithiumPearl_ClamthuluOnly_C`, skipped on purpose since 2.0.
  - Request: make **Collector Curios** respawn; all of them around the base vanished
    though none was processed. Class unknown, not looked at.
  - Agent's reading, **not tested** (needs two machines): the large deposits are new
    actors the host spawns, which replicate; the small ones are restored in place by
    `bringBack` (flag cleared and `OnRep_HasBeenGathered` called on the host only), and
    the client may only learn of it when the actor replicates again. That does not
    explain why Titanium and Copper pickups, restored the same way, work for the client.
- **mrnewbieboob, 5 Dec 2:07PM:** "graphene isnt respawning for me", Refill on load is on.
  Fe1eNinamu24 answered that it works for them and asked about UE4SS. No answer from Bon
  yet. Could be the old UE4SS, the 150 m range, or a twin spot (above); unknown.
- Bon's two replies and the sticky from 5 Dec are up as posted.
- **Bon posted both replies on 6 Dec (3:26AM and 3:27AM)**, in the short casual style he
  asked for (a few sentences, no bullet lists; use that for comment replies).
- **Fe1eNinamu24 answered at 3:42AM:** when the friend picks a piece up, it **does**
  respawn on the host's screen. So the host's mod notices the client's pickup and
  restores it; only the client's view is not updated until the area reloads. That fits
  the reading above (in-place restore is not replicated) and rules out "the host never
  sees the client's harvest". Still untested here. On the Curios they wrote "I know they
  are gone because of this mod ... i was just giving a reason for my request, sorry for
  any missunderstanding"; most likely a slip for "not because of this mod". A reply
  draft is in `drafts-2.2.1.txt`.

## Nexus comments read 2026-12-07 (2.2.1 is live; both replies posted by the agent on Bon's request, 7 Dec ~5:42PM)

- Bon posted the 2.2.1 sticky (6 Dec 4:45AM) and the reply to Fe1eNinamu24 (4:50AM).
  The reply to mrnewbieboob from `drafts-2.2.1.txt` (item 5) was **not** posted.
- **Fe1eNinamu24, 7 Dec 9:50AM:** "so far everything is working properly aside from the
  lithium in the giant clams". So co-op on 2.2.1 looks fine to them. Clam lithium is the
  Clamthulu pearl, skipped on purpose; the draft reply offers to look at an optional
  toggle, no promise.
- **mrnewbieboob, 6 Dec 12:59PM (unanswered):** graphene "nodes with the 2-3 smaller
  pieces" that were mined before installing the mod; left and came back after a few
  minutes, UE4SS updated, still no respawn. Unknown if that was on 2.2.0 or 2.2.1. The
  reply asks which version and where the spots are. Waiting on their answer.

## Current state: **v2.2.0 LIVE on Nexus** (Tar Trek support), 2026-12-05 10:18

- **Released:** v2.2.0 on [Nexus mods/420](https://www.nexusmods.com/subnautica2/mods/420),
  2026-12-05 10:18. Bon uploaded and posted everything himself (the Chrome extension was
  not connected to this Claude profile, and computer-use only gets read access to
  browsers). Tag `v2.2.0` pushed.
- **Live page checked by the agent (as a guest, built-in browser):** version 2.2.0; one
  main file "Resource Respawn 2.2", 21KB, with its description; short description updated;
  description = `NEXUS.txt` (2.2 section, features list, Tar Trek compatibility, UE4SS
  4.0.0 requirement line); changelog 2.2.0 with all 6 lines; sticky post "v2.2 is out:
  ready for Tar Trek!" (the only sticky); replies posted to MamaRosie013 and
  Fe1eNinamu24; 9 images (the 6 new captures are up). **Not checked:** the zip byte for
  byte (downloads need a login; the size matches), image captions, and the file
  requirement on the public page (Bon's screenshot showed UE4SS SN2, min 4.0.0, max
  Latest).
- **`NEXUS.txt` mirrors the live description again.**
- **Bon's real Resonator test, 2026-12-05 10:35 (his own world, `Sargas_WetPits`, 30 s
  timer, RR 2.2.0):** two Tar Graphene Deposits he blasted came back at the same
  coordinates as new actors (`-288026,348264` and `-288174,348290`). See "Open after
  Bon's test" below for the one that did not, and for the white icons.
- **Still worth one real check:** Resonator a **Troilite Deposit** in the Tar Delta
  (`Farmlands_DryPits`, deposit at -230991,370547,-43954). The game crashed before that
  one (see below); it is only tested with a simulated break.
- **Waiting on:** co-op reports on Tar Trek (asked Fe1eNinamu24 in the reply), and any
  sighting of a Rebar Clump.
- **Command center is at `C:/Users/Bon/Dev/Bon-Dev-Hub`** (`../../Bon-Dev-Hub` from here,
  not `../`). Its STATUS.md has the 2026-12-05 entry.

## Open after Bon's test (2026-12-05), nothing changed in the mod yet

- **White squares instead of the Tar Graphene icon = the game, not the mod.** Bon saw
  white boxes when the pieces fly to the player and in the inventory grid. The game log
  (`%LOCALAPPDATA%/Subnautica2/Saved/Logs/Subnautica2.log`) has `LoadPackage: SkipPackage:
  /Game/Utility/Editor/IconBaker/IconTextures/IconBaker_Resources/T_Resource_TarGraphene_01a_Icon
  ... does not exist on disk` at the first pickup, and `Manifest_UFSFiles_Win64.txt` ships
  only `T_Resource_Placeholder_TarGraphene_Loose_Icon` for Tar Graphene (Quartz, Titanium,
  Troilite and the rest have their icon files). RR never touches items or icons. Bon asked
  only whether it is the game or the mod: **no fix wanted**.
- **One Tar Graphene Deposit did not come back: cause CONFIRMED 2026-12-06, not fixed
  (Bon: "find the cause first, do not fix yet").** Two resources of the same class inside
  one 1 m cell share one key, and every table in the scan is keyed by it.
  - The two deposits (`BP_ResourceDeposit_TarGraphene_ScanFilterTagged_C`, from the 10:35
    log): A (-288114,348220,-43316) and B (-288174,348290,-43326), 0.93 m apart. `keyOf`
    floors each coordinate / 100, so both give `...@-2882,3482,-434`.
  - In `tick()`: `standing[key] = true` and `nearIntact[key] = {...}` (main.lua ~844-860)
    hold one entry per key, so the twin processed last overwrites the other. `snapshot`,
    `watched`, `pending` and `flagged` inherit that.
  - Both broken together: one `pending[key]`, one spawn, at the last-processed twin's
    position. Then `standing[key]` is true again and the other is never queued.
  - Only one broken: `standing[key]` stays true because of the twin, so step 2
    (`not standing[key]`) never queues it. It stays gone for as long as the twin stands.
  - Loose pickups go the same way through `flagged[key]` (one husk per key, and a
    standing twin blocks the queue), but the game respawns those by itself in time.
  - **Reproduced with the real `main.lua` in the mock harness** (scratch copy, nothing
    committed): same cell + both broken gives spawns A=0 B=1, exactly what happened in
    game; same cell + only one broken gives 0 spawns; the control with A moved 1 m (other
    cell) passes both ways. The 103 shipped tests still pass, none covers twins.
  - **Size:** at WetPits 12 of 419 loaded resource actors (2.9%) have a same-class twin
    in their cell (Quartz 5, Tar Graphene node 3, loose Lithium 2, Titanium 2). The code
    is from 2.0, so every version has it; Tar Trek only made it visible because Tar
    Graphene deposits stand in tight clusters.
  - **Fix ideas, none chosen:** (a) when a key is already taken in this scan by an actor
    more than a few cm away, give the second one a suffixed key (`key#2`, ordered by
    position so it is stable between scans); (b) a finer grid, which only makes twins
    rarer and moves more spots onto a cell edge. A fix needs a test like the repro
    (two `addNode` of one class at the coordinates above, `removeNode` both, expect a
    spawn at each X), then 2.2.1. Card: SUB-5212.
- **How RRLab got into Bon's already running game:** RR `load()`s
  `ue4ss/Mods/SN2ModSettings/saved/ResourceRespawn.lua` every 20 s, so one temporary line
  in that file that `dofile`s RRLab's `main.lua` starts the lab without a restart (remove
  the line right after). Dev trick only. New lab script `p_cnt.lua` = one-line count of
  standing / flagged actors of `LAB.AIMCLS` near the player, for a watcher loop.
- **Game folder after the test:** saved menu settings back to Bon's original
  (`RespawnSeconds = 120`, byte-identical), `ue4ss/Mods/RRLab` removed, RR 2.2.0 and Lite
  v0.3.2 untouched. Bon's character was at WetPits when the game crashed.
- **The game crashed at 10:40:27 during this test, and the test tool is the likely cause,
  not RR.** `EXCEPTION_ACCESS_VIOLATION reading address 0x9`, 43 frames in `UE4SS.dll`
  (a Lua call), crash folder `%LOCALAPPDATA%/Subnautica2/Saved/Crashes/UECC-Windows-A1C894B3...`.
  The agent's `watch.sh` loop was still sending `do p_cnt.lua` to RRLab every 5 s while
  Bon played (69 lab commands in 9 minutes). The last one in `UE4SS.log` is id 975200 at
  10:40:22; the minidump holds the next one, `111100 do p_cnt.lua`, which never reached
  the log. So the crash hit while RRLab was reading or running that poll. No symbols, so
  the exact line is unknown (p_cnt reads `ResourceId`, `bHasBeenGathered`,
  `bActorIsBeingDestroyed` on every resource actor; Bon had the PDA open and was
  alt-tabbed, a leviathan had just streamed in). RR 2.2.0 logged nothing unusual in the
  17 minutes the game was up. **Rule from now on: no poll loop against a game Bon is
  playing; read the result once, after he says he is done.** RRLab is not in the package
  and is gone from the game folder.
- Two older crash folders from 09:44 and 09:46 today are from the main menu (27 s and
  121 s after launch, Settings screen open), before any world was loaded. Not looked into
  further; that is where the SN2-Mod-Settings session was testing Lite.

## 2.2.0 (Tar Trek support), released 2026-12-05

- **What changed in code:** `RESOURCES` got `TarGraphene` (`targraphene`) and `RebarClump`
  (`axumrebar`); `AxumCulture` now matches `axumbioprint` (the bare `axum` also caught
  `BP_ResourceDeposit_AxumRebar_C`); new optional `subs = {...}` per entry: Troilite also
  matches `troilite` (`BP_ResourceDeposit_Troilite_C`, the Tar Delta's "Troilite Deposit"),
  Lithium also matches `lithiumloose` (`BP_WorldPopSpawnedLithiumLoose_C`; loose Lithium
  was never covered before, `lithium_` does not reach it). `settings:` log counts
  resources, not substrings (now 18). config.lua / lang.lua got the two new toggles
  (default on; missing keys in an old config or saved menu file fall back to on).
- **Tests:** 103 (`tests/run.py`: 65 main, 35 catalog, 3 config). New section 18 covers
  the four changes; four mutations (drop `lithiumloose`, `lithium_`→`lithium`, drop
  `troilite`, `axumbioprint`→`axum`) each fail a test.
- **Verified in game (Creative world, Tar Delta, RR 2.2.0 hot-reloaded, 30 s timer):**
  | what | harvest | result |
  |---|---|---|
  | `BP_ResourceNode_TarGraphene_C` | real LMB hits | queued, respawned, prompt back |
  | `BP_WorldPopSpawnedTarGrapheneLoose_Enlarged_C` | real `PickupActor` | queued, restored in place |
  | `BP_ResourceDeposit_TarGraphene_ScanFilterTagged_C` | **simulated** (`p_break`) | queued, respawned, one actor on the spot |
  | `BP_ResourceDeposit_Troilite_C` | **simulated** (`p_break`) | queued, respawned, "Troilite Deposit" prompt back |
  | `BP_WorldPopSpawnedLithiumLoose_C` | real `PickupActor` | queued via refill-on-load, restored |
  No Lua error in the log. The two Resonator deposits could not be broken for real:
  computer-use cannot hold LMB to charge the Resonator. **Worth one real check by Bon:**
  in Creative, Resonator a Tar Graphene Deposit and a Troilite Deposit in the Tar Delta
  and watch them come back.
- **Not verified:** Rebar Clump (class known only from `DA_WPResource_AxumRebarClump_Large`;
  not found at 15 goto points incl. all Tar Delta ones), co-op on Tar Trek, Axum culture
  under the stricter `axumbioprint` match in game (unit-tested; the class name
  `BP_AxumBioprintCulture_Cage_C` was seen at `TarLake_AxumPOI`).
- **Every resource class seen on the Tar Delta tour (37)** is listed in section 18 of
  `tests/harness.lua` or matched by an older substring. Unsupported on purpose:
  `BP_CherimoyaRotsac_Cage_C` (fruit), `BP_ResourceDeposit_LithiumPearl_ClamthuluOnly_C`.
- **Performance, measured in game 2026-12-05** (`Dev.Profile`, Creative world at the
  lifepod, 1236 resource actors loaded, cache warm, hot-reloading each version at the same
  spot): 2.1.1 = find 1.0 ms + loop 24.2 ms (avg 25.5, max 27 ms per scan); 2.2.0 = find
  1.3 ms + loop 24.1 ms (avg 25.9, max 28 ms). Same within the 1 ms clock resolution, so
  the four extra substrings cost nothing measurable. One scan every 10 s at the default
  120 s timer (every 5 s below ~50 s). **`FindAllOf` is no longer the cost:** about 1 ms
  on UE4SS 4.0.0 (its object hash tables), against the 27-43 ms scan noted under
  d7e7826d. What is left is RR's own per-node loop (~20 us per actor), so the v-next
  idea below should target the loop, not the find.
- **Nexus images:** `nexus-images/` holds 6 captures (Tar Graphene Deposit, nodes, a
  before / broken / respawned sequence of one node, the Tar Delta Troilite Deposit) with
  captions from the release kit (deleted once live). Bon uploaded them 2026-12-05. No usable shot of loose Tar
  Graphene (too dark) and none of Rebar Clump.
- **Mod Settings Lite:** Bon has a prompt (given in chat 2026-12-05) to hand to the
  `SN2-Mod-Settings` session after this release: test the menu on Tar Trek with RR 2.2.0's
  21 toggles and update its docs for UE4SS 4.0.0.
- **Game folder now:** UE4SS 4.0.0, RR 2.2.0 (= repo), saved menu settings back to 120 s,
  no RRLab. The Creative test world was never saved.


## Tar Trek compatibility (started 2026-12-05, a Nexus user asked)

- **Game on this PC:** Tar Trek 0.2 + Hotfix 1, Steam build `26960618`, exe dated
  2026-12-05 02:58, `version.txt` = CL 141370 (2026-11-26), UE 5.7.
- **Blocker found: the installed UE4SS (d7e7826d) does not start on this build, so no Lua
  mod loads at all, RR included.** `UE4SS.log` from the 08:10 launch: 87 scan attempts,
  each failing on `FName::FName(wchar_t*)`, `StaticConstructObject_Internal`,
  `FUObjectHashTables::Get()` and `GNatives`, ending in `Fatal Error: PS scan timed out`.
  No RR line in the log. This is not an RR bug; nothing about RR is known yet on Tar Trek.
- **UE4SS for SN2 (Nexus mods/36) was updated to v4.0.0 on 2026-12-01** for Tar Trek
  (GitHub `UE4SS-RE/RE-UE4SS` tag `v4.0.0`, `UE4SS_v4.0.0.zip`, 8.4 MB). Its sticky says:
  delete `UE4SS_Signatures` if present (not present here), then install as usual. No
  report found either way for Hotfix 1 (2026-12-03); untested until we launch it.
  `experimental-latest` is `v4.0.0-29-g235d248e` (2026-12-03) if 4.0.0 fails the scan.
- **Lua API risk looks low:** d7e7826d already had UEHelpers v3, `GetAllPlayers`,
  TMap/TSet. RR calls `UEHelpers.GetKismetMathLibrary` (main.lua:489, inside `tryGet`);
  the 4.0.0 notes mention removing a duplicate of it, so check it still resolves.
  4.0.0 deprecates `LoopAsync` (main.lua:1130) but it still works.
- **Tests:** `tests/run.py` RESULT: OK on 2026-12-05. lupa was missing from Python 3.12
  and was reinstalled with `pip install --user lupa`.
- **UE4SS v4.0.0 installed 2026-12-05 08:17 and it works on this build.** Zip from GitHub
  (sha256 `251ad0d1…81e45`, matches the release digest), copied over the old install;
  `UE4SS-settings.ini` replaced (the old one had no custom values). Old install backed up
  to `A:\SteamLibrary\steamapps\common\Subnautica2_ue4ss_backup_d7e7826d_2026-12-05`
  (38 MB; delete once Tar Trek support is released). Launch at 08:18: `PS scan successful`
  on attempt 1, log shows `UE4SS - v4.0.0 - Git SHA #30afe5ff`, then
  `[ResourceRespawn] ready v2.1.1` + `settings: enabled=true respawn=120s resources=16`
  (the two startup lines that were missing under d7e7826d now print), and
  `[SN2ModSettingsLite] v0.3.1 ready ... 1 mod(s): ResourceRespawn`. No Lua error at
  startup. Lite's settings page opened in the lobby without a crash.
- **In-world test passed (2026-12-05 08:29-08:33, agent via computer-use + RRLab, game
  0.2.0.1-141370, UE4SS 4.0.0, RR 2.1.1 unchanged, `Dev.Verbose` on and a 30 s timer in
  the game copy only; both restored afterwards):**
  - Loose pickup (real `PickupActor` on `BP_WorldPopSpawnedQuartz_C`): `queued ... back in
    30s`, then `restored ... in place`; the piece stood at the same spot again.
  - Deposit (real LMB hits on `BP_ResourceNode_Quartz_C`): `queued`, 30 s later `due:
    spawning` + `respawned ... new addr`; the node was back on screen with its "Break
    Quartz Crystal" prompt and broke again with real hits.
  - Class names RR saw are the 2.1.1 ones (`BP_ResourceNode_*`, `BP_ResourceDeposit_*`,
    `BP_WorldPopSpawned*`, `BP_WaterSlugWorldPopProxy_C`). No Lua error in the whole log.
  - Not tested on Tar Trek: the other 15 resources in the world, Axum/Troilite
    (Resonator), refill on load, co-op, long sessions.
  - `savegame_8` now loads as the new-game intro (lifepod, empty hotbar); the game wrote
    no save. All saves were copied first to
    `%LOCALAPPDATA%\Subnautica2\Saved\SaveGames_backup_2026-12-05_preTarTrek`.
  - RRLab was installed for the test and removed again; game copy of RR = repo.
- **Resource survey on Tar Trek** (`p_das2`: 111 world-pop DAs with their actor classes;
  November class dump in `ue4ss/CXXHeaderDump` for comparison):
  - All 16 supported resources still map to classes RR's substrings match.
  - **Tar Graphene (new):** `BP_ResourceDeposit_TarGraphene_C`, parent
    `AUWEWorldPopResourceBaseActor` like every other deposit, so one RESOURCES line
    (`sub = "targraphene"`) should cover it. Breakable + resonatable. Lives in the Tar
    Delta (on Great Jaws and dead shells); patch notes say "Great Jaw resources respawn"
    natively. Not in the world-pop DA list, so placed by PCG (`BP_PCG_TarGraphene`). Not
    seen from the lifepod; found later the same day in the Tar Delta, see the 2.2.0
    section. The DA list is NOT the full list of resource classes: the Tar Delta's
    Troilite Deposit, loose Tar Graphene, loose Lithium/Silver/Gold/... have no DA.
  - **Rebar Clump (new):** `BP_ResourceDeposit_AxumRebar_C` (`DA_WPResource_AxumRebarClump_Large`,
    resonatable). RR's `axum` substring already matches it, so today it respawns under
    the **Axum Bacterial Culture** toggle. Give it its own entry (and make the Axum match
    stricter) in the next version.
  - **Methane Clathrate (new):** a carryable mega-resource (`AUWECarryableActor`) for the
    new Resource Crusher, plus a pickup item. RR only scans
    `UWEWorldPopResourceBaseActor`, so carryables are invisible to it (no risk of
    respawning along a carry path). Out of scope unless asked.
  - Also unsupported, existed before: Crab Feces, Acid Anemone, Necrolei Egg (native
    respawn 500 s), loose Lithium (`BP_WorldPop2_LithiumLoose_C`, native 600 s).
  - Patch notes worth knowing: "Scanner Station resource filters and pings are now
    correct, including Axum Bioculture" (re-check the scanner item below), "Feedback
    Resonator now destroys resource nodes".
- Mod Settings Lite (`../SN2-Mod-Settings`) shares this game folder: it starts and lists
  RR on UE4SS 4.0.0 (`v0.3.1 ready`), its own Tar Trek check belongs to its repo.

- **Previous release:** v2.1.1 on [Nexus mods/420](https://www.nexusmods.com/subnautica2/mods/420),
  2026-11-05 12:31. Tag `v2.1.1` pushed. Working tree clean.
- **Live page verified by the agent:** version 2.1.1; the file is an *update* of the 2.1.0
  one (2.1.0 archived, so Vortex shows an update); the zip matches the repo byte for byte;
  the description is `NEXUS.txt`; the short description is updated; the only requirement
  is UE4SS SN2 (min 3.0.1); the changelog is in Logs; the "v2.1.1 is out!" post is pinned;
  replies to Fe1eNinamu24 and modsyouknow are posted; 3 links to Mod Settings Lite.
- **`NEXUS.txt` mirrors the live description again.** If you edit it, Bon pastes it onto
  the page; no new upload is needed for text-only changes.
- **Mod Settings Lite** (Bon's clean-room SN2ModSettings replacement, repo
  `C:\Users\Bon\Dev\Personal\SN2-Mod-Settings`, private) went live 2026-11-05 at
  [mods/523](https://www.nexusmods.com/subnautica2/mods/523), now v0.3.1 (2026-11-11). RR works with it
  unchanged: its compat folder `ue4ss/Mods/SN2ModSettings/enabled.txt` triggers
  `writeRegistration`. Its own repo and session own its progress.
- **Command center:** `../../Bon-Dev-Hub` (formerly Bon-Skill-Manager). Its STATUS.md has the
  2026-11-05 entry for both repos; its registry is `repos.personal.json`.
- **Trussel:** every RR job is a card on KBEONN › Subnautica › Resource Respawn
  (`da97e81a-1b9b-4401-bd15-2ee70c2f932d`), dated the day it's finished. SUB-4458..4513
  Done; the 2.2.0 work is SUB-5207..5210 (Done, 2026-12-05); SUB-5211 = Bon's Resonator
  test, icon and crash findings (Done); **SUB-5212 = the deposit that did not come back
  (Review: fixed in 2.2.1, closes when it is live)**; **SUB-5216 = [Bon] upload 2.2.1
  (To Do)**; **SUB-5215 = Fe1eNinamu24's co-op report on Tar Trek and the
  Collector Curios request (To Do)**; SUB-4514 (scanner station)
  is still In Progress and has a note to re-check it on Tar Trek. `delegate_task` / `report_step` get blocked by the permission classifier;
  create, comment, update and status changes work.

## Open items (no commitments)

- **Crash 2026-11-11 08:04 was a Mod Settings Lite bug, not an RR bug. FIXED in Lite 0.3.1** (live on Nexus 2026-11-11, Bon tested in game). What happened:
  lobby Settings (OK) → load world → Settings (OK) → Quit to main menu → open Settings
  → `EXCEPTION_ACCESS_VIOLATION` ~1s later. The stack is nested UE4SS Lua inside a
  script hook (`WBP_Settings2Screen_C:BP_OnActivated`, Lite's `entry.lua`). Cause: Lite's
  `Tab:attach` keeps widgets from the previous open (`self.view.root`, `self.button`,
  `self.tabs`...) and calls `self.view:close()` → `RemoveFromParent` on the old page,
  which was freed with the old world. `pcall` can't catch an AV. Fix belongs in
  `../SN2-Mod-Settings` (drop every cached widget when the Settings screen's address or
  the world changes; never call methods on objects from a previous open). Crash folder:
  `%LOCALAPPDATA%\Subnautica2\Saved\Crashes\UECC-Windows-61E2…_0000`.
  `ue4ss/Mods/RRLab` was removed from the game folder 2026-11-11 (Bon's call); reinstall
  from `tools/rrlab` if v3 testing needs it.

- **Scanner Station doesn't show respawned nodes** (Fe1eNinamu24, Nexus, 2026-11-05).
  Bon replied 2026-11-05 15:33 (explained the cause, promised to try a fix, "no promises
  yet, I'll post here if it works"). Post the outcome under that comment either way.
  Cause found from the game's C++ headers (dumped 2026-11-05 to
  `ue4ss/CXXHeaderDump/` in the game folder; `Subnautica2.hpp`, `UWEWorldPopulation2.hpp`):
  `ASN2BaseScannerStation` fills its points from `ResourceBuffer:
  TArray<FUWESeededResourceInfo>`, i.e. the game's **seed list** of original resource spots
  (`UUWEWorldPop2BlueprintFunctionLibrary::GetAllResources…Filtered` with
  `FUWEWorldPop2Query{IncludedClasses = filter's WorldPopResourcesToFind, OnlyActive}`), not
  live actors. Once a spot is mined the game marks its seed GUID gathered; our spawned node
  is a new actor that isn't tied to that seed, so the spot stays "gathered" for the scanner.
  (Same reason v1's `newGuid` made re-streamed nodes come back: the mark is keyed by
  `ResourceId`.) The Axum cage is different: it carries a
  `SN2BaseScannerStationSignalComponent`, so it reaches the scanner through the signals
  subsystem and a mod-spawned Axum may already show up. Check it.
  - **The game has its own resource respawn, all reflected (Lua can read/write it):**
    `UUWEWorldPopResourceDA.TimeToRespawnSeconds` per resource type, and
    `UUWEWorldPopSubsystem` (server world subsystem) with `ResourcesToRespawn: TSet<FGuid>`,
    `RespawnTimers: TMap<FGuid,float>`, `PendingRespawnActors`, and the gathered marks
    `ResourceInstanceGatherStates: TMap<FGuid,uint8>`. The exe logs
    "Resource %s gathered with respawn time %f". This UE4SS build has Lua TMap/TSet types.
    `wpop.WPop2RespawnCooldownSeconds` is creatures only.
  - **Lab results (2026-11-05, savegame_8, `tools/rrlab`):**
    - Default `TimeToRespawnSeconds` is -1 (off) for almost every DA. The game already
      sets it for DeepRootResource_Large (Troilite) 2700, WaterSlug 2700, LithiumLoose 600,
      Lithium_ClamthuluPearl 600, FalseOysterRaion_Nodule 500.
    - `ResourceInstanceGatherStates` has one entry per loaded resource instance (all
      classes: ResourceNode, ResourceDeposit, WorldPopSpawned*, slugs), keyed by the actor's
      `ResourceId`. Clusters of loose pieces share one id. 0 = standing, 1 = gathered.
    - **Loose Quartz, real pickup** (`PickupActor`) with the DA at 30 s: gs 0→1,
      `RespawnTimers[id]` counts 30→0, then gs→0 and the piece stands again **live**.
    - **Quartz node broken by Bon** (real hit), DA at 30 s: gs→1 + 30 s timer, then gs→0,
      but **no actor while the area stays loaded**. After going 3 km away and back, the node
      was back at the same spot with the same id. The area unloads somewhere between 200
      and 400 m away (not pinned down).
    - So native = correct state (scanner, saves, co-op host) + respawn on area reload. RR
      is still needed for the live respawn while the player stays nearby.
    - Not yet checked: are native timers saved and resumed after save/load? Does a
      scanner station show the spot again (gs 0 should be enough, but nobody has looked)?
  - **Proposed RR v3 (awaiting Bon's go):**
    1. Set `TimeToRespawnSeconds` = RespawnSeconds on the DAs of enabled resources; restore
       the game's own values (remember them at startup) for disabled ones or when RR is off.
    2. Harvest detection = gather state flipping to 1 (by `ResourceId`), replacing the
       streaming heuristics (dyingSeen, 50 m rule). The due time = when the game's timer ends.
    3. Live respawn: when the game resets gs to 0 and the spot is empty with a player within
       150 m, spawn the node **with the original `ResourceId`** (so mining it goes through
       the game's normal gather path). Remove RR's own nodes once every player is >200 m
       away, so the game's re-stream copy never doubles up with ours.
    4. Refill on load: spots with gs=1 and no timer get a short native timer.
    5. Verify in a **Creative** save (Bon's request: no oxygen/hunger, FreeBuild for a
       scanner station): live respawn, re-stream without duplicates, save/load, scanner by eye.
  - Old test-tooling notes: the cheat manager the enabler creates in the lobby is a plain
    `CheatManager`. In the world it's `BP_SN2CheatManager_C`, but `WorldPopRemove` did
    nothing there. See tools/rrlab/README.md for the scripted boot and the known crashers.

- **Co-op on two PCs: never tested.** 2.1.1 assumes a deposit the host spawns replicates
  to clients (the bug report suggests it does). If not, the fallback is the
  `ServerExecRPC` / `ClientMessage` pattern (see the PaintBrush mod). Waiting on player
  reports; Fe1eNinamu24 was asked.
- **Vortex restore:** Bon wants it "later". The backup is
  `V:\04_Hobby\Game-Mods\SN2_Backup_2026-06-30` (see its README.txt). In Vortex, disable
  UE4SS EA1, both old ResourceRespawn entries, and SN2ModSettings (it clashes with Mod
  Settings Lite) before deploying. The mods are June versions, so check Nexus for updates.
  Don't copy the June saves over the current ones. Mod inventory at backup time: 17
  enabled, 1 disabled (RR 1.0.0), 12 removed (empty leftover folders).
- **README note out of date:** "the game never sets bHasBeenGathered on nodes the mod
  spawns" is false at least for Axum (the 2026-11-05 trace showed flags set).
- ~~Startup log lines missing~~ fixed by UE4SS 4.0.0: `ready v2.1.1` / `settings:` print
  again.
- **Yield variance:** declined; the roll belongs to the game's blueprint.
- **v-next idea:** hook the harvest event instead of polling `FindAllOf` (the 27-43ms scan).

## What 2.1.1 changed (and why)

Triggered by two Nexus reports on 2026-11-04. modsyouknow: SN2ModSettings (mods/20) was
removed by its author, so there's no easy config. Fe1eNinamu24: co-op shows a ghost node
that won't break, and Axum disappears after respawning (solo and co-op).

- **Co-op:** `isNetClient()` = `KismetSystemLibrary:IsServer(world) == false`. A client
  returns before scanning and drops `snapshot` / `pending` / `watched` / `dyingSeen`.
  Unknown means not-a-client, which keeps solo behaviour unchanged.
- **Every player's range:** `playerPositions()` via `UEHelpers.GetAllPlayers()` (game-state
  player list, cheap), falling back to the local player. `isNear` = within 150m of any
  player.
- **Lost spots (the Axum bug):** due respawns fired with nobody near, the engine refused
  them (UE4SS returns an invalid object with address 0, not nil), and the mod counted that
  as done and forgot the spot. Now a due entry fires only after a player has been near for
  `SETTLE_SCANS = 2` scans; an invalid/0-address spawn is a failure, retried every 10s,
  dropped after 6 tries.
- **Stacked duplicates, 3 causes:** (a) streaming: a node leaving FindAllOf while you're
  inside 150m was counted as harvested. Now `wasHarvested` requires the node to have been
  *seen breaking* (`dyingSeen`, recorded only if the spot was standing on the previous
  scan and cleared when it stands again; 120s TTL) or a player within `HARVEST_RANGE = 50m`.
  (b) Turning a resource OFF made its nodes look harvested; now disabled resources are
  skipped and their queue entries dropped. (c) Recycled actor address: a fresh node
  inherited a far actor's cached position; `spawnReplacement` now seeds `locCache`.
- **config.lua flattened** so UE4SS Mod Manager's "Configure mod" lists all 19 settings
  (it only reads top-level scalars with the comment line directly above). Dev flags live
  in `Dev = {}`, lifted onto `cfg`. The 2.1.0 layout (`Resources = {}`) still works. New
  `Enabled` switch.
- **Diagnostics (dev only):** `Dev.Trace = "<class substring>"` logs `TRACE
  seen/change/gone` per actor address, and whether each spawned address is in the
  engine's list on the next scan. `package.sh` refuses to build with Trace set or any
  dev flag true.
- **deploy.sh:** finds the game on `A:\SteamLibrary`, warns if UE4SS is missing, and exits
  1 when nothing was deployed.
- **Tests:** 96 mock tests (`tests/run.py`: 58 main, 35 catalog, 3 for config.lua as
  Mod Manager sees it). Each fix was mutation-checked: switching it off makes its tests
  fail.

## Verified in game (2026-11-05, agent drove the game via computer-use)

- **Axum near:** harvest → back 30s later, confirmed in the engine's list, no re-queue.
- **Axum far:** harvest, swim up 240m, timer passes and nothing fires; come back, the game
  streams in the gathered husk, and the mod restores it in place after 2 scans; harvestable.
- **Load-restored husks:** full and harvestable. Once restored, streaming out no longer
  re-queues them.
- **Swimming around:** streamed-out nodes log `ignored ... streamed out`; no false `queued`.
- **Not done in game after the final fix:** a real harvest, because the game stopped
  accepting synthetic input. Covered by the 50m rule and section 17.

## This machine (Windows, games box)

- Game: `A:\SteamLibrary\steamapps\common\Subnautica2` (Steam app 1962700). Saves:
  `%LOCALAPPDATA%\Subnautica2\Saved\SaveGames`; `savegame_8` is the test save, standing
  next to an Axum at 481m.
- UE4SS **v4.0.0** installed since 2026-12-05 (see the Tar Trek section; before that
  d7e7826d, GitHub "experimental" build, sha256 `342d893c…c2c0b`). Game copy of RR is normal (no TEST lines). The menu-saved
  `ue4ss/Mods/SN2ModSettings/saved/ResourceRespawn.lua` has RespawnSeconds = 120, and it
  overrides config.lua while it exists.
- Python 3.12 at `C:\Users\Bon\AppData\Local\Programs\Python\Python312` (+ lupa, msgpack,
  user site), not on Git Bash's PATH. Run tests with the full path; package with
  `PATH="/c/Users/Bon/AppData/Local/Programs/Python/Python312:$PATH" ./package.sh 2.1.1`.
- The personal `lang_local.lua` (Thai menu) is gone; it lived only in the old C: game
  folder.

## Traps

- **Lab mod / scripted tests (2026-11-05):** `ue4ss/Mods/RRLab` (temporary) reads
  `cmd.txt` once a second and runs each line in the game thread; output goes to `out.txt`.
  Helper: `lab.sh "<cmd>"` in the session scratchpad. Notes:
  - The CheatManagerEnabler gives a plain `CheatManager`. A hand-built `SN2CheatManager`
    (StaticConstructObject) is never initialised: `LoadGame` silently does nothing, and
    `ContinueGame` **crashed the game** (null read at 0x8, probably
    `GameplayMessageSubsystem`). Don't use its cheats.
  - To load a save from code, use the lobby game mode instead:
    `FindFirstOf("UWELobbyGameMode"):LoadLocalGame("savegame_8", "", "")` (works), then
    `WBP_CharacterSelectScreen_C:DevSelectCharacterAndCloseScreen()` to get past the
    Pioneer screen. `tools/rrlab/boot.sh` does both.
  - After a crash, the next launch shows a Windows "game might not have exited correctly"
    box. Synthetic clicks don't reach it, so Bon has to press OK, and the game then quits;
    launch again.
  - **A locked PC stalls everything:** computer-use only sees a grey lock screen, and
    `ExecuteInGameThread` work never runs (the game keeps using CPU but doesn't tick UE4SS
    callbacks). Bon has to unlock the PC.
  - **Don't call `open_application` on the game while it's running.** It starts a second
    instance, which overwrites UE4SS.log and then exits.

- **computer-use in SN2:** grant the game by exe path
  (`A:\SteamLibrary\...\Win64\Subnautica2-Win64-Shipping.exe`). Hover before clicking
  (mouse_move near, then onto the button, then press): instant clicks often don't
  register in menus. Moving the mouse turns the camera in game, so fire without moving.
  The Axum needs the Sonic Resonator (hotbar 5; hold LMB ~3s). Up/down = Space/C; the pause
  menu shows coordinates. After a while the game can stop taking synthetic input, and
  only a restart fixes it. Quit through the in-game menu, not by killing the process.
- **UE4SS.log** is overwritten on each launch, and by a second game instance
  (`steam://rungameid` while running). Read it after a single clean launch, once the game
  has exited.
- **Shared game folder:** the SN2-Mod-Settings session also drives this game and writes
  `SN2ModSettings/saved/ResourceRespawn.lua`. Coordinate before testing.
- **Python on Windows** writes CRLF: write files as bytes / `newline="\n"`
  (`.gitattributes` forces LF anyway). Backslash paths inside heredoc Python break on
  `\U`; use raw strings or a script file.

## Working notes

- The LIVE Nexus description is the source of truth; `NEXUS.txt` mirrors it.
- Public text rules: no em dashes in new text, changelogs are one line per entry (Nexus
  adds the bullets; no "- "), marketing versions drop a trailing .0 (v2.1) while
  files/tags keep full semver.
- Release kit pattern: `drafts-X.Y.Z.txt` (steps in Thai + paste-ready English), deleted
  once live. Nexus upload: "Update existing file" + "Archive existing file", file version =
  the real version (it also sets the mod version), and fix the display name.
- Bon is not a programmer and replies in Thai. Agents run everything; Bon only clicks
  Nexus uploads/posts.

## History

- **2.2.0** (2026-12-05): Tar Trek support, see the 2.2.0 section.
- **2.1.1** (2026-11-05): see "What 2.1.1 changed".
- **2.1.0** (2026-07-27/28): Troilite respawns (`DeepRootResonatableResource`, found with the
  catalog probe), refill on load (15s grace), nodes keep scale, slider 5s-10min.
- **2.0.1** (2026-07-19): periodic stutter fixed, batched spawns, stride scales with timer.
- **2.0.0** (2026-07-14): mined deposits respawn live by spawning a new node.
- **1.0.0** (2026-06-23): first release.
- Alternatives checked when SN2ModSettings vanished (2026-11-04): UE4SS Mod Manager
  (mods/34, adopted); SN2MS_REBORN (unlicensed, bundles cheats + a DLL; rejected); Mod
  Menu mods/342 (its author's mods only); SN2 Mod Menu mods/492 (a cheat menu).
