# RRLab: scripted in-game test harness (dev only, never shipped)

A temporary UE4SS Lua mod that lets an agent drive Subnautica 2 without clicking. It reads
`cmd.txt` once a second, runs each line on the game thread and appends the results to
`out.txt`. `package.sh` doesn't include anything from `tools/`.

## Install / remove (Git Bash)

```bash
M=/a/SteamLibrary/steamapps/common/Subnautica2/Subnautica2/Binaries/Win64/ue4ss/Mods/RRLab
mkdir -p $M/Scripts && cp tools/rrlab/main.lua $M/Scripts/ && cp tools/rrlab/scripts/*.lua $M/ && touch $M/enabled.txt
# remove: rm -rf $M   (or just delete enabled.txt to switch it off)
```

`main.lua` hard-codes this machine's game path (`DIR`). Tell the SN2-Mod-Settings
session before using the game, because it shares the folder.

## Use

- `tools/rrlab/lab.sh "<command>" [timeout_s]` sends one command and prints its output.
  Commands: `ping`, `where`, `quit`, `do <file.lua>` (runs a script from the mod folder with
  the `LAB` helpers in scope). Set parameters with a one-line script, for example
  `echo 'LAB.PICKCLS = "ResourceNode_Quartz"' > $M/p_cfg.lua`.
- `tools/rrlab/boot.sh` (after launching via `steam://rungameid/1962700`): loads savegame_8
  through `UWELobbyGameMode:LoadLocalGame`, skips the Pioneer screen with
  `WBP_CharacterSelectScreen_C:DevSelectCharacterAndCloseScreen`, then waits for a pawn.

