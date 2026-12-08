local cfg       = require("config")
local lang      = require("lang")
local UEHelpers = require("UEHelpers")

local function log(s) print("[ResourceRespawn] " .. s .. "\n") end

-- config.lua layout. Since 2.1.1 the player-facing settings, per-resource toggles
-- included, sit at the top level of the returned table, and the developer flags live in a
-- nested `Dev = { ... }` table. That is the shape UE4SS Mod Manager's "Configure mod"
-- window can edit: it lists top-level scalars only and skips nested tables. It matters
-- now that SN2ModSettings is gone from Nexus and config.lua is how most people configure
-- the mod. The 2.1.0 layout (flags at top level, toggles in `Resources = {}`) still
-- works: a top-level key always wins, and nested values only fill gaps.
if type(cfg.Dev) == "table" then
    for k, v in pairs(cfg.Dev) do
        if cfg[k] == nil then cfg[k] = v end
    end
end

-- Default on/off for one resource from config.lua: top level first, then the old nested
-- table, then on.
local function cfgResource(key, default)
    local v = cfg[key]
    if v == nil and type(cfg.Resources) == "table" then v = cfg.Resources[key] end
    if v == nil then v = (default ~= false) end   -- RESOURCES entry's own default, else on
    return v
end

-- Diagnostic module. Loaded defensively: it pulls in UEHelpers, and a failure there must
-- never take the whole mod down with it.
local probe = nil
if cfg.Probe then
    local ok, m = pcall(require, "probe")
    if ok then probe = m else log("probe failed to load (" .. tostring(m) .. ") — continuing without it") end
end

-- Read-only reflection dump used to identify unsupported resources (see Scripts/catalog.lua).
local catalog = nil
if cfg.Catalog then
    local ok, m = pcall(require, "catalog")
    if ok then catalog = m else log("catalog failed to load (" .. tostring(m) .. ") — continuing without it") end
end

math.randomseed(os.time())

-- ===== Resource map =====
-- key   = menu/config id (also the localization key in lang.lua)
-- sub   = substring matched against the actor class name (case-insensitive)
-- subs  = optional list of further substrings for the same toggle
-- group = rarity label, kept only for ordering/reference (not used for timing)
-- supported = false -> listed in the menu for awareness but never acts
local RESOURCES = {
    -- Common
    { key = "Titanium",  sub = "titanium",  group = "Common" },
    { key = "Copper",    sub = "copper",    group = "Common" },
    { key = "Quartz",    sub = "quartz",    group = "Common" },
    { key = "Salt",      sub = "salt",      group = "Common" },
    { key = "WaterSlug", sub = "waterslug", group = "Common" },
    -- Medium
    { key = "Lead",      sub = "lead",      group = "Medium" },
    { key = "Silver",    sub = "silver",    group = "Medium" },
    { key = "Sulfur",    sub = "sulfur",    group = "Medium" },
    { key = "Gold",      sub = "gold",      group = "Medium" },
    -- "lithium_" skips LithiumPearl (Clamthulu). Tar Trek's loose pieces are
    -- BP_WorldPopSpawnedLithiumLoose_C, which "lithium_" does not reach.
    { key = "Lithium",   sub = "lithium_", subs = { "lithiumloose" }, group = "Medium" },
    -- The Great Jaw's pearls (BP_ResourceDeposit_LithiumPearl_ClamthuluOnly_C, 15 of them
    -- inside the one Great Jaw by the Cicada wreck). Left out until 2.2.2; now its own
    -- switch, OFF by default: they belong to a creature, and the game respawns them itself
    -- (its data says 600 s). Asked for by Fe1eNinamu24, 2026-12-07.
    -- default = false: the switch starts off (menu default, and when config.lua lacks it).
    { key = "GreatJawLithium", sub = "lithiumpearl", group = "Medium", default = false },
    -- Rare
    { key = "Atacamite",      sub = "atacamite",   group = "Rare" },
    { key = "Celestine",      sub = "celestine",   group = "Rare" },
    { key = "ConduitCrystal", sub = "fulgurite",   group = "Rare" },  -- node class is "Fulgurite"
    { key = "CreatureEnamel", sub = "needleshark", group = "Rare" },  -- node class is "NeedleSharkNeedles"
    -- Tar Trek (0.2): BP_ResourceDeposit_TarGraphene_C, in the Tar Delta.
    { key = "TarGraphene",    sub = "targraphene", group = "Rare" },
    -- Special (finite resources that normally never respawn)
    -- "axumbioprint", not "axum": Tar Trek added BP_ResourceDeposit_AxumRebar_C (Rebar
    -- Clump), which the bare "axum" also matched, so it respawned under this toggle.
    { key = "AxumCulture", sub = "axumbioprint", group = "Special" },  -- node class is "BP_AxumBioprintCulture_Cage_C"
    { key = "RebarClump",  sub = "axumrebar",    group = "Special" },  -- Tar Trek: BP_ResourceDeposit_AxumRebar_C
    -- Troilite's "Mineralized Clinker" is BP_ResourceDeposit_DeepRootResonatableResource_C
    -- (identified with the catalog probe, 2026-07-26): a real world-pop resource with
    -- bHasBeenGathered. The old "it is a StaticMeshActor, cannot be reset" note was wrong
    -- (or predates a game update). If the game reuses this class for other deep
    -- resonatable deposits, those respawn under this toggle too.
    -- Tar Trek (0.2) added a second one in the Tar Delta: BP_ResourceDeposit_Troilite_C
    -- ("Troilite Deposit"), seen in game 2026-12-05.
    { key = "Troilite",    sub = "deeprootresonatable", subs = { "troilite" }, group = "Special" },
    -- Not a world-pop resource: BP_CollectorCurio_C is a physics item handed out by the
    -- game's placeable proxies, so the main scan never matches it. curioPass() below
    -- looks after it, and only when this switch is on (off by default).
    { key = "CollectorCurio", sub = "collectorcurio", group = "Special", default = false },
}

-- Prefix used to make resource toggles look like sub-items of their group slider.
local SUB_PREFIX = "  \226\128\186 "  -- two spaces + "\u{203a}" (UTF-8 bytes) + space

-- ===== SN2ModSettings (in-game settings menu) =====
local MS_ROOT       = "./ue4ss/Mods/SN2ModSettings/"
local MS_ENABLED    = MS_ROOT .. "enabled.txt"
local MS_REG_PATH   = MS_ROOT .. "registrations/ResourceRespawn.lua"
local MS_SAVED_PATH = MS_ROOT .. "saved/ResourceRespawn.lua"

local function fileExists(path)
    local f = io.open(path, "r")
    if f then f:close() return true end
    return false
end

-- Load a lua file that returns a table -> returns the table, or nil
local function loadLuaTable(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local content = f:read("*all")
    f:close()
    if not content or content == "" then return nil end
    local loader = load(content)
    if not loader then return nil end
    local ok, data = pcall(loader)
    if ok and type(data) == "table" then return data end
    return nil
end

-- Write the menu manifest for SN2ModSettings. Called at startup and again when
-- the game language changes (via lang.onRefresh) so the menu re-localizes.
local function writeRegistration()
    if not fileExists(MS_ENABLED) then return false end  -- SN2ModSettings not installed -> skip

    local parts = {
        "-- Auto-generated by ResourceRespawn. Do not edit by hand.\n",
        "return {\n",
        '    name = "ResourceRespawn",\n',
        string.format("    display = %q,\n", lang.s("display")),
        '    version = "2.3.0",\n',
        string.format("    description = %q,\n", lang.s("modDescription")),
        "    settings = {\n",
        string.format(
            '        { key="Enabled", title=%q, description=%q, type="toggle", default=true },\n',
            lang.s("enableTitle"), lang.s("enableDesc")),
    }

    -- One global respawn-time slider for every resource.
    parts[#parts + 1] = string.format(
        '        { key="RespawnSeconds", title=%q, description=%q,'
        .. ' type="slider", default=120, min=5, max=600, step=5,'
        .. ' format="integer", enabled_by="Enabled" },\n',
        lang.s("timeTitle"), lang.s("timeDesc"))

    -- Right under the slider it modifies: this changes WHEN the timer applies, so it
    -- belongs next to the timer, not buried under the resource list.
    parts[#parts + 1] = string.format(
        '        { key="RefillOnLoad", title=%q, description=%q,'
        .. ' type="toggle", default=true, enabled_by="Enabled" },\n',
        lang.s("refillTitle"), lang.s("refillDesc"))

    -- Per-resource toggles (flat list, in RESOURCES order).
    for _, r in ipairs(RESOURCES) do
        local title = SUB_PREFIX .. lang.res(r.key, "title")
        local desc  = lang.res(r.key, "desc")
        if r.supported == false then
            parts[#parts + 1] = string.format(
                '        { key=%q, title=%q, description=%q,'
                .. ' type="toggle", default=false, enabled_by="Enabled" },\n',
                r.key, title .. lang.s("unsupportedSuffix"), lang.s("unsupportedNote") .. desc)
        else
            parts[#parts + 1] = string.format(
                '        { key=%q, title=%q, description=%q,'
                .. ' type="toggle", default=%s, enabled_by="Enabled" },\n',
                r.key, title, desc, tostring(r.default ~= false))
        end
    end

    parts[#parts + 1] = string.format(
        '        { key="DebugListNames", title=%q, description=%q,'
        .. ' type="toggle", default=false, enabled_by="Enabled" },\n',
        lang.s("debugTitle"), lang.s("debugDesc"))
    parts[#parts + 1] = "    },\n}\n"

    local f = io.open(MS_REG_PATH, "w")
    if not f then return false end
    f:write(table.concat(parts))
    f:close()
    return true
end

-- Re-localize the menu whenever the game language changes.
lang.onRefresh = writeRegistration

local hasModSettings = writeRegistration()

-- Merge settings: config.lua defaults, overridden by the in-game menu (saved) if present.
--
-- Reading and compiling the saved-settings file is disk I/O on the game thread, and the
-- scan below asked for settings on every single pass. The menu rewrites that file only
-- when the player changes something, so the result is cached and refreshed every few
-- seconds instead. A setting taking a moment to take effect is not something anyone
-- notices; a disk stall in the hot path is.
local SETTINGS_TTL = 20   -- seconds
local settingsCache, settingsAt = nil, nil

local function currentSettings()
    local now = os.time()
    if settingsCache and settingsAt and (now - settingsAt) < SETTINGS_TTL then
        return settingsCache
    end

    local saved = hasModSettings and loadLuaTable(MS_SAVED_PATH) or nil

    local function pick(key, fallback)
        if saved and saved[key] ~= nil then return saved[key] end
        return fallback
    end

    local enabled = pick("Enabled", cfg.Enabled ~= false)

    -- Single global respawn time for all resources.
    local def = cfg.RespawnSeconds or 120
    -- The menu slider hands back a float (300.0). Left as one it reaches string.format's
    -- %d further down, which in Lua 5.4 is an error, not a rounding.
    local seconds = math.floor(tonumber(pick("RespawnSeconds", def)) or def)
    if seconds < 1 then seconds = 1 end

    -- Build the list of enabled resources, all sharing the global respawn time.
    -- Unsupported entries (supported == false) are listed in the menu only and never act.
    local active = {}
    local count = 0   -- enabled resources; `active` can hold several substrings for one
    if enabled then
        for _, r in ipairs(RESOURCES) do
            if r.supported ~= false then
                if pick(r.key, cfgResource(r.key, r.default)) then
                    count = count + 1
                    active[#active + 1] = { sub = r.sub, seconds = seconds }
                    for _, extra in ipairs(r.subs or {}) do
                        active[#active + 1] = { sub = extra, seconds = seconds }
                    end
                end
            end
        end
    end

    local debug  = pick("DebugListNames", cfg.DebugListNames)
    local refill = pick("RefillOnLoad", cfg.RefillOnLoad ~= false)

    settingsCache = { enabled = enabled, active = active, count = count, debug = debug,
                      refillOnLoad = refill,
                      seconds = seconds, fromMenu = saved ~= nil }
    settingsAt = now
    return settingsCache
end

-- ===== Respawn logic =====
--
-- Two hard-won facts drive this design:
--
--  1. Harvesting a deposit DESTROYS the actor. It exposes no reset/respawn function, and
--     neither does anything else in the world-population module. So we do not revive the
--     node: we remember what stood there and SPAWN A FRESH ONE once the cooldown is up.
--
--  2. We must never hold on to an actor between scans. When the player swims away the
--     area unloads and the engine frees those actors; touching one afterwards is an
--     access violation that takes the whole game down, and no pcall can catch it.
--     (It did — that was the crash.)
--
-- So every actor we touch comes from the CURRENT scan, and nothing we remember between
-- scans contains an actor: only a class path and a transform.
--
-- A pleasant consequence: we detect a harvest by noticing that the node which stood at a
-- spot is no longer there, rather than by reading a flag off it. That also fixes nodes we
-- spawned ourselves — the game never sets bHasBeenGathered on those, because they are not
-- registered with its world-population system.

local snapshot = {}   -- key -> transform of the intact node that stood there last scan
local pending  = {}   -- key -> transform + due time. No actor reference. Safe to keep.
local watched  = {}   -- key -> transform, for spots we have respawned at while nearby
local locCache = {}   -- actor address -> position. Nodes never move; this keeps the scan
                      -- from calling into the engine for actors that are far away.
local seenNames = {}
local spawnFailLogged = false
local ticks = 0   -- full scans performed
local wakes = 0   -- timer fires, including the ones we skip
local lastFlaggedCount = 0   -- Verbose only: log when the number of husks in range changes
local clientMode = false     -- true while this machine is a client in someone else's game

-- Dev.Trace = "axum" (any class-name substring) logs every state change of the matching
-- actors in range: seen / changed / gone, by actor address, plus the address of each
-- replacement the mod spawns or restores. Added to chase "Axum culture vanishes after
-- respawning" (Fe1eNinamu24, 2026-11-04). Off (nil) in releases.
local traceSub   -- refreshed from cfg.Trace at the start of every scan
local traceNow, traceLast = {}, {}
-- Dev.Trace: actors we just spawned, by address -> class name. The next scan reports
-- whether each one is in the engine's list at all, telling "the game deleted it" apart
-- from "the mod could not see it".
local spawnWatch = {}

-- Nodes this mod spawned, by address -> { cn, x, y, z }. Some resources are re-created by
-- the game itself whenever their area loads (Tar Graphene is placed by PCG: on the way
-- back every node of a cluster comes in as a new actor, mined ones included). Coming back
-- to such a spot, the mod's replacement can land a few seconds BEFORE the game's own node
-- streams in, and the two then stand stacked on one spot (seen in game 2026-12-08). The
-- scan uses this to spot that pair afterwards and remove its own node. Class and position
-- are kept with the address because the engine recycles addresses.
local ours = {}

local NEAR  = 15000   -- 150m; you can only harvest what is close by
local NEAR2 = NEAR * NEAR

-- Refill-on-load: a flagged node at a spot never seen intact this session was harvested
-- before the mod could watch it (an earlier session, or before the mod was installed).
-- It has already served its wait, so it comes back after this grace instead of the full
-- timer. Requested by Fe1eNinamu24: without it every login means waiting the whole
-- respawn time again for spots emptied last session.
local REFILL_GRACE = 15   -- seconds

-- A due respawn fires only after a player has been within range of the spot for this
-- many scans in a row (area streamed in and settled). See the pending loop.
local SETTLE_SCANS = 2

-- Harvest detection. A node seen breaking (flagged gathered/destroyed) is remembered for
-- DYING_TTL seconds. A node that vanishes without that counts as harvested only when a
-- player is within HARVEST_RANGE of it, i.e. close enough to have mined it. Anything else
-- streamed out. 50m is generous next to the Sonic Resonator's ~10-15m reach.
local HARVEST_RANGE = 5000                  -- 50m
local HARVEST2      = HARVEST_RANGE * HARVEST_RANGE
local DYING_TTL     = 120                   -- seconds
local dyingSeen     = {}                    -- spot key -> time the node was seen breaking

-- A spawn the engine refuses is retried, not forgotten.
local SPAWN_RETRY_SECS = 10
local SPAWN_RETRIES    = 6

-- Cache maintenance. The ages are in seconds, not scans, so that changing how often we
-- scan does not silently change how long a cached position is trusted.
local REFRESH_AFTER = 60     -- re-read a cached position once it is this old
local PRUNE_EVERY   = 60     -- scans between sweeps of locCache
local PRUNE_STALE   = 300    -- drop an entry that has not been seen for this long

-- Reflection helpers.
--
-- The scan below walks every resource actor in the world, on the game thread. It therefore
-- must not allocate. `pcall(function() ... end)` builds a fresh closure on every call, so
-- with a thousand-plus nodes that was thousands of throwaway closures per scan; the GC
-- churn that followed is exactly the kind of thing that shows up as a periodic hitch.
-- These take the actor as an argument instead, so pcall receives a function that already
-- exists and nothing is allocated.
local function rawAddr(a)      return a:GetAddress() end
local function rawLoc(a)       return a:K2_GetActorLocation() end
local function rawRot(a)       return a:K2_GetActorRotation() end
local function rawScale(a)     return a:GetActorScale3D() end
local function rawName(a)      return a:GetClass():GetFName():ToString() end
local function rawFullName(a)  return a:GetClass():GetFullName() end
local function rawGathered(a)  return a.bHasBeenGathered end
local function rawDestroyed(a) return a.bActorIsBeingDestroyed end
local function rawValid(a)     return a:IsValid() end
local function rawRid(a)
    local g = a.ResourceId
    return { A = g.A, B = g.B, C = g.C, D = g.D }
end

-- A ResourceId worth acting on: four numbers, not all zero (one Great Jaw pearl has 0).
local function usableRid(r)
    return type(r) == "table" and type(r.A) == "number"
       and (r.A ~= 0 or r.B ~= 0 or r.C ~= 0 or r.D ~= 0)
end

-- The game keeps its own record of every resource spot: UWEWorldPopSubsystem.
-- ResourceInstanceGatherStates, ResourceId -> 0 standing / 1 gathered. The Scanner Station
-- builds its list of points from that record, not from the actors in the world, and it
-- goes into the save. Up to 2.2.1 a respawned spot stayed "gathered" there for good: the
-- replacement came with a brand-new id (seen in game 2026-12-08), so the station never
-- showed the spot again (Fe1eNinamu24, 2026-11-05). The replacement now carries the
-- original id, and this sets the record for that id back to standing. Mining the
-- replacement then marks it gathered again through the game's own path (also seen in
-- game). The subsystem is looked up fresh each time and never kept between scans.
--
-- 2.2.2 found the entry by walking the whole map with ForEach. The map holds every spot
-- the game has streamed in, not only mined ones: 3965 entries in a 31-minute Creative
-- world (2026-12-08), 9 ms per full walk, and it ran up to 3 times per respawn with no
-- limit on in-place restores. A batch coming due together was a visible hitch
-- (Fe1eNinamu24: "a performance lag every time the timer is checked"). UE4SS 4.0.0 takes a
-- Lua table as the FGuid key, so it is now a direct lookup. Find throws on a missing key,
-- hence Contains first.
local function markStanding(rid)
    if not usableRid(rid) then return false end
    local okS, s = pcall(function() return FindFirstOf("UWEWorldPopSubsystem") end)
    if not okS or not s then return false end
    local key = { A = rid.A, B = rid.B, C = rid.C, D = rid.D }
    local ok, hit = pcall(function()
        local m = s.ResourceInstanceGatherStates
        if not m:Contains(key) then return false end
        m:Find(key):set(0)
        return true
    end)
    return ok and hit == true
end

-- pcall that yields nil on failure rather than the error message, so callers can treat a
-- failed read the same as an absent value.
local function try(fn, a)
    local ok, v = pcall(fn, a)
    if ok then return v end
    return nil
end

-- Deposits/outcrops are the ones the game destroys on harvest.
local function isStaticNode(name)
    local low = name:lower()
    return low:find("resourcedeposit", 1, true) ~= nil
        or low:find("resourcenode", 1, true) ~= nil
end

-- Always a string. A half-destroyed actor can hand back nil, and callers do name:lower() —
-- one nil would throw and take the whole scan down with it.
local function className(a)
    local n = try(rawName, a)
    if type(n) ~= "string" then return "" end
    return n
end

-- "BlueprintGeneratedClass /Game/.../BP_X.BP_X_C" -> "/Game/.../BP_X.BP_X_C"
-- We remember the path, not the UClass: a class can be unloaded while its spot is on
-- cooldown, and we re-resolve it at spawn time instead of holding a stale pointer.
local function classPath(a)
    local full = try(rawFullName, a)
    if type(full) ~= "string" then return nil end
    return full:match("%s(.+)$") or full
end

-- Returns the respawn time (seconds) if the name matches an enabled resource, else nil
local function matchSeconds(name, active)
    local low = name:lower()
    for _, e in ipairs(active) do
        if low:find(e.sub, 1, true) ~= nil then return e.seconds end
    end
    return nil
end

-- matchSeconds for the scan loop, remembered per class name. A name's answer only changes
-- with the settings, and currentSettings() hands out a new `active` table whenever it
-- rebuilds them, so the memo resets itself then.
local secsMemo, secsMemoFor = {}, nil
local secsActive = {}
local function secsFor(name)
    if secsMemoFor ~= secsActive then secsMemo, secsMemoFor = {}, secsActive end
    local v = secsMemo[name]
    if v == nil then
        v = matchSeconds(name, secsActive) or false
        secsMemo[name] = v
    end
    return v or nil
end

local function nodeState(a)
    return try(rawGathered, a), try(rawDestroyed, a), try(rawValid, a)
end

-- A destroyed actor reports its location as (0,0,0). Refuse such a transform outright,
-- rather than dumping a resource node at the world origin, kilometres out to sea.
local function plausible(x, y, z)
    return math.abs(x) > 100 or math.abs(y) > 100 or math.abs(z) > 100
end

-- The 1m cell a position falls in. On its own this is NOT one key per physical spot:
-- nodes of one class do sit closer together than that. See spotKey.
local function keyOf(cn, x, y, z)
    return string.format("%s@%d,%d,%d", cn,
        math.floor(x / 100), math.floor(y / 100), math.floor(z / 100))
end

-- One key per physical spot.
--
-- Up to 2.2.0 the cell above WAS the key, on the assumption that two nodes of one class
-- never share a cell. They do: Tar Graphene Deposits grow in clusters, and two of them
-- 0.93m apart (found by Bon with a real Resonator, 2026-12-05) landed in one cell. Every
-- table in the scan holds one entry per key, so the pair was tracked as a single spot:
-- break both and one came back, break one and it never came back while its twin stood.
-- A count at that place found 12 of 419 loaded resources sharing a cell with a twin.
--
-- So each cell remembers the positions seen in it. The first spot keeps the plain cell
-- key and every further one gets "#2", "#3"... The key must not depend on which twins
-- happen to exist right now (a broken twin is exactly the case that matters), which is
-- why it comes from this remembered list and not from the order of the current scan.
--
-- A husk and the replacement spawned on it sit at the very same position and must share
-- a key. Spawns use AlwaysSpawn at the recorded coordinates and pickups are restored in
-- place, so "the same spot" can be read tightly: within SAME_SPOT centimetres.
local SAME_SPOT  = 10
local SAME_SPOT2 = SAME_SPOT * SAME_SPOT
local cells   = {}   -- cell key -> { seen = time, [1] = {x, y, z, key}, [2] = ... }
local scanNow = 0    -- os.time() of the scan in progress; stamps cells for the pruner

local function spotKey(cn, x, y, z)
    local base = keyOf(cn, x, y, z)
    local list = cells[base]
    if not list then
        cells[base] = { seen = scanNow, { x = x, y = y, z = z, key = base } }
        return base
    end
    list.seen = scanNow
    for i = 1, #list do
        local p = list[i]
        local dx, dy, dz = x - p.x, y - p.y, z - p.z
        if dx * dx + dy * dy + dz * dz <= SAME_SPOT2 then return p.key end
    end
    local key = base .. "#" .. (#list + 1)
    list[#list + 1] = { x = x, y = y, z = z, key = key }
    return key
end

local function playerPos()
    local pc = FindFirstOf("PlayerController")
    if not pc then return nil end
    local loc
    pcall(function() loc = pc.Pawn:K2_GetActorLocation() end)
    return loc
end

-- Every player's position, so that on a co-op host a spot next to a friend is looked
-- after as well as one next to the host. UEHelpers.GetAllPlayers() reads the game
-- state's player list, which is cheap, unlike another FindAllOf walk of the whole object
-- array. Anything going wrong falls back to the local player alone, which is exactly the
-- single-player behaviour.
local function rawPawnLoc(pawn) return pawn:K2_GetActorLocation() end

local function playerPositions()
    local out = {}
    local ok, pawns = pcall(function() return UEHelpers.GetAllPlayers() end)
    if ok and type(pawns) == "table" then
        for _, pawn in ipairs(pawns) do
            local ok2, loc = pcall(rawPawnLoc, pawn)
            if ok2 and loc and loc.X then out[#out + 1] = loc end
        end
    end
    if #out == 0 then
        local p = playerPos()
        if p then out[1] = p end
    end
    return out
end

-- Squared distance from (x, y, z) to the nearest player, or nil with no players.
local function nearestD2(players, x, y, z)
    local best
    for i = 1, #players do
        local p = players[i]
        local dx, dy, dz = x - p.X, y - p.Y, z - p.Z
        local d2 = dx * dx + dy * dy + dz * dz
        if not best or d2 < best then best = d2 end
    end
    return best
end

-- Co-op: only the host may respawn anything.
--
-- In a co-op game the host's world is the real one. A node the host spawns is replicated
-- to everyone, and harvesting it works for everyone. A node a CLIENT spawns exists on
-- that client's screen only: the host has never heard of it, so it cannot be mined. With
-- the mod on both machines a client therefore saw two nodes on every respawned spot, the
-- host's real one and its own ghost, and the ghost "won't break" (reported by
-- Fe1eNinamu24, 2026-09-18). Refill on load made it show up the moment you swam into an
-- area. A client also sees nodes vanish for reasons that are not a harvest: replication
-- drops actors that fall out of relevance. So on a client the mod stands aside
-- completely and lets the host's copy do the work.
--
-- IsServer is true on a listen-server host, in single player and on a dedicated server;
-- false only when this machine joined someone else's game. If the question cannot be
-- answered at all (world not ready, API missing), assume NOT a client: that keeps the
-- single-player behaviour exactly as it was.
local ksl  -- KismetSystemLibrary CDO, stable for the process
local function isNetClient()
    if not ksl then
        local ok, v = pcall(function() return UEHelpers.GetKismetSystemLibrary() end)
        if ok then ksl = v end
    end
    if not ksl then return false end
    local okW, wco = pcall(function() return UEHelpers.GetWorldContextObject() end)
    if not okW or not wco then return false end
    local ok, server = pcall(function() return ksl:IsServer(wco) end)
    if not ok or type(server) ~= "boolean" then return false end
    return server == false
end

local function newGuid(a)
    pcall(function()
        local g = a.ResourceId
        g.A = math.random(-2147483648, 2147483647)
        g.B = math.random(-2147483648, 2147483647)
        g.C = math.random(-2147483648, 2147483647)
        g.D = math.random(-2147483648, 2147483647)
    end)
end

-- Cheap path for node types the game leaves alive after harvest (loose pickups, slugs):
-- just clear the flag in place. The actor here always comes from the current scan.
--
-- Co-op (2.2.1): Fe1eNinamu24 reported that a piece restored this way came back on the
-- host's screen but not on a friend's until the friend left the area and returned, while
-- deposits (new actors, which the engine sends to everyone) were fine. The flag is
-- written here through reflection, so nothing tells the engine to send the change; an
-- actor it has put to sleep for the network (dormant) is only sent again when it wakes.
-- FlushNetDormancy wakes it and ForceNetUpdate asks for it to be sent now. Epic's rule is
-- to flush BEFORE changing a replicated value, so it is called on both sides of the
-- change. Solo there is no network and both do nothing.
-- NOT verified with a second player: it could only be tested solo on one machine.
-- Returns whether the two calls went through, for the Verbose log.
local function rawFlushNet(a) a:FlushNetDormancy() end
local function rawForceNet(a) a:ForceNetUpdate() end

-- 2.2.2: the piece keeps its id and the game's record for it goes back to standing (see
-- markStanding), so the Scanner Station and the save see it too. Only when that record
-- cannot be reached does it fall back to the old fresh random id, which is what kept a
-- re-streamed piece from coming back gathered before.
local function bringBack(a)
    pcall(rawFlushNet, a)
    if not markStanding(try(rawRid, a)) then
        newGuid(a)
        -- The scan keeps each actor's id with its other fixed facts (`at.info`); this one
        -- just changed, so let the next scan read them again.
        local addr = try(rawAddr, a)
        local at = addr and locCache[addr]
        if at then at.info = nil end
    end
    pcall(function() a.bHasBeenGathered = false end)
    pcall(function() a:OnRep_HasBeenGathered() end)
    local okFlush = pcall(rawFlushNet, a)
    local okForce = pcall(rawForceNet, a)
    return okFlush, okForce
end

-- Spawn a brand-new node. Deferred spawning via UGameplayStatics is the only respawn
-- primitive the game gives us.
local function tryGet(fn)
    local ok, v = pcall(fn)
    if ok then return v end
    return nil
end

local gs, kml  -- CDOs, stable for the process

-- Class lookups resolved during the current scan. Reset at the top of every scan; see the
-- note in spawnReplacement for why this is not kept any longer than that.
local scanCls = {}

local function spawnReplacement(e)
    gs  = gs  or tryGet(function() return UEHelpers.GetGameplayStatics() end)
    kml = kml or tryGet(function() return UEHelpers.GetKismetMathLibrary() end)
    -- Not cached: the world context changes when a save is loaded.
    local wco = tryGet(function() return UEHelpers.GetWorldContextObject() end)
    if not (gs and kml and wco) then return false end

    -- Re-resolve the class now. If its asset has been unloaded, skip rather than crash.
    --
    -- Memoised for the duration of one scan only. StaticFindObject walks the object array,
    -- and a scan where a batch of the same resource came due at once was paying for that
    -- walk once per node; profiling caught those scans stalling the game for most of a
    -- second. It is deliberately not kept between scans: a class can be unloaded in the
    -- meantime, and a stale UClass pointer is the same class of bug as a stale actor.
    local cls = scanCls[e.clsPath]
    if cls == nil then
        cls = tryGet(function() return StaticFindObject(e.clsPath) end) or false
        scanCls[e.clsPath] = cls
    end
    if not cls then
        if cfg.Verbose then log("spawn skipped for " .. e.cn .. " — class not loaded") end
        return false
    end

    local spawned
    local ok, err = pcall(function()
        local xform = kml:MakeTransform(
            { X = e.x, Y = e.y, Z = e.z },
            { Pitch = e.pitch, Yaw = e.yaw, Roll = e.roll },
            { X = e.sx or 1.0, Y = e.sy or 1.0, Z = e.sz or 1.0 })
        -- 1 = ESpawnActorCollisionHandlingMethod::AlwaysSpawn
        local a = gs:BeginDeferredActorSpawnFromClass(wco, cls, xform, 1, nil, 0)
        if not a then error("deferred spawn returned nil") end
        -- UE4SS hands back an invalid UObject rather than nil when the engine refuses the
        -- spawn. The 2026-11-04 trace caught exactly that: spawns at spots no player was
        -- near came back with address 0, were counted as done, and the spot was never
        -- refilled ("Axum culture gone when I get close", Fe1eNinamu24). Only a definite
        -- "invalid" counts here; a read that merely fails proves nothing either way.
        local okV, isValid = pcall(rawValid, a)
        local okA, addr    = pcall(rawAddr, a)
        if (okV and isValid == false) or (okA and addr == 0) then
            error("deferred spawn returned an invalid object")
        end
        -- The original spot's id, set before the actor finishes spawning so the game files
        -- it under that spot and not under a fresh one (see markStanding).
        -- The record goes back to standing FIRST: a deposit reads it while it finishes
        -- spawning, and with the spot still marked mined it came out as an invisible
        -- husk (Tar Graphene Deposits, seen in game 2026-12-08; a Quartz node did not
        -- care). Then the replacement spun in a loop of husk -> respawn -> husk.
        if usableRid(e.rid) then
            pcall(function()
                local g = a.ResourceId
                g.A, g.B, g.C, g.D = e.rid.A, e.rid.B, e.rid.C, e.rid.D
            end)
            markStanding(e.rid)
        end
        gs:FinishSpawningActor(a, xform, 0)
        -- Belt and braces: a replacement must never stand there as a husk.
        if try(rawGathered, a) == true then
            pcall(function() a.bHasBeenGathered = false end)
            pcall(function() a:OnRep_HasBeenGathered() end)
        end
        spawned = a
    end)

    if not ok then
        if cfg.Verbose or not spawnFailLogged then
            spawnFailLogged = true
            log("spawn failed for " .. e.cn .. ": " .. tostring(err))
        end
        return false
    end

    -- Seed the position cache with the new actor, under its own address. The engine
    -- recycles addresses: if this one last belonged to some far-away actor, the cache
    -- would keep that stale position for up to REFRESH_AFTER seconds and the scan would
    -- treat our fresh node as out of range, see its spot as empty, and spawn another on
    -- top of it. We know exactly where we put it, so say so.
    local newAddr = try(rawAddr, spawned)
    if type(newAddr) == "number" and newAddr ~= 0 then
        locCache[newAddr] = { x = e.x, y = e.y, z = e.z, t = os.time() }
        ours[newAddr] = { cn = e.cn, x = e.x, y = e.y, z = e.z }
        if traceSub then spawnWatch[newAddr] = { cn = e.cn, scan = ticks } end
    end

    if cfg.Verbose then
        log(string.format("respawned %s at (%.0f, %.0f, %.0f) new addr=%s",
            e.cn, e.x, e.y, e.z, tostring(newAddr)))
    end
    local marked = markStanding(e.rid)
    if cfg.Verbose then
        log("  game record for that spot set back to standing: " .. tostring(marked))
    end
    return true
end

-- ===== DEEP SCAN (temporary diagnostic) =====
-- Logs the class names of the actors NEAREST to the player. Used to discover the
-- real class name of a resource whose display name does not appear in the class
-- name. Distance-sorted, so it is scale-independent.
-- Toggle with cfg.DeepScan in config.lua. Turn it off when done (costs performance).
local deepReported = false

local function playerLocation()
    local pc = FindFirstOf("PlayerController")
    if not pc then return nil end
    local pawn
    pcall(function() pawn = pc.Pawn end)
    if not pawn then return nil end
    local loc
    if pcall(function() loc = pawn:K2_GetActorLocation() end) and loc then
        return loc.X, loc.Y, loc.Z
    end
    return nil
end

local function deepScan()
    local actors = FindAllOf("Actor") or {}
    local px, py, pz = playerLocation()
    if not px then
        if not deepReported then deepReported = true; log("DEEPSCAN: player location not ready yet") end
        return
    end

    -- Collect world actors, skipping the player-attached cluster (< 2m) and
    -- gameplay-cue effect actors ("GC_" prefix), then sort by distance.
    local list = {}
    for _, a in ipairs(actors) do
        local loc
        if pcall(function() loc = a:K2_GetActorLocation() end) and loc then
            local dx, dy, dz = loc.X - px, loc.Y - py, loc.Z - pz
            local d2 = dx * dx + dy * dy + dz * dz
            if d2 >= 40000 then  -- skip everything within ~2m (held tools, vehicle, body)
                local n = ""
                pcall(function() n = a:GetClass():GetFName():ToString() end)
                if n ~= "" and n:sub(1, 3) ~= "GC_" then
                    list[#list + 1] = { d2 = d2, n = n }
                end
            end
        end
    end
    table.sort(list, function(p, q) return p.d2 < q.d2 end)

    if not deepReported then
        deepReported = true
        log("DEEPSCAN: " .. #actors .. " actors scanned")
    end

    -- One line per scan: the 10 nearest world actors with distances.
    local k = math.min(10, #list)
    local line = "NEAREST:"
    for i = 1, k do
        line = line .. "  [" .. math.floor(math.sqrt(list[i].d2) / 100) .. "m]" .. list[i].n
    end
    log(line)
end

-- How many timer fires to skip between full scans.
--
-- A scan costs a walk of the engine's whole object array, which profiling measured at 30ms
-- and up, on the game thread. Paying that every five seconds to service a five-minute
-- respawn timer buys nothing the player can perceive, so the real interval is scaled to
-- the respawn time actually chosen and capped at both ends: never coarser than 20s, so a
-- harvest is still noticed promptly, and never finer than the timer that was configured.
local function scanStride(s)
    local base = (cfg.CheckIntervalMs or 5000) / 1000
    if base <= 0 then return 1 end
    local want = s.seconds / 10
    if want < 5  then want = 5  end
    if want > 20 then want = 20 end
    local n = math.floor(want / base + 0.5)
    if n < 1 then n = 1 end
    return n
end

-- Every actor touched below comes from THIS scan's list. Nothing that outlives the scan
-- holds an actor — that is what crashed the game when an area unloaded.
-- ===== Missing item icons (2.2.2) =====
-- Tar Trek's Tar Graphene item points its icon at a texture the game does not ship
-- (T_Resource_TarGraphene_01a_Icon: "does not exist on disk" in the game log), so it shows
-- as a white square in the inventory. Of the 372 item types checked in game on 2026-12-08
-- it is the only one. The game does ship a picture of the crystal under another name, so
-- the item is pointed at that one. Only while the original is missing: once the game ships
-- its own icon, this leaves it alone. Checked once a minute, because the item data can be
-- unloaded and loaded again, which would bring the white square back.
local ICON_FIXES = {
    {
        item   = "/Game/Data/ItemType/Resource/DA_TarGraphene_ItemType.DA_TarGraphene_ItemType",
        target = "/Game/Utility/Editor/IconBaker/IconTextures/IconBaker_Resources/"
              .. "T_Resource_Placeholder_TarGraphene_Loose_Icon.T_Resource_Placeholder_TarGraphene_Loose_Icon",
        name   = "Tar Graphene",
    },
}
local ICON_EVERY  = 60    -- seconds between checks
local iconNext    = 0
local iconMissing = {}    -- original icon path -> true (missing) / false (the game has it)

local function rawIsValid(o) return o:IsValid() end
local function validObj(o) return o ~= nil and try(rawIsValid, o) == true end

local function fixIcon(f)
    local it = StaticFindObject(f.item)
    if not validObj(it) then return end                  -- not loaded yet; next time
    local k = UEHelpers.GetKismetSystemLibrary()
    local cur = k:Conv_SoftObjectReferenceToString(it.Thumbnail):ToString()
    if cur == f.target or cur == "" then return end
    if iconMissing[cur] == nil then
        -- Load it once to find out. A missing file only logs a warning in the game log.
        local okL, obj = pcall(LoadAsset, cur)
        iconMissing[cur] = not (okL and validObj(obj))
        if not iconMissing[cur] then
            log(f.name .. " icon: the game has its own picture now, left alone")
        end
    end
    if not iconMissing[cur] then return end
    local okT, tex = pcall(LoadAsset, f.target)
    if not (okT and validObj(tex)) then return end      -- placeholder gone too: do nothing
    it.Thumbnail = k:Conv_SoftObjPathToSoftObjRef(k:MakeSoftObjectPath(f.target))
    log(f.name .. " icon: the game's own file is missing, using its other crystal picture")
end

local function fixIcons(now)
    if now < iconNext then return end
    iconNext = now + ICON_EVERY
    for _, f in ipairs(ICON_FIXES) do pcall(fixIcon, f) end
end

-- ===== Collector Curio (2.3.0, off by default) =====
--
-- Found in game 2026-12-08 (savegame_12, the Collector nest in the Tar Lake):
--   * The curios at the nest are not level actors. Each one is spawned by an
--     AUWEPlaceableProxy, a marker placed in the level at the curio's spot, holding the
--     class to spawn (ActorClass), its own id (Guid) and bShouldSpawnActorOnBeginPlay.
--   * When the curio is destroyed (crushed) the proxy turns bShouldSpawnActorOnBeginPlay
--     off and keeps it off through its own save data. The game never puts a curio back
--     there (left and came back: nothing). Turning the flag back on from Lua does not last
--     either: the proxy reloads it from its save data the next time the area streams in.
--   * A curio that only MOVES away (rolled down a slope at the Wet Pits; towed) spends its
--     proxy too, but it lives on as a dynamic item filed under the PROXY'S OWN id. A
--     crushed one is dropped from the manager. So "spent, and the proxy's own id unknown
--     to the manager" means destroyed; a spent proxy whose own id is still known has its
--     curio lying somewhere else, and is left alone.
--   * UUWEDynamicItemsManager:SpawnActorAndRegisterWithGuid(class, transform, id) puts a
--     curio in the world that the game saves and restores like any other item: it was
--     still there after leaving the area and coming back, and destroying it took its id
--     out of the manager's save (DynamicItemsSave.DynamicItems).
-- So a spent proxy is refilled through the manager with an id derived from the proxy's
-- own id. Whether that refill exists anywhere (in the save, or loaded) is then a question
-- the game answers, across sessions too: a curio you towed home and kept blocks the next
-- refill, a crushed one frees it. Nothing is written to disk by the mod.
-- Never read a proxy's GetSpawnedActor().SpawnedActor: once its item is destroyed that is
-- a pointer to a freed actor, and touching it crashed the game (2026-12-08).
local CURIO_CLASS    = "BP_CollectorCurio_C"
local CURIO_SUB      = "collectorcurio"
-- A curio this close to the spot means it is still there. The three nest proxies stand only
-- 2.1 m apart, so wider would count a neighbour's curio; a refill rolled 0.7-0.8 m while
-- settling (2026-12-08).
local CURIO_ON_SPOT2 = 120 * 120
-- A curio is a physics item: spawned at the edge of the loaded area it can drop before the
-- ground is there. So it is only brought back with a player this close (resources: 150 m).
local CURIO_NEAR2    = 6000 * 6000
local curioPending   = {}          -- proxy id -> { due, nearScans, fails }
local proxyPaths     = {}          -- proxy id -> class path it spawns ("" = not a curio)
-- Proxies seen with a curio this session (their own, or our refill). One of these that
-- then goes empty was emptied in front of the mod (picked up, crushed) and waits the full
-- respawn time, like any resource. Only a spot never seen filled this session gets Refill
-- on load's short wait, the same rule the main scan uses with `watched`.
local curioSeen      = {}        -- proxy id -> true

local function i32(v)
    v = v & 0xFFFFFFFF
    if v >= 0x80000000 then v = v - 0x100000000 end
    return v
end
-- The refill's id: the proxy's id with three of its four words changed by fixed values,
-- so one proxy always maps to the same refill id and never to the proxy's own.
local function curioId(g)
    return { A = i32(g.A ~ 0x52524553), B = i32(g.B ~ 0x50415752), C = g.C, D = i32(g.D ~ 0x4E435552) }
end
local function guidKey(g) return string.format("%d,%d,%d,%d", g.A, g.B, g.C, g.D) end

local function rawProxyGuid(px) local g = px.Guid return { A = g.A, B = g.B, C = g.C, D = g.D } end
local function rawProxyArmed(px) return px.bShouldSpawnActorOnBeginPlay end

-- true / false, or nil when the manager cannot be asked (then nothing is done).
local function curioKnown(m, id)
    local ok, r = pcall(function()
        return m.DynamicItemsSave.DynamicItems:Contains(id) or m.ActiveActorsByID:Contains(id)
    end)
    if not ok then return nil end
    return r == true
end

-- Any error counts as a failed spawn (and so towards giving up), never as a dead pass.
local function spawnCurio(m, e)
    local ok, act = pcall(function()
        local cls = StaticFindObject(e.path)
        if not validObj(cls) then
            local okL, c = pcall(LoadAsset, e.path)
            cls = okL and c or nil
        end
        if not validObj(cls) then return nil end
        local rot = try(rawRot, e.px) or { Pitch = 0, Yaw = 0, Roll = 0 }
        local xf = UEHelpers.GetKismetMathLibrary():MakeTransform(
            { X = e.x, Y = e.y, Z = e.z }, rot, { X = 1, Y = 1, Z = 1 })
        return m:SpawnActorAndRegisterWithGuid(cls, xf, curioId(e.g))
    end)
    return ok and validObj(act)
end

local function curioPass(s, now, isNear, players)
    local secs = secsFor(CURIO_CLASS)
    if not secs then curioPending = {} return end
    local proxies = FindAllOf("UWEPlaceableProxy")
    proxies = proxies or {}
    local ksl = UEHelpers.GetKismetSystemLibrary()

    -- Spent curio proxies near a player. Only the near ones are read past their position.
    local spent = {}
    for _, px in ipairs(proxies) do
        local loc = try(rawLoc, px)
        if loc and plausible(loc.X, loc.Y, loc.Z) and isNear(loc.X, loc.Y, loc.Z) then
            local g = try(rawProxyGuid, px)
            -- An all-zero id would make every such proxy share one record and one refill.
            if g and (g.A ~= 0 or g.B ~= 0 or g.C ~= 0 or g.D ~= 0) then
                local key = guidKey(g)
                local path = proxyPaths[key]
                if path == nil then
                    -- ActorClass is a real soft class pointer, the one kind of property it is
                    -- safe to hand to Conv_SoftClassReferenceToString. A failed read is not
                    -- remembered: it is tried again next scan.
                    local okP, ps = pcall(function()
                        return ksl:Conv_SoftClassReferenceToString(px.ActorClass):ToString()
                    end)
                    if okP and type(ps) == "string" then
                        path = ps:lower():find(CURIO_SUB, 1, true) and ps or ""
                        proxyPaths[key] = path
                    end
                end
                if path and path ~= "" then
                    local armed = try(rawProxyArmed, px)
                    if armed == false then
                        local d2 = nearestD2(players, loc.X, loc.Y, loc.Z)
                        spent[#spent + 1] = { px = px, g = g, key = key, path = path,
                                              x = loc.X, y = loc.Y, z = loc.Z,
                                              close = d2 ~= nil and d2 <= CURIO_NEAR2 }
                    elseif armed == true then
                        curioPending[key] = nil   -- the proxy still hands out its own curio
                        curioSeen[key] = true
                    end
                end
            end
        end
    end
    -- A queued spot nobody is close to starts counting its settle scans again, so the scan
    -- that sees the area stream back in does not fire straight away.
    local nearNow = {}
    for _, e in ipairs(spent) do if e.close then nearNow[e.key] = true end end
    for k, q in pairs(curioPending) do
        if not nearNow[k] then q.nearScans = 0 end
    end
    if #spent == 0 then return end

    local m = FindFirstOf("UWEDynamicItemsManager")
    if not validObj(m) then return end
    local live = {}
    for _, c in ipairs(FindAllOf(CURIO_CLASS) or {}) do
        local l = try(rawLoc, c)
        if l and plausible(l.X, l.Y, l.Z) then live[#live + 1] = l end
    end

    local budget = 1
    for _, e in ipairs(spent) do
        local occupied = false
        for _, l in ipairs(live) do
            local dx, dy, dz = l.X - e.x, l.Y - e.y, l.Z - e.z
            if dx * dx + dy * dy + dz * dz <= CURIO_ON_SPOT2 then occupied = true break end
        end
        local own   = curioKnown(m, e.g)            -- the proxy's own curio, moved away
        local known = curioKnown(m, curioId(e.g))   -- our refill
        if own == nil or known == nil then
            -- cannot tell: leave it
        elseif own or known or occupied then
            curioPending[e.key] = nil
            curioSeen[e.key] = true
        else
            local q = curioPending[e.key]
            if not q then
                -- Seen filled earlier this session: emptied in front of the mod, so the full
                -- respawn time. Never seen filled (crushed in an earlier session, or before
                -- the switch was on): Refill on load's short wait, like the main scan.
                local wait = secs
                if s.refillOnLoad and not curioSeen[e.key] and wait > REFILL_GRACE then
                    wait = REFILL_GRACE
                end
                curioPending[e.key] = { due = now + wait, nearScans = e.close and 1 or 0 }
                if cfg.Verbose then
                    log(string.format("queued Collector Curio at (%.0f, %.0f, %.0f) — back in %ss",
                        e.x, e.y, e.z, tostring(wait)))
                end
            elseif e.close then
                q.nearScans = (q.nearScans or 0) + 1
                if now >= q.due and q.nearScans >= SETTLE_SCANS and budget > 0 then
                    budget = budget - 1
                    if spawnCurio(m, e) then
                        curioPending[e.key] = nil
                        curioSeen[e.key] = true
                        if cfg.Verbose then
                            log(string.format("brought back a Collector Curio at (%.0f, %.0f, %.0f)",
                                e.x, e.y, e.z))
                        end
                    else
                        q.fails = (q.fails or 0) + 1
                        q.due = now + SPAWN_RETRY_SECS
                        if q.fails >= SPAWN_RETRIES then
                            log(string.format("giving up on the Collector Curio at (%.0f, %.0f, %.0f) after %d failed spawns",
                                e.x, e.y, e.z, q.fails))
                            curioPending[e.key] = nil
                            proxyPaths[e.key] = ""   -- not again this session
                        end
                    end
                end
            end
        end
    end
end

local function tick()
    local s = currentSettings()
    if not s.enabled then return end
    secsActive = s.active

    -- Diagnostic: read-only catalog runs on EVERY wake (not gated by the scan stride) so a
    -- dev standing on a resource captures it within one interval instead of waiting a whole
    -- stride. Dev-only (cfg.Catalog), never on in a release.
    if catalog then pcall(function() catalog.run(log) end) end

    -- Cheapest possible early out: the skipped fires must not touch the engine at all.
    wakes = wakes + 1
    if (wakes % scanStride(s)) ~= 0 then return end

    -- Local UI only, so it runs on a co-op client too.
    fixIcons(os.time())

    -- Co-op client: stand aside entirely (see isNetClient). Everything remembered is
    -- dropped too. It describes a world this machine does not own, and must not fire later
    -- as a burst of respawns when the player goes back to their own single-player save.
    if isNetClient() then
        if not clientMode then
            clientMode = true
            snapshot, pending, watched, dyingSeen, cells, ours = {}, {}, {}, {}, {}, {}
            curioPending, curioSeen = {}, {}
            log("joined a co-op game as a client: respawns are handled by the host's copy of the mod")
        end
        return
    elseif clientMode then
        clientMode = false
        log("hosting or playing solo: respawns active")
    end

    traceSub = (type(cfg.Trace) == "string" and cfg.Trace ~= "") and cfg.Trace:lower() or nil

    if cfg.DeepScan then pcall(deepScan) end

    local now = os.time()
    scanNow = now

    -- cfg.Profile splits the scan into its three phases so a hitch can be attributed to
    -- one of them instead of guessed at. os.clock() is CPU time, which is what we want:
    -- this all runs on the game thread, so CPU time here is frame time the player loses.
    local prof = cfg.Profile
    local tFind = prof and os.clock() or 0
    local nodes = FindAllOf("UWEWorldPopResourceBaseActor") or {}
    if prof then tFind = os.clock() - tFind end

    -- Everyone in the game, not only the local player: on a co-op host a spot harvested by
    -- a friend 500m away must be looked after too, and only the host's copy acts.
    local players = playerPositions()

    ticks = ticks + 1

    if probe then pcall(function() probe.run(nodes, log) end) end

    -- Nothing to do without a player to measure distance from.
    if #players == 0 then return end
    local function isNear(x, y, z)
        local d2 = nearestD2(players, x, y, z)
        return d2 ~= nil and d2 <= NEAR2
    end
    -- See HARVEST_RANGE: seen breaking, or a player close enough to have mined it.
    local function wasHarvested(key, e)
        if dyingSeen[key] then return true end
        local d2 = nearestD2(players, e.x, e.y, e.z)
        return d2 ~= nil and d2 <= HARVEST2
    end
    for k, t in pairs(dyingSeen) do
        if now - t > DYING_TTL then dyingSeen[k] = nil end
    end

    -- The world holds well over a thousand resource actors, and this runs on the game
    -- thread. Reflecting over every one of them each scan is what made the game hitch
    -- every 5 seconds. Almost all of them are kilometres away and cannot be harvested,
    -- so cull by distance FIRST, using one cheap lookup, and do the real work only for
    -- the handful within reach.
    --
    -- Resource nodes never move, so their positions are cached by object address. Entries
    -- do go stale — the engine recycles addresses once it collects an actor — so they are
    -- re-read after a while. That refresh is spread across scans rather than dropping the
    -- whole cache at once, which would just move the hitch to once a minute.
    --
    -- 150 a scan turned out to be most of what was left of the scan cost: profiling showed
    -- the loop spending 19-36ms with 150 forced re-reads on every single pass, in a world
    -- that was otherwise fully cached. Positions do not go stale anywhere near fast enough
    -- to be worth that, so the trickle is much slower now.
    local refreshBudget = 25

    -- Swimming into a new area streams in hundreds of actors at once, none of them cached.
    -- Reading them all in a single scan is a visible hitch, so spread that over a few
    -- scans too; a node missed this pass is simply picked up on the next one.
    local coldBudget = 250

    -- 1. Read the world as it is right now, near the player.
    --    standing  : a healthy node occupies this spot
    --    nearIntact: what we will spawn from if it gets harvested
    --    flagged   : gathered but NOT destroyed (loose pickups, slugs, and nodes already
    --                gathered when the save loaded) -> these can be un-flagged in place
    local standing, nearIntact, flagged = {}, {}, {}
    -- The first healthy node met on each spot this scan, to catch two stacked on one (see
    -- `ours`): { a = actor, addr = address, mine = spawned by this mod }.
    local standingBy = {}

    -- Take one of our own replacements back off a spot the game has filled again itself.
    local function removeOurs(a, addr, name, loc)
        pcall(function() a:K2_DestroyActor() end)
        ours[addr], locCache[addr] = nil, nil
        if cfg.Verbose then
            log(string.format("removed our %s at (%.0f, %.0f, %.0f) — the game put its own back on that spot",
                name, loc.X, loc.Y, loc.Z))
        end
    end

    -- Defined once per scan, not once per actor. The old shape built this closure inside
    -- the loop, so every node in the world cost a throwaway function object every scan.
    local function processNode(a)
        -- The address is only ever used as a table key, so a number can be used as-is
        -- instead of minting a garbage string for every node on every scan. Anything that
        -- is not a number still goes through tostring(), because a userdata key would hash
        -- by identity and quietly miss the cache on every lookup.
        local addr = try(rawAddr, a)
        if type(addr) ~= "number" then
            addr = addr ~= nil and tostring(addr) or nil
        end
        if not addr then return end

        if spawnWatch[addr] then
            log(string.format("TRACE spawned %s addr=%s is in the engine's list this scan",
                spawnWatch[addr].cn, tostring(addr)))
            spawnWatch[addr] = nil
        end

        local at = locCache[addr]
        if at and (now - at.t) >= REFRESH_AFTER and refreshBudget > 0 then
            refreshBudget = refreshBudget - 1
            at = nil
        end
        if not at then
            if coldBudget <= 0 then return end   -- catch it on the next scan
            coldBudget = coldBudget - 1
            local loc = try(rawLoc, a)
            if not loc then return end
            at = { x = loc.X, y = loc.Y, z = loc.Z, t = now }
            locCache[addr] = at
        end
        -- Stamped for every node this scan saw, near or far. The pruner below reads it to
        -- tell "still in the world" apart from "gone, and this entry is dead weight".
        at.seen = now

        if not isNear(at.x, at.y, at.z) then return end   -- too far to matter

        -- Within reach: now it is worth the reflection calls.
        local gathered, destroyed, valid = nodeState(a)

        -- Dev.Trace: record every in-range actor whose class matches, dying ones included,
        -- keyed by ADDRESS. Two actors can share one spot (a husk and its replacement), so
        -- the spot key alone would hide exactly the case being chased.
        if traceSub then
            local tn = className(a)
            if tn:lower():find(traceSub, 1, true) then
                traceNow[addr] = {
                    -- A dying actor can sit at (0,0,0): do not let that into `cells`.
                    spot = (plausible(at.x, at.y, at.z) and spotKey or keyOf)(tn, at.x, at.y, at.z),
                    x = at.x, y = at.y, z = at.z,
                    state = string.format("gathered=%s destroyed=%s valid=%s",
                        tostring(gathered), tostring(destroyed), tostring(valid)),
                }
            end
        end

        -- Remember spots whose node is breaking: a harvested node stays in the engine's list
        -- flagged gathered/destroyed for a while (20-30s for Axum in the 2026-11-05 trace)
        -- before it goes. That is what tells a harvest apart from the area streaming out.
        -- The key comes from the cached position: a dying actor can report (0,0,0).
        -- Only a node that was standing on the previous scan counts: a husk handed back
        -- already-gathered by a save load is not a fresh harvest. The 2026-11-05 re-check
        -- caught exactly that: a load-restored Axum later streamed out and was counted.
        if (destroyed == true or gathered == true) and plausible(at.x, at.y, at.z) then
            local dn = at.info and at.info.cn or className(a)
            if dn ~= "" and matchSeconds(dn, s.active) then
                local dk = spotKey(dn, at.x, at.y, at.z)
                if snapshot[dk] then dyingSeen[dk] = now end
            end
        end

        if valid == false or destroyed == true then return end

        -- `at.info`: what never changes on a resource actor (class, class path, rotation,
        -- scale, ResourceId), read once and kept with its cached position. Re-reading all of
        -- that on every node within 150 m was most of the scan: 846 nodes near the lifepod,
        -- ~21 ms a scan (2026-12-08). The position is still read live below, and a node
        -- that is no longer where its record says (an address the engine handed to another
        -- actor) has everything read again.
        -- Position first: it decides whether the cached facts still belong to this actor.
        local loc = try(rawLoc, a)
        if not loc or not plausible(loc.X, loc.Y, loc.Z) then return end
        local info = at.info
        if info then
            local dx, dy, dz = loc.X - info.x, loc.Y - info.y, loc.Z - info.z
            if dx * dx + dy * dy + dz * dz > SAME_SPOT2 then
                -- Not where its record says: another actor got this address. Forget the
                -- record, cached position included (the range check reads that one).
                info, at.info = nil, nil
                at.x, at.y, at.z, at.t = loc.X, loc.Y, loc.Z, now
            elseif dx ~= 0 or dy ~= 0 or dz ~= 0 then
                -- Nudged a little: same actor, but keep the record on its live position so
                -- a respawn lands exactly there (and gets the same spot key).
                info.x, info.y, info.z = loc.X, loc.Y, loc.Z
            end
        end
        local name = info and info.cn or className(a)
        if name == "" then return end

        if s.debug and not seenNames[name] then
            seenNames[name] = true
            log("found resource class: " .. name)
        end

        if not secsFor(name) then return end

        local key = spotKey(name, loc.X, loc.Y, loc.Z)

        if gathered == true then
            flagged[key] = a
            return
        end
        if gathered ~= false then return end

        -- Two healthy nodes on one spot, and one of them is ours: the game brought its own
        -- back after we had already respawned it. Keep the game's. Two of the game's own
        -- (a few loose Quartz pairs really do share a position) are left alone.
        local mine = ours[addr]
        if mine then
            local dx, dy, dz = loc.X - mine.x, loc.Y - mine.y, loc.Z - mine.z
            if mine.cn ~= name or dx * dx + dy * dy + dz * dz > SAME_SPOT2 then
                ours[addr], mine = nil, nil   -- a recycled address, not our node
            end
        end
        local first = standingBy[key]
        if not first then
            standingBy[key] = { a = a, addr = addr, mine = mine ~= nil }
        elseif mine and not first.mine then
            removeOurs(a, addr, name, loc)
            return
        elseif first.mine and not mine then
            removeOurs(first.a, first.addr, name, loc)
            standingBy[key] = { a = a, addr = addr, mine = false }
        end

        standing[key] = true
        dyingSeen[key] = nil   -- intact again: an older "seen breaking" no longer applies

        if not info then
            local rot = try(rawRot, a)
            local cp  = classPath(a)
            if rot and cp then
                -- Scale matters: the game places some formations (Mineralized Clinker)
                -- scaled up, and a replacement spawned at 1.0 comes back visibly shrunken.
                -- nil is fine — the spawn falls back to 1.0.
                local scl = try(rawScale, a)
                info = {
                    cn = name, clsPath = cp,
                    x = loc.X, y = loc.Y, z = loc.Z,
                    pitch = rot.Pitch, yaw = rot.Yaw, roll = rot.Roll,
                    sx = scl and scl.X, sy = scl and scl.Y, sz = scl and scl.Z,
                    rid = try(rawRid, a),   -- for markStanding
                    static = isStaticNode(name),
                }
                at.info = info
            end
        end
        -- The same table every scan: snapshot / watched only read it, and a queued
        -- respawn copies its fields into an entry of its own.
        if info then nearIntact[key] = info end
    end

    local tLoop = prof and os.clock() or 0
    for _, a in ipairs(nodes) do
        pcall(processNode, a)
    end
    if prof then tLoop = os.clock() - tLoop end

    -- Dev.Trace: log what changed since the last scan, one line per actor.
    if traceSub then
        for addr, t in pairs(traceNow) do
            local was = traceLast[addr]
            if not was then
                log(string.format("TRACE seen   %s addr=%s %s", t.spot, tostring(addr), t.state))
            elseif was.state ~= t.state then
                log(string.format("TRACE change %s addr=%s %s (was %s)",
                    t.spot, tostring(addr), t.state, was.state))
            end
        end
        for addr, t in pairs(traceLast) do
            if not traceNow[addr] then
                log(string.format("TRACE gone   %s addr=%s (spot in range of a player: %s)",
                    t.spot, tostring(addr), tostring(isNear(t.x, t.y, t.z))))
            end
        end
        traceLast, traceNow = traceNow, {}
    end
    -- Every entry left was spawned in an earlier scan (spawns happen further down) and
    -- did not turn up in this scan's FindAllOf at all: the engine removed it.
    for addr, w in pairs(spawnWatch) do
        log(string.format("TRACE spawned %s addr=%s is NOT in the engine's list (removed already)",
            w.cn, tostring(addr)))
        spawnWatch[addr] = nil
    end

    -- Verbose only: husks (flagged-but-alive nodes) are what refill-on-load feeds on, so
    -- their count appearing here is the first thing to check when a refill seems dead.
    if cfg.Verbose then
        local nf = 0
        for _ in pairs(flagged) do nf = nf + 1 end
        if nf ~= lastFlaggedCount then
            log("flagged husks in range: " .. nf .. " (was " .. lastFlaggedCount .. ")")
            lastFlaggedCount = nf
        end
    end
    local tTail = prof and os.clock() or 0

    -- An entry for an actor that no longer turns up in a scan is dead weight: the engine
    -- destroyed or streamed it out and will never hand that address back as this node.
    -- Left alone the table grows for the whole session, which is the shape of a slow leak.
    if (ticks % PRUNE_EVERY) == 0 then
        local cutoff = now - PRUNE_STALE
        for addr, at in pairs(locCache) do
            if (at.seen or at.t) < cutoff then locCache[addr] = nil end
        end
        for addr in pairs(ours) do
            if not locCache[addr] then ours[addr] = nil end
        end
        -- Same for the remembered spots of a cell nobody has been near for a while. A
        -- cell with a respawn still queued is kept: its key has to mean the same spot
        -- when the player comes back. With nothing queued the cell is forgotten together
        -- with whatever still refers to its keys: learned again later, "#2" may name the
        -- other twin, and a stale `watched` entry would then carry the wrong position.
        for base, list in pairs(cells) do
            if list.seen < cutoff then
                local queued = false
                for i = 1, #list do
                    if pending[list[i].key] then queued = true break end
                end
                if not queued then
                    for i = 1, #list do
                        watched[list[i].key]   = nil
                        dyingSeen[list[i].key] = nil
                    end
                    cells[base] = nil
                end
            end
        end
    end

    -- 2. A spot we were watching that no longer has a node standing on it may have been
    --    harvested. No actor is touched here, only what the scan recorded. Whether it
    --    counts is decided by wasHarvested: seen breaking, or a player right there.
    local cooldown = s.active[1] and s.active[1].seconds or nil
    for key, e in pairs(snapshot) do
        -- A resource just switched OFF in the menu drops out of `standing` (the scan only
        -- counts enabled resources), so all its intact nodes would look "harvested" here.
        -- Not a harvest: skip anything that is no longer enabled.
        if not standing[key] and not pending[key] and matchSeconds(e.cn, s.active) then
            -- Vanishing alone is not proof of a harvest: the world streams actors out while
            -- the player is still well inside 150m (seen on 2026-11-05: titanium, clinker,
            -- a slug and celestine all "vanished" while the player just swam past). Counting
            -- those queued respawns that could stack a duplicate on the original once it
            -- streamed back. So it counts only if the node was seen breaking (harvested
            -- nodes linger flagged/destroyed for a while), or a player is within real
            -- harvest range of the spot right now.
            local secs = cooldown or 300
            if wasHarvested(key, e) then
                pending[key] = {
                    cn = e.cn, clsPath = e.clsPath, static = e.static,
                    x = e.x, y = e.y, z = e.z,
                    pitch = e.pitch, yaw = e.yaw, roll = e.roll,
                    sx = e.sx, sy = e.sy, sz = e.sz, rid = e.rid,
                    due = now + secs,
                }
                if cfg.Verbose then
                    log(string.format("queued %s at (%.0f, %.0f, %.0f) — back in %ss",
                        e.cn, e.x, e.y, e.z, tostring(secs)))
                end
            elseif cfg.Verbose and isNear(e.x, e.y, e.z) then
                log(string.format("ignored %s at (%.0f, %.0f, %.0f) — gone without being harvested (streamed out)",
                    e.cn, e.x, e.y, e.z))
            end
        end
    end

    -- 3. Nodes sitting there flagged-but-alive: queue them too, unless a healthy node is
    --    already on that spot.
    for key, a in pairs(flagged) do
        if not standing[key] and not pending[key] then
            local loc, rot, scl, cp, name
            pcall(function() loc = a:K2_GetActorLocation() end)
            pcall(function() rot = a:K2_GetActorRotation() end)
            pcall(function() scl = a:GetActorScale3D() end)
            cp   = classPath(a)
            name = className(a)
            if loc and rot and cp and name ~= "" and plausible(loc.X, loc.Y, loc.Z) then
                local secs = matchSeconds(name, s.active) or 300
                -- Never seen intact this session = harvested before the mod could watch
                -- it (earlier session / pre-mod). The game hands those back flagged on
                -- save load; they have already waited, so give them the grace instead.
                -- A live harvest is different: its spot is in `watched`, so it still
                -- pays the full timer.
                local tag = "[flagged]"
                if s.refillOnLoad and not watched[key] and secs > REFILL_GRACE then
                    secs = REFILL_GRACE
                    tag = "[flagged, refill-on-load]"
                end
                pending[key] = {
                    cn = name, clsPath = cp, static = isStaticNode(name),
                    x = loc.X, y = loc.Y, z = loc.Z,
                    pitch = rot.Pitch, yaw = rot.Yaw, roll = rot.Roll,
                    sx = scl and scl.X, sy = scl and scl.Y, sz = scl and scl.Z,
                    rid = try(rawRid, a),
                    due = now + secs,
                }
                if cfg.Verbose then
                    log(string.format("queued %s at (%.0f, %.0f, %.0f) — back in %ss  %s",
                        name, loc.X, loc.Y, loc.Z, tostring(secs), tag))
                end
            elseif cfg.Verbose then
                -- A husk we could not queue would otherwise vanish without a trace; this
                -- is the line that says whether load-restored husks die at this gate.
                log(string.format("flagged %s DROPPED (loc=%s rot=%s cls=%s)",
                    name ~= "" and name or "?",
                    loc and string.format("%.0f,%.0f,%.0f", loc.X, loc.Y, loc.Z) or "nil",
                    tostring(rot ~= nil), tostring(cp ~= nil)))
            end
        end
    end

    snapshot = nearIntact

    -- Watch every intact spot in reach, not only the ones we have respawned at ourselves.
    -- With a longer gap between scans a harvest can start and finish inside one of them,
    -- and the "what disappeared since last scan" check above would never see it. The
    -- backstop below then heals the spot on a later pass, for as long as the player is
    -- still in the area.
    for key, e in pairs(nearIntact) do
        if not watched[key] then watched[key] = e end
    end

    -- 3b. Backstop. A spot we have respawned at before, which is now empty while the
    --     player is standing next to it, was harvested — whether or not we caught the
    --     moment it vanished. Without this a single missed scan leaves the spot dead
    --     forever; with it, the spot always heals itself on the next pass.
    for key, e in pairs(watched) do
        if not isNear(e.x, e.y, e.z) then
            -- Out of range: forget it. Otherwise, when the player swims back and the area
            -- has not finished re-streaming its actors, the spot would look "empty" and we
            -- would hand out a free resource node nobody harvested.
            watched[key] = nil
        elseif not standing[key] and not flagged[key] and not pending[key]
               and wasHarvested(key, e) then
            -- Same rule as the snapshot check: an empty spot that merely streamed out is
            -- not a harvest.
            do
                local secs = matchSeconds(e.cn, s.active)
                if secs then
                    pending[key] = {
                        cn = e.cn, clsPath = e.clsPath, static = e.static,
                        x = e.x, y = e.y, z = e.z,
                        pitch = e.pitch, yaw = e.yaw, roll = e.roll,
                        sx = e.sx, sy = e.sy, sz = e.sz, rid = e.rid,
                        due = now + secs,
                    }
                    if cfg.Verbose then
                        log(string.format("queued %s at (%.0f, %.0f, %.0f) — back in %ss  [empty spot]",
                            e.cn, e.x, e.y, e.z, tostring(secs)))
                    end
                end
            end
        end
    end

    -- 4. Bring back everything whose cooldown has elapsed.
    --
    -- Respawning is the expensive half of a scan: every one of them resolves a class and
    -- spawns an actor. Profiling caught scans where a batch came due together stalling the
    -- game for most of a second, so only a few are done per scan. Whatever is left stays
    -- queued, and is already past due, so it goes first next time.
    scanCls = {}
    local spawnBudget = 3

    for key, e in pairs(pending) do
      -- Resource switched OFF while this spot was queued: drop it. While it is off its
      -- nodes are not counted as standing, so firing would stack a second node on top of
      -- one that is still there.
      if not matchSeconds(e.cn, s.active) then
        pending[key] = nil
        if cfg.Verbose then log("dropped " .. e.cn .. " from the queue — resource switched off") end
      else
        -- Only act on a spot a player is next to, and only once that area has had a scan
        -- to settle. A spot nobody is near is usually streamed out: the 2026-11-04 trace
        -- showed spawns there coming back invalid, and its husk (if any) is not in view
        -- to be restored in place. Swimming back in, the area streams its actors over a
        -- moment, so the first scan in range can still be missing the original. Waiting
        -- for a second scan in a row keeps us from stacking a spawn on top of it. Past-due
        -- entries simply wait; they fire within a scan or two of a player arriving.
        if isNear(e.x, e.y, e.z) then
            e.nearScans = (e.nearScans or 0) + 1
        else
            e.nearScans = 0
        end

        if now >= e.due and e.nearScans >= SETTLE_SCANS then
            local settled = true
            if standing[key] then
                -- The area re-streamed the original back on its own; nothing to do.
                if cfg.Verbose then log("skipped " .. e.cn .. " — a node is already there") end
            elseif not e.static and flagged[key] then
                -- Alive, just flagged: clearing the flag is enough, and cheaper.
                local _, okFlush, okForce = pcall(bringBack, flagged[key])
                if cfg.Verbose then
                    log(string.format("restored %s in place addr=%s (sent to other players: flush=%s force=%s)",
                        e.cn, tostring(try(rawAddr, flagged[key])),
                        tostring(okFlush), tostring(okForce)))
                end
            elseif spawnBudget > 0 then
                spawnBudget = spawnBudget - 1
                -- Clear the harvested husk off the spot before putting a new node on it.
                -- Without this every cycle leaves another gathered-but-undestroyed actor
                -- stacked at the same coordinates.
                if cfg.Verbose then
                    log(string.format("due: spawning %s (player near the spot: %s, husk in view: %s)",
                        e.cn, tostring(isNear(e.x, e.y, e.z)), tostring(flagged[key] ~= nil)))
                end
                if flagged[key] then
                    pcall(function() flagged[key]:K2_DestroyActor() end)
                end
                local okS, spawnedOk = pcall(spawnReplacement, e)

                if okS and spawnedOk then
                    -- Record the spot as occupied RIGHT NOW. The scan that builds
                    -- `snapshot` ran before this spawn, so without this the new node is
                    -- invisible to the next scan's "what disappeared?" check — and a
                    -- player who harvests it before the next scan (5s) would kill the spot
                    -- forever. That is what made a spot stop respawning after a round or
                    -- two.
                    snapshot[key] = {
                        cn = e.cn, clsPath = e.clsPath, static = e.static,
                        x = e.x, y = e.y, z = e.z,
                        pitch = e.pitch, yaw = e.yaw, roll = e.roll,
                        sx = e.sx, sy = e.sy, sz = e.sz, rid = e.rid,
                    }
                    watched[key] = snapshot[key]
                else
                    -- A failed spawn used to be forgotten here, and the spot with it.
                    -- Keep it queued and try again shortly; give up only after repeated
                    -- failures with a player right there (class gone for good, say).
                    e.fails = (e.fails or 0) + 1
                    if e.fails < SPAWN_RETRIES then
                        settled = false
                        e.due = now + SPAWN_RETRY_SECS
                    else
                        log(string.format("giving up on %s at (%.0f, %.0f, %.0f) after %d failed spawns",
                            e.cn, e.x, e.y, e.z, e.fails))
                    end
                end
            else
                settled = false   -- out of budget this scan; leave it queued
            end
            if settled then pending[key] = nil end
        end
      end
    end

    -- 5. Collector Curios (own switch, off by default).
    local okC, errC = pcall(curioPass, s, now, isNear, players)
    if not okC and cfg.Verbose then log("curio pass failed: " .. tostring(errC)) end

    if prof then
        local cached = 0
        for _ in pairs(locCache) do cached = cached + 1 end
        log(string.format(
            "profile: nodes=%d cached=%d cold=%d | find=%.1fms loop=%.1fms tail=%.1fms",
            #nodes, cached, 250 - coldBudget,
            tFind * 1000, tLoop * 1000, (os.clock() - tTail) * 1000))
    end
end


LoopAsync(cfg.CheckIntervalMs, function()
    ExecuteInGameThread(function() pcall(tick) end)
    return false
end)

local how = hasModSettings and "SN2ModSettings detected — adjust in the in-game menu"
                           or  "using config.lua — SN2ModSettings not found"
log("ready v2.3.0 (lang=" .. lang.code .. ", " .. how .. ")")

do  -- report the settings actually in effect, so a stale menu value is never a mystery
    local s = currentSettings()
    log(string.format(
        "settings: enabled=%s  respawn=%ds  (%s)  resources=%d  scan=every %.0fs",
        tostring(s.enabled), s.seconds,
        s.fromMenu and "from the in-game menu" or "from config.lua",
        s.count or #s.active, scanStride(s) * (cfg.CheckIntervalMs or 5000) / 1000))
end