**Getting into a save (2026-12-08):** `LoadLocalGame` opens the wrong world, so use the menu:
Play Single Player > the save tile > Continue. Hover before each click. After a crash the
game recompiles shaders for ~2 minutes ("Loading Shaders... N" top left, counting down) and
Continue ignores clicks until then; once done, a double-click on Continue worked. The
title screen ("Continue" with the Steam name) sometimes ignores clicks: press Space. Saves
from before Tar Trek show "Upgrade Save" instead of Load (it rewrites the save: don't, on
Bon's saves). If TourBox Console or Razer take focus, run `tools/rrlab/fg.ps1` first.

**Blacked-out screenshots (2026-12-09):** computer-use masks every window of an app that is
not granted, even ones hidden behind the game (GRYPHLINK `games.exe`, HoYoPlay `hyp.exe`,
Wuthering Waves `launcher_main.exe`, GachaBoo Scanner): a dark box over the game. Grant
them in `request_access` (only to see through them); minimizing them did not help.
The game itself is granted by its full exe path
(`A:\SteamLibrary\...\Win64\Subnautica2-Win64-Shipping.exe`), not by name.

**Tar Trek (2026-12-05):** `p_pickchar` finds no `WBP_CharacterSelectScreen_C` any more, so
`boot.sh` stops at the Pioneer screen. Click **Confirm** by hand (computer-use) and go on.
Don't send other `lab.sh` commands while `boot.sh` is still running, they overwrite each
other's `cmd.txt`. `savegame_8` (pre Tar Trek) loads as the new-game intro in the lifepod
with nothing in the hotbar; `cm:God()` on `BP_SN2CheatManager_C` works there. A deposit
test from that state: `p_tp` (TPCLS `ResourceNode_Quartz`), `p_look`, then 3-4 LMB hits
by hand.

**Tar Delta (Tar Trek) notes, 2026-12-05:**
- Start a **Creative** game from the menu (New Single Player Game, Creative): no oxygen,
  a full toolbar (Resonator in slot 4), nothing saved unless you save.
- Tar Delta = `Scorpius_*` goto names. Tar Graphene deposits + nodes: `Sargas_WetPits`
  (~90 m from the point). Troilite Deposit + loose Tar Graphene: `Farmlands_DryPits`.
  Loose Lithium: `Farmlands_TridentWreck` (~160 m). Axum culture: `TarLake_AxumPOI`.
- **Hot reload works on UE4SS 4.0.0:** after `deploy.sh`, run a one-line script
  `RestartMod("ResourceRespawn")` through `lab.sh`. No game restart.
- computer-use: quick LMB clicks reach the game (hand-breakable nodes) and number keys do
  nothing (use `p_tool`). A held LMB (`left_mouse_down`, wait 4 s, `left_mouse_up`, no
  mouse move) DOES charge the Resonator (2026-12-08: broke the Axum cage four times).
  Tar Graphene / Troilite Deposits show no "Break" prompt with the Creative Sonic
  Resonator and did not break; use `p_break` for those.
- RRLab loaded through RR's saved-settings `dofile` trick lives inside RR's Lua state:
  `RestartMod("ResourceRespawn")` kills it. Give RRLab its own `enabled.txt` and restart
  the game (the `quit` verb closes it cleanly) so the two reload independently.

## Scripts

| script | what it does |
|---|---|
| p_das | every `UWEWorldPopResourceDA` with its `TimeToRespawnSeconds` |
| p_das2 | same, plus the display name and the actor class path (`KismetSystemLibrary:Conv_SoftClassReferenceToString`, works on UE4SS 4.0.0) |
| p_gotos + gotolist.lua | the game's 228 `SN2GotoLocation` assets: list them (`LAB.GOTOFILTER`) or teleport to one (`LAB.GOTO = "Farmlands_DryPits"`). The cheat manager's own `Goto` answers "disabled in this build" |
| p_seen | every resource actor class seen so far this session, with one location each (run after each teleport) |
| p_tool | list the toolbar and equip the tool whose class contains `LAB.TOOL` (number keys sent by computer-use never reach the game) |
| p_break | **simulated** harvest for Resonator deposits: step 1 flags the actor gathered, step 2 (a scan later) destroys it. Tests RR's side only |
| p_frame | stand `LAB.FRAME` (offset in cm) from the nearest `LAB.AIMCLS` and look at it, for screenshots (computer-use `zoom` on the game area with `save_to_disk`). Equip the Flashlight with `p_tool` and click once to light it |
| p_look | turn the camera to the nearest standing resource of class `LAB.AIMCLS`, so a real LMB hit (computer-use `left_mouse_down`/`up`, no mouse move) breaks it |
| p_sub2 / p_state | `UWEWorldPopSubsystem` maps: gather states, respawn timers, pending |
| p_hist / p_dbg | loaded resource actors by class, and the nearest ones |
| p_tp / p_go | teleport next to the nearest resource (`LAB.TPCLS`) / to `LAB.GO` |
| p_pick / p_pick2 | real pickup via `UWEInventoryRouterComponent:PickupActor` (loose items only) |
| p_setresp / p_setall | set native respawn time on matching DAs |
| p_cnt | one line: standing / flagged actors of class `LAB.AIMCLS` within `LAB.CNTR` m of the player, for a watcher loop |
| p_pairs | same-class resource actors that share RR's 1 m spot cell (`keyOf`), per class |
| p_near | every resource actor whose class contains `LAB.AIMCLS` within `LAB.CNTR` m: full position, gathered flag, short id, `NetDormancy` |
| p_twin | **simulated** break of specific actors chosen by position (`LAB.TWIN = { {X=,Y=,Z=}, ... }`, `LAB.TWINSTEP` 1 = flag, 2 = destroy). Used for the 2.2.1 twin test |
| p_mind | how close distinct same-class resources sit: buckets of pair distances under 2 m and the closest few |
| p_net | network settings of one sample actor per loaded resource class (`NetDormancy`, `bReplicates`, ...). All were 4 = DORM_Initial on 2026-12-06 |
| p_snap / p_diff / p_watch2 | snapshot nearby spots, then show what changed / watch one id |
| p_station | scanner stations in the world and the filter assets |
| p_scan / p_cls | spawn a scanner station next to the player with filter `LAB.SCANF` and report what it lists / try loading the station classes (2026-12-08) |
| p_gs / p_gsfix / p_gsset | the game's gather record (`ResourceInstanceGatherStates`) for the actor at `LAB.SPOT`: read it / give the actor id `LAB.WATCHID` and mark it standing / set that id to `LAB.GSVAL`. The 2.2.2 Scanner Station work |
| p_thumbs / p_ithumb / p_ithumb2-4 / p_icon | item Thumbnail paths (all, or `LAB.ITEM`), trying soft pointer reads and repoints, and exporting a texture to PNG (`LAB.OUTDIR`, default `%TEMP%`). The 2.2.2 Tar Graphene icon work |
| p_curio / p_curhook / p_curmove / p_coll | Collector Curio research: find curios (`LAB.FINDCLS`), log their dynamic-item handlers, move one in front of the player, list Collectors and nearby curios |
| p_cult | Axum culture drops near the player, with their class chain |
| p_funcs / p_dbank | functions on matching actors' classes (`LAB.FUNCF`) / text properties of an asset (`LAB.ASSET`) |
| p_look2 | face the nearest standing resource of `LAB.AIMCLS` within 30 m |
| p_crusher | find crusher classes / spawn `LAB.CRUSHCLS` next to the player (`BP_ResourceCrusher_C` works with no base and no power: a curio crushes in 3 s) / list crushers |
| p_crush | curio proxies near the player: armed flag, curio on the spot, whether the manager knows the proxy's own id and RR's refill id; `feed` puts the curio of proxy `LAB.CURIDX` into the crusher's `CrushCollisionBox` |
| p_tow | tow a curio the way a player takes one to base: `pick`, then `hop` (player + curio 50 m at a time), `ids`, `feed` (nearest crusher) |

## Known crashers (don't)

- `UWEPlaceableProxy:GetSpawnedActor().SpawnedActor` after its item was destroyed: a raw
  pointer to a freed actor; reading it is an access violation (2026-12-08 12:33). Read only
  `bHasBeenDestroyed`, and find the item by position among live actors.
- `Conv_SoftObjectReferenceToString` (and the other `Conv_Soft*`) on whatever properties an
  actor happens to have: access violation, 2026-12-08 (`p_cls2`, not kept). Use them only on
  a property you know is a soft pointer, like `UUWEItemType.Thumbnail`.
- Calling `SN2ResourceCrusher` functions from Lua (`IsPowered`, `IsCrushing`,
  `GetCrusherState`, `GetCrushProgress`, `GetCrushTimeRemaining`): access violation in UE4SS,
  2026-12-09 00:32. Read its properties instead (`CrushElapsedTime`, `CrushDuration`,
  `ActiveCrushableData`, `OutputItemsProduced`).
- `SN2CheatManager` built by hand: `ContinueGame` crashes, `LoadGame` does nothing.
- `UWEWorldPop2BlueprintFunctionLibrary:GetAllResources…Filtered` with soft class pointers
  from Lua: access violation.
- Teleporting back and forth over kilometres several times in a row: GPU crash.
- A locked PC stalls the game thread (commands queue up until it's unlocked).
- **A poll loop against a game someone is playing.** 2026-12-05: `do p_cnt.lua` every 5 s
  for 9 minutes while Bon played ended in an access violation inside `UE4SS.dll` (the dump
  held the poll that was about to run). Send single commands, and only when the player is
  standing still and expects it.
- Breaking a node from code (`UWEBreakableStatics:BreakBreakableNoAbility`, `OnBreak`)
  returns success but doesn't break it, so deposits need a real hit by a player.
