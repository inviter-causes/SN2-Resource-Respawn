-- Mock UE4SS environment + tests for ResourceRespawn/Scripts/main.lua
--
-- main.lua is loaded unmodified. Everything it reaches for (FindAllOf, UEHelpers, the
-- actor reflection API, LoopAsync) is faked here, so the whole scan can be driven from
-- Lua without launching the game.
--
-- Run via tests/run.py, which sets up a temp CWD containing a fake SN2ModSettings tree.

local SCRIPTS = ...
package.path = SCRIPTS .. "/?.lua;" .. package.path

--------------------------------------------------------------------------------
-- Controllable clock. Cooldowns are in os.time() seconds, so tests advance this
-- instead of sleeping.
--------------------------------------------------------------------------------
local CLOCK = { t = 100000 }
os.time = function() return CLOCK.t end

--------------------------------------------------------------------------------
-- Instrumentation
--------------------------------------------------------------------------------
local counts = {}
local function bump(k) counts[k] = (counts[k] or 0) + 1 end
local function reset() counts = {} end
local function got(k) return counts[k] or 0 end

-- Count opens per path so the settings-file read can be observed directly.
local realopen = io.open
local opens = {}
io.open = function(path, mode)
    opens[path] = (opens[path] or 0) + 1
    return realopen(path, mode)
end
local function opensOf(suffix)
    local n = 0
    for p, c in pairs(opens) do
        if p:sub(-#suffix) == suffix then n = n + c end
    end
    return n
end

--------------------------------------------------------------------------------
-- World + actor mocks
--------------------------------------------------------------------------------
-- netClient: this machine joined someone else's co-op game (IsServer -> false).
-- others: extra players' positions, as a co-op host sees them.
local world = { nodes = {}, player = { X = 0, Y = 0, Z = 0 }, netClient = false, others = {} }
local nextAddr = 4096

local function makeClass(name)
    local full = "BlueprintGeneratedClass /Game/Res/" .. name .. "." .. name .. "_C"
    local fname = { ToString = function() return name end }
    return {
        GetFName    = function() return fname end,
        GetFullName = function() return full end,
    }
end

local function makeActor(name, x, y, z, gathered, scale)
    nextAddr = nextAddr + 8
    local cls = makeClass(name)
    local s = scale or 1.0
    local a
    a = {
        __addr  = nextAddr,
        __alive = true,
        bHasBeenGathered       = gathered and true or false,
        bActorIsBeingDestroyed = false,
        ResourceId = { A = 0, B = 0, C = 0, D = 0 },
        GetAddress          = function() bump("GetAddress") return a.__addr end,
        K2_GetActorLocation = function() bump("GetLoc") return { X = x, Y = y, Z = z } end,
        K2_GetActorRotation = function() bump("GetRot") return { Pitch = 0, Yaw = 0, Roll = 0 } end,
        GetActorScale3D     = function() bump("GetScale") return { X = s, Y = s, Z = s } end,
        GetClass            = function() return cls end,
        IsValid             = function() return a.__alive end,
        OnRep_HasBeenGathered = function() bump("OnRep") end,
        -- The order of these against the flag is what section 20 checks.
        FlushNetDormancy    = function() bump("FlushNet") a.__flushSaw[#a.__flushSaw + 1] = a.bHasBeenGathered end,
        ForceNetUpdate      = function() bump("ForceNet") a.__forceSaw = a.bHasBeenGathered end,
        __flushSaw = {},
        K2_DestroyActor     = function() a.__alive = false bump("Destroy") end,
    }
    return a
end

local function addNode(...) local a = makeActor(...) world.nodes[#world.nodes + 1] = a return a end

local function removeNode(target)
    for i, a in ipairs(world.nodes) do
        if a == target then table.remove(world.nodes, i) return end
    end
end

--------------------------------------------------------------------------------
-- UE4SS globals
--------------------------------------------------------------------------------
FindAllOf = function(cls)
    bump("FindAllOf")
    local out = {}
    if cls == "UWEWorldPopResourceBaseActor" then
        for _, a in ipairs(world.nodes) do
            if a.__alive then out[#out + 1] = a end
        end
    elseif cls == "UWEPlaceableProxy" then          -- section 25
        for _, a in ipairs(world.proxies or {}) do out[#out + 1] = a end
    elseif cls == "BP_CollectorCurio_C" then
        for _, a in ipairs(world.curios or {}) do
            if a.__alive then out[#out + 1] = a end
        end
    end
    return out
end

-- Section 25: the game's placeable proxies, Collector Curios and the dynamic items manager,
-- shaped like what was seen in game on 2026-12-08.
local function makeCurio(x, y, z)
    nextAddr = nextAddr + 8
    local c
    c = { __alive = true, __addr = nextAddr,
          K2_GetActorLocation = function() return { X = x, Y = y, Z = z } end,
          IsValid = function() return c.__alive end,
          GetAddress = function() return c.__addr end,
          K2_DestroyActor = function() c.__alive = false end }
    return c
end
local CURIO_PATH = "/Game/Blueprints/Resources/MegaResources/BP_CollectorCurio.BP_CollectorCurio_C"
local function makeProxy(x, y, z, guid, armed, path)
    nextAddr = nextAddr + 8
    return { Guid = guid, bShouldSpawnActorOnBeginPlay = armed, ActorClass = { path = path or CURIO_PATH },
             __addr = nextAddr,
             GetAddress = function(self) return self.__addr end,
             K2_GetActorLocation = function() return { X = x, Y = y, Z = z } end,
             K2_GetActorRotation = function() return { Pitch = 0, Yaw = 90, Roll = 0 } end }
end
local function gkey(g) return string.format("%d,%d,%d,%d", g.A, g.B, g.C, g.D) end
local function makeManager()
    return {
        IsValid = function() return true end,
        DynamicItemsSave = { DynamicItems = { Contains = function(_, g) return world.dynSave[gkey(g)] == true end } },
        ActiveActorsByID = { Contains = function(_, g) return world.dynActive[gkey(g)] == true end },
        SpawnActorAndRegisterWithGuid = function(_, cls, xf, g)
            bump("CurioSpawn")
            world.lastCurioSpawn = { cls = cls, xf = xf, g = g }
            local c = makeCurio(xf.loc.X, xf.loc.Y, xf.loc.Z)
            c.__guid = gkey(g)
            world.curios[#world.curios + 1] = c
            world.dynSave[gkey(g)], world.dynActive[gkey(g)] = true, true
            return c
        end,
    }
end

-- The game's own record of resource spots (UWEWorldPopSubsystem.ResourceInstanceGatherStates),
-- only when a test sets world.gatherStates = { ["A,B,C,D"] = 0/1, ... }.
local function ridKey(g) return string.format("%d,%d,%d,%d", g.A, g.B, g.C, g.D) end
local function makeSubsystem()
    return {
        ResourceInstanceGatherStates = {
            ForEach = function(_, fn)
                bump("GatherForEach")
                for k, _ in pairs(world.gatherStates) do
                    local a, b, c, d = k:match("(-?%d+),(-?%d+),(-?%d+),(-?%d+)")
                    local key = { get = function() return { A = tonumber(a), B = tonumber(b), C = tonumber(c), D = tonumber(d) } end }
                    local val = { get = function() return world.gatherStates[k] end,
                                  set = function(_, v) world.gatherStates[k] = v end }
                    if fn(key, val) == true then return end
                end
            end,
            -- UE4SS 4.0.0 (measured in game 2026-12-08): a Lua table works as the FGuid key,
            -- Contains answers true/false, Find hands back the value as a param with
            -- get/set, and Find on a missing key throws "Map key not found".
            Contains = function(_, g)
                bump("GatherLookup")
                return world.gatherStates[ridKey(g)] ~= nil
            end,
            Find = function(_, g)
                bump("GatherLookup")
                local k = ridKey(g)
                if world.gatherStates[k] == nil then error("Map key not found.") end
                return { get = function() return world.gatherStates[k] end,
                         set = function(_, v) world.gatherStates[k] = v end }
            end,
        },
    }
end

FindFirstOf = function(cls)
    if cls == "UWEWorldPopSubsystem" then
        return world.gatherStates and makeSubsystem() or nil
    end
    if cls == "UWEDynamicItemsManager" then
        return world.dynSave and makeManager() or nil
    end
    if cls ~= "PlayerController" then return nil end
    return { Pawn = { K2_GetActorLocation = function() return world.player end } }
end

StaticFindObject = function(path)
    bump("StaticFindObject")
    -- The icon fix looks up one item data asset (section 23).
    if world.iconItem and path == world.iconItem.__path then return world.iconItem end
    if path:find("ItemType", 1, true) then return nil end
    if path:find("CollectorCurio", 1, true) then
        return { __class = true, __path = path, IsValid = function() return true end }
    end
    return { __class = true, __path = path }
end

local spawned = {}
package.loaded["UEHelpers"] = {
    GetGameplayStatics = function()
        return {
            BeginDeferredActorSpawnFromClass = function(_, _, cls, xform)
                bump("BeginSpawn")
                if world.spawnInvalid then
                    -- What UE4SS hands back when the engine refuses the spawn: an object,
                    -- not nil, but invalid with address 0 (seen in the 2026-11-04 trace).
                    return { IsValid = function() return false end,
                             GetAddress = function() return 0 end }
                end
                -- A real mock actor, like the engine's: it has its own address, and
                -- FinishSpawningActor puts it in the world. world.recycleAddr makes it
                -- reuse an old actor's address, as the engine does.
                local path = cls and cls.__path
                local name = path and path:match("/Game/Res/([^%.]+)%.") or "BP_Unknown"
                local l, scl = xform.loc, xform.scl
                local a = makeActor(name, l.X, l.Y, l.Z, false, scl and scl.X)
                if world.recycleAddr then a.__addr, world.recycleAddr = world.recycleAddr, nil end
                a.__cls, a.__xform = cls, xform
                return a
            end,
            FinishSpawningActor = function(_, a)
                bump("FinishSpawn")
                spawned[#spawned + 1] = a
                -- Like a Tar Graphene Deposit (seen 2026-12-08): it reads the game's record
                -- while it finishes spawning and comes out a husk if its spot is marked mined.
                if world.depositReadsRecord and world.gatherStates and a.ResourceId then
                    if world.gatherStates[ridKey(a.ResourceId)] == 1 then a.bHasBeenGathered = true end
                end
                -- Like the game: the replacement now stands in the world, so the next
                -- scan sees the spot occupied instead of empty.
                world.nodes[#world.nodes + 1] = a
            end,
        }
    end,
    GetKismetMathLibrary = function()
        return { MakeTransform = function(_, loc, rot, scl) return { loc = loc, rot = rot, scl = scl } end }
    end,
    GetWorldContextObject = function() return { __wco = true } end,
    GetKismetSystemLibrary = function()
        return {
            IsServer = function() bump("IsServer") return not world.netClient end,
            -- Soft pointers for the icon fix (section 23): a ref is { path = "..." }.
            Conv_SoftObjectReferenceToString = function(_, ref)
                return { ToString = function() return ref and ref.path or "" end }
            end,
            Conv_SoftClassReferenceToString = function(_, ref)
                if world.convFail then error("soft class read failed") end
                return { ToString = function() return ref and ref.path or "" end }
            end,
            MakeSoftObjectPath = function(_, p) return { p = p } end,
            Conv_SoftObjPathToSoftObjRef = function(_, sp) return { path = sp.p } end,
        }
    end,
    -- Every pawn in the game: the local player first, then anyone else.
    GetAllPlayers = function()
        local pawns = { { K2_GetActorLocation = function() return world.player end } }
        for _, o in ipairs(world.others) do
            local pos = o
            pawns[#pawns + 1] = { K2_GetActorLocation = function() return pos end }
        end
        return pawns
    end,
}

package.loaded["lang"] = {
    code = "en",
    s    = function(k) return tostring(k) end,
    res  = function(k, w) return tostring(k) .. "." .. tostring(w) end,
}

-- The mod's own output is captured rather than printed, so test results stay readable.
-- Test output has to go through the real print, which the override below would swallow.
local realprint = print
local logs = {}
print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
    logs[#logs + 1] = table.concat(parts, " ")
end

-- Synchronous asset load: only the paths a test lists in world.assets exist.
LoadAsset = function(path)
    bump("LoadAsset")
    if world.assets and world.assets[path] then return { IsValid = function() return true end } end
    return nil
end

local TICK
LoopAsync           = function(_, fn) TICK = fn end
ExecuteInGameThread = function(fn) fn() end

--------------------------------------------------------------------------------
-- Load the real mod
--------------------------------------------------------------------------------
dofile(SCRIPTS .. "/main.lua")
assert(TICK, "main.lua never registered a LoopAsync callback")

local function tick(n)
    for _ = 1, (n or 1) do TICK() end
end

-- Drain what the mod is holding between sections, so one test's leftovers cannot show up
-- as another test's spawn. The mod keeps respawned spots in `watched` and re-queues any
-- that sit empty while the player is next to them, which is correct behaviour and exactly
-- what leaks across tests. Moving the player out of range is what drops those entries;
-- jumping the clock first lets anything already queued fire and retire.
--
-- Since 2.1.1 a due respawn waits until a player is back next to the spot, so walking
-- away no longer drains the queue. Each round therefore comes back to the origin long
-- enough for everything queued there to fire (spawn budget is 3 a scan), then leaves
-- again so the freshly respawned spots drop out of `watched`.
local function quiesce()
    world.nodes  = {}
    for _ = 1, 3 do
        world.player = { X = 5e8, Y = 5e8, Z = 5e8 }
        CLOCK.t = CLOCK.t + 100000
        tick(5)
        world.player = { X = 0, Y = 0, Z = 0 }
        tick(8)
    end
    world.player = { X = 5e8, Y = 5e8, Z = 5e8 }
    world.nodes  = {}            -- drop the replacements the drain just spawned
    tick(5)
    world.player = { X = 0, Y = 0, Z = 0 }
    tick(1)
    reset()
end

--------------------------------------------------------------------------------
-- Test scaffolding
--------------------------------------------------------------------------------
local failures, passes = 0, 0
local function check(name, ok, detail)
    if ok then
        passes = passes + 1
        realprint(string.format("  PASS  %s", name))
    else
        failures = failures + 1
        realprint(string.format("  FAIL  %s   (%s)", name, tostring(detail)))
    end
end

local function section(t) realprint("") realprint("== " .. t .. " ==") end

--------------------------------------------------------------------------------
-- 1. Behaviour: a harvested deposit comes back
--------------------------------------------------------------------------------
section("1. harvest -> cooldown -> respawn")

world.nodes = {}
world.player = { X = 0, Y = 0, Z = 0 }
local node = addNode("BP_ResourceDeposit_Titanium", 1000, 0, 0, false)

tick()                                   -- sees the node standing
check("node seen while standing", got("GetRot") > 0, "no rotation read, node was not recorded")

removeNode(node)                         -- the player mines it: actor is destroyed
reset()
tick()                                   -- notices the spot is empty -> queues it
check("no spawn before the cooldown", got("BeginSpawn") == 0, got("BeginSpawn"))

CLOCK.t = CLOCK.t + 301                  -- default RespawnSeconds is 300
reset()
tick()
check("spawns a replacement once due", got("BeginSpawn") == 1, got("BeginSpawn"))
check("finishes the deferred spawn",    got("FinishSpawn") == 1, got("FinishSpawn"))

reset()
tick()
check("does not spawn again on the next scan", got("BeginSpawn") == 0, got("BeginSpawn"))

--------------------------------------------------------------------------------
-- 2. The optimisation: distant nodes must stay cheap
--------------------------------------------------------------------------------
section("2. cost of distant nodes")

quiesce()
local FAR = 600
for i = 1, FAR do addNode("BP_ResourceDeposit_Titanium", 1000000 + i, 0, 0, false) end

tick(3)                                  -- cold: coldBudget is 250/scan, so 3 scans cache all

reset()
tick()
check("no location reads once cached", got("GetLoc") == 0, got("GetLoc") .. " reads")
check("no rotation reads for distant nodes", got("GetRot") == 0, got("GetRot") .. " reads")
check("no scale reads for distant nodes", got("GetScale") == 0, got("GetScale") .. " reads")
check("one address lookup per node", got("GetAddress") == FAR, got("GetAddress") .. " vs " .. FAR)
check("one FindAllOf per scan", got("FindAllOf") == 1, got("FindAllOf"))

--------------------------------------------------------------------------------
-- 3. Settings are not re-read from disk on every scan
--------------------------------------------------------------------------------
section("3. settings file reads")

local before = opensOf("saved/ResourceRespawn.lua")
tick(8)                                  -- 8 scans, clock is not advanced -> inside the TTL
local after = opensOf("saved/ResourceRespawn.lua")
check("settings file not read every scan", (after - before) <= 1,
      string.format("%d reads over 8 scans", after - before))

--------------------------------------------------------------------------------
-- 4. Long run stays healthy (exercises the locCache pruner)
--------------------------------------------------------------------------------
section("4. long run + cache pruning")

quiesce()
for i = 1, 400 do addNode("BP_ResourceDeposit_Titanium", 2000000 + i, 0, 0, false) end
tick(5)

world.nodes = {}                         -- the whole area streams out
collectgarbage() collectgarbage()
local memBefore = collectgarbage("count")

tick(140)                                -- past PRUNE_EVERY (60) and PRUNE_STALE (60)

collectgarbage() collectgarbage()
local memAfter = collectgarbage("count")
check("cache memory released after actors vanish", memAfter < memBefore,
      string.format("%.0f KB -> %.0f KB", memBefore, memAfter))

-- And the mod still works afterwards.
world.nodes = {}
world.player = { X = 0, Y = 0, Z = 0 }
local n2 = addNode("BP_ResourceDeposit_Copper", 1200, 0, 0, false)
tick()
removeNode(n2)
tick()
CLOCK.t = CLOCK.t + 301
reset()
tick()
check("still respawns after a long session", got("BeginSpawn") == 1, got("BeginSpawn"))

--------------------------------------------------------------------------------
-- 5. The scan interval scales with the configured respawn time
--------------------------------------------------------------------------------
section("5. scan interval scales with respawn time")

quiesce()

local SAVED_PATH = "./ue4ss/Mods/SN2ModSettings/saved/ResourceRespawn.lua"
local function writeSaved(seconds)
    local f = assert(realopen(SAVED_PATH, "w"))
    f:write(string.format(
        "return { Enabled = true, RespawnSeconds = %d, Titanium = true }\n", seconds))
    f:close()
end

-- A short timer means the player wants a responsive respawn, so every wake must scan.
writeSaved(15)
CLOCK.t = CLOCK.t + 60      -- past the settings TTL, so the new value is picked up
tick(1)
reset()
tick(8)
check("short respawn time scans on every wake", got("FindAllOf") == 8, got("FindAllOf"))

-- A five-minute timer does not need a five-second scan, and the scan is what costs.
writeSaved(300)
CLOCK.t = CLOCK.t + 60
tick(1)
reset()
tick(8)
local scans = got("FindAllOf")
check("long respawn time scans less often", scans > 0 and scans <= 3,
      scans .. " scans per 8 wakes")

--------------------------------------------------------------------------------
-- 6. A batch coming due at once is spread over scans, and none of it is dropped
--------------------------------------------------------------------------------
section("6. respawn batches are spread out")

writeSaved(15)          -- one scan per wake again for the rest of the run
quiesce()

local batch = {}
for i = 1, 10 do
    batch[i] = addNode("BP_ResourceDeposit_Titanium", 1000 + i * 200, 0, 0, false)
end
tick()                                    -- all ten seen standing
for _, a in ipairs(batch) do removeNode(a) end
tick()                                    -- all ten detected as harvested and queued

CLOCK.t = CLOCK.t + 60                    -- every one of them comes due at the same moment
reset()
tick()
local first = got("BeginSpawn")
check("one scan does not spawn the whole batch", first > 0 and first <= 3,
      first .. " spawned in a single scan")

tick(4)
check("nothing queued is dropped", got("BeginSpawn") >= 10,
      got("BeginSpawn") .. " of 10 after 5 scans")

--------------------------------------------------------------------------------
-- 7. Troilite: the Mineralized Clinker respawns
--------------------------------------------------------------------------------
-- Its real class (catalog probe, 2026-07-26) is BP_ResourceDeposit_DeepRoot-
-- ResonatableResource_C - a normal world-pop resource. This pins the substring
-- match so a rename in RESOURCES silently dropping it fails a test.
section("7. Mineralized Clinker (Troilite) respawns")

quiesce()
local clinker = addNode("BP_ResourceDeposit_DeepRootResonatableResource", 1500, 0, 0, false)
tick()                                    -- seen standing
removeNode(clinker)                       -- blasted with the Resonator
tick()                                    -- absence noticed -> queued
CLOCK.t = CLOCK.t + 61                    -- past the 15s test cooldown
reset()
tick()
check("clinker spot spawns a replacement", got("BeginSpawn") == 1, got("BeginSpawn"))

--------------------------------------------------------------------------------
-- 8. The replacement keeps the original node's scale
--------------------------------------------------------------------------------
-- The game places some formations scaled up (the Mineralized Clinker in the wild is
-- larger than the blueprint's 1.0). Spawning at 1.0 shrank them; the transform must
-- carry the recorded scale through snapshot -> pending -> spawn.
section("8. respawn keeps the original scale")

quiesce()
local big = addNode("BP_ResourceDeposit_DeepRootResonatableResource", 1000, 0, 0, false, 2.5)
tick()                                    -- seen standing (scale recorded)
removeNode(big)                           -- blasted
tick()                                    -- queued
CLOCK.t = CLOCK.t + 61
reset()
tick()                                    -- respawns
check("spawned one replacement", got("BeginSpawn") == 1, got("BeginSpawn"))
local last = spawned[#spawned]
local scl = last and last.__xform and last.__xform.scl or nil
check("replacement carries the 2.5 scale",
      scl ~= nil and math.abs((scl.X or 0) - 2.5) < 0.001
      and math.abs((scl.Z or 0) - 2.5) < 0.001,
      scl and string.format("scale=(%s,%s,%s)", tostring(scl.X), tostring(scl.Y), tostring(scl.Z))
          or "no scale captured")

--------------------------------------------------------------------------------
-- 9. Refill on load (Fe1eNinamu24's request)
--------------------------------------------------------------------------------
-- On save load the game recreates previously-harvested nodes already flagged
-- (bHasBeenGathered=true). A flagged node at a spot the mod never saw intact was
-- harvested in an earlier session (or pre-mod): it gets a ~15s grace instead of the
-- full timer. A node harvested in front of the mod must still wait the full timer.
section("9. refill on load")

-- One spawn per distinct X coordinate, so the checks are immune to other spots
-- re-queueing in the background.
local function spawnsAt(x)
    local n = 0
    for _, sp in ipairs(spawned) do
        if sp.__xform and sp.__xform.loc and sp.__xform.loc.X == x then n = n + 1 end
    end
    return n
end

writeSaved(120)              -- long timer makes the grace visible; scans every 2nd wake
quiesce()
CLOCK.t = CLOCK.t + 60       -- past the settings TTL
tick(2)

-- The load case: the node appears already flagged, never seen intact.
-- Coordinates in this section are unique across the whole file: spawnsAt() counts the
-- accumulated spawn list, so reusing an earlier section's X would double-count.
addNode("BP_ResourceDeposit_Titanium", 13600, 0, 0, true)
tick(2)                      -- flagged at an unwatched spot -> queued with the grace
CLOCK.t = CLOCK.t + 16       -- grace is 15s, full timer would be 120s
tick(2)
check("pre-session harvest refills after the grace", spawnsAt(13600) == 1,
      spawnsAt(13600) .. " spawns at the spot")

-- The live case: seen standing first, then harvested in front of the mod.
local live = addNode("BP_ResourceDeposit_Titanium", 14000, 0, 0, false)
tick(2)                      -- standing -> snapshotted and watched
live.bHasBeenGathered = true -- harvested live (husk stays, flagged)
tick(2)                      -- queued with the FULL timer
CLOCK.t = CLOCK.t + 16
tick(2)
check("live harvest does NOT use the grace", spawnsAt(14000) == 0,
      spawnsAt(14000) .. " spawns too early")
CLOCK.t = CLOCK.t + 121
tick(2)
check("live harvest respawns after the full timer", spawnsAt(14000) == 1,
      spawnsAt(14000) .. " spawns at the spot")

-- The toggle: RefillOnLoad=false means even a never-seen flagged spot waits in full.
local f9 = assert(realopen(SAVED_PATH, "w"))
f9:write("return { Enabled = true, RespawnSeconds = 120, Titanium = true, RefillOnLoad = false }\n")
f9:close()
CLOCK.t = CLOCK.t + 60       -- settings TTL
tick(2)
addNode("BP_ResourceDeposit_Titanium", 14400, 0, 0, true)
tick(2)
CLOCK.t = CLOCK.t + 16
tick(2)
check("toggle off disables the grace", spawnsAt(14400) == 0,
      spawnsAt(14400) .. " spawns despite the toggle")

--------------------------------------------------------------------------------
-- 10. Co-op client stands aside (Fe1eNinamu24's duplicate-node report)
--------------------------------------------------------------------------------
-- A node a client spawns exists only on that client and cannot be mined, so a client
-- must never spawn, un-flag or destroy anything. The host's copy does the work.
section("10. co-op client never respawns")

writeSaved(15)
quiesce()
CLOCK.t = CLOCK.t + 60          -- settings TTL
tick(1)

local c1 = addNode("BP_ResourceDeposit_Titanium", 4100, 0, 0, false)
tick()                          -- seen standing while still the host / solo
world.netClient = true          -- now a client in someone else's game
reset()
removeNode(c1)                  -- harvested (or dropped out of replication relevance)
tick()
CLOCK.t = CLOCK.t + 61
tick(3)
check("client spawns nothing", got("BeginSpawn") == 0, got("BeginSpawn"))
check("client does not even scan", got("FindAllOf") == 0, got("FindAllOf") .. " scans")

addNode("BP_ResourceDeposit_Titanium", 4300, 0, 0, true)   -- husk handed back on join
reset()
tick()
CLOCK.t = CLOCK.t + 61
tick(3)
check("client does not refill husks either", got("BeginSpawn") == 0 and got("OnRep") == 0,
      got("BeginSpawn") .. " spawns, " .. got("OnRep") .. " OnRep")
check("client mode is logged once", (function()
    local n = 0
    for _, l in ipairs(logs) do if l:find("as a client", 1, true) then n = n + 1 end end
    return n == 1
end)(), "expected exactly one client-mode log line")

-- Back to solo: the spot that went dark while a client must not burst back as a free
-- node. The husk still sitting there is a genuine refill case and does come back.
world.netClient = false
world.nodes = {}
reset()
tick()
CLOCK.t = CLOCK.t + 61
tick(2)
check("no stale respawn after leaving co-op", spawnsAt(4100) == 0,
      spawnsAt(4100) .. " spawns at the old client-mode spot")

local c2 = addNode("BP_ResourceDeposit_Titanium", 4500, 0, 0, false)
tick()
removeNode(c2)
tick()
CLOCK.t = CLOCK.t + 61
tick()
check("host/solo respawns again afterwards", spawnsAt(4500) == 1,
      spawnsAt(4500) .. " spawns at the spot")

--------------------------------------------------------------------------------
-- 11. The host looks after spots near every player
--------------------------------------------------------------------------------
section("11. host covers a friend's spot far away")

quiesce()
world.player = { X = 0, Y = 0, Z = 0 }
world.others = { { X = 5000000, Y = 0, Z = 0 } }        -- a friend 50km away
local fr = addNode("BP_ResourceDeposit_Copper", 5000500, 0, 0, false)
tick()                          -- 5m from the friend, 50km from the host
removeNode(fr)                  -- the friend mines it
tick()
CLOCK.t = CLOCK.t + 61
tick()
check("spot next to a friend respawns", spawnsAt(5000500) == 1,
      spawnsAt(5000500) .. " spawns at the friend's spot")

world.others = {}               -- the friend logs off
local farAgain = addNode("BP_ResourceDeposit_Copper", 5001500, 0, 0, false)
tick()
removeNode(farAgain)
tick()
CLOCK.t = CLOCK.t + 61
tick()
check("with nobody there it is left alone", spawnsAt(5001500) == 0,
      spawnsAt(5001500) .. " spawns with no player in range")

--------------------------------------------------------------------------------
-- 12. config.lua layout (UE4SS Mod Manager can only edit top-level scalars)
--------------------------------------------------------------------------------
section("12. config.lua layout")

local cfgT = package.loaded["config"]
local RES = { "Titanium", "Copper", "Quartz", "Salt", "WaterSlug", "Lead", "Silver",
              "Sulfur", "Gold", "Lithium", "Atacamite", "Celestine", "ConduitCrystal",
              "CreatureEnamel", "TarGraphene", "AxumCulture", "Troilite", "RebarClump" }
local missing = {}
for _, k in ipairs(RES) do
    if type(cfgT[k]) ~= "boolean" then missing[#missing + 1] = k end
end
check("every resource toggle is a top-level boolean", #missing == 0, table.concat(missing, ","))
check("no nested Resources table any more", cfgT.Resources == nil, "Resources still present")
check("dev flags live in Dev", type(cfgT.Dev) == "table" and cfgT.Dev.Probe == false
      and cfgT.Dev.Verbose == false and cfgT.Dev.CheckIntervalMs == 5000, "Dev table wrong")
check("Dev values are lifted for the mod", cfgT.CheckIntervalMs == 5000 and cfgT.Probe == false,
      "CheckIntervalMs=" .. tostring(cfgT.CheckIntervalMs))

-- A player who updates but keeps their 2.1.0 config.lua still has the nested
-- `Resources = { Copper = false, ... }` table. It must still be obeyed. The saved menu
-- file here names Titanium only, so Copper falls through to config.lua.
quiesce()
cfgT.Copper, cfgT.Resources = nil, { Copper = false }
CLOCK.t = CLOCK.t + 60          -- settings TTL, so the change is read
tick(1)
local oldCu = addNode("BP_ResourceDeposit_Copper", 4700, 0, 0, false)
local oldTi = addNode("BP_ResourceDeposit_Titanium", 4900, 0, 0, false)
tick()
removeNode(oldCu) removeNode(oldTi)
tick()
CLOCK.t = CLOCK.t + 61
tick()
check("old Resources table still switches a resource off", spawnsAt(4700) == 0,
      spawnsAt(4700) .. " copper spawns")
check("old layout leaves the others on", spawnsAt(4900) == 1,
      spawnsAt(4900) .. " titanium spawns")
cfgT.Copper, cfgT.Resources = true, nil

--------------------------------------------------------------------------------
-- 13. Dev.Trace logs an actor's life by address (diagnostic for the Axum report)
--------------------------------------------------------------------------------
section("13. Dev.Trace")

quiesce()
local function logsMatching(pat)
    local n = 0
    for _, l in ipairs(logs) do if l:find(pat, 1, true) then n = n + 1 end end
    return n
end
local before13 = { seen = logsMatching("TRACE seen"), change = logsMatching("TRACE change"),
                   gone = logsMatching("TRACE gone") }
cfgT.Trace = "axum"
local cage = addNode("BP_AxumBioprintCulture_Cage", 5100, 0, 0, false)
addNode("BP_ResourceDeposit_Titanium", 5300, 0, 0, false)   -- not traced
tick()
check("trace logs the cage when first seen", logsMatching("TRACE seen") == before13.seen + 1,
      logsMatching("TRACE seen") - before13.seen)
cage.bHasBeenGathered = true                                 -- the culture is taken
tick()
check("trace logs the state change", logsMatching("TRACE change") == before13.change + 1,
      logsMatching("TRACE change") - before13.change)
removeNode(cage)
tick()
check("trace logs the cage going away", logsMatching("TRACE gone") == before13.gone + 1,
      logsMatching("TRACE gone") - before13.gone)
tick(2)
check("an unchanged world logs nothing more",
      logsMatching("TRACE seen") == before13.seen + 1 and logsMatching("TRACE change") == before13.change + 1,
      "extra trace lines")
cfgT.Trace = ""

--------------------------------------------------------------------------------
-- 14. Respawns wait for a player, and a refused spawn is retried (Axum report)
--------------------------------------------------------------------------------
-- The 2026-11-04 trace: harvest, swim off, the timer fires with nobody near, the engine
-- refuses the spawn (invalid object, address 0), the mod counted it as done and forgot
-- the spot. Back at the spot: nothing, forever. Fe1eNinamu24 saw it on the rare Axum.
section("14. respawn waits for a player; refused spawns are retried")

quiesce()
world.player = { X = 0, Y = 0, Z = 0 }
local ax = addNode("BP_AxumBioprintCulture_Cage", 3100, 0, 0, false)
tick()                                    -- seen standing
removeNode(ax)                            -- harvested (the cage is destroyed)
tick()                                    -- queued with the player right there
world.player = { X = 5e7, Y = 0, Z = 0 }  -- swims far away
CLOCK.t = CLOCK.t + 61                    -- timer runs out while away
tick(3)
check("nothing spawns while no player is near", spawnsAt(3100) == 0,
      spawnsAt(3100) .. " spawns with nobody there")
world.player = { X = 0, Y = 0, Z = 0 }    -- comes back
tick()
check("not on the first scan back (area still streaming)", spawnsAt(3100) == 0,
      spawnsAt(3100) .. " spawns on arrival")
tick()
check("respawns once the player has settled in range", spawnsAt(3100) == 1,
      spawnsAt(3100) .. " spawns after settling")

-- The engine refuses the spawn: retry, do not forget.
quiesce()
local ax2 = addNode("BP_AxumBioprintCulture_Cage", 3300, 0, 0, false)
tick()
removeNode(ax2)
tick()
CLOCK.t = CLOCK.t + 61
world.spawnInvalid = true
reset()
tick()
check("a refused spawn is attempted", got("BeginSpawn") == 1 and spawnsAt(3300) == 0,
      got("BeginSpawn") .. " attempts, " .. spawnsAt(3300) .. " finished")
world.spawnInvalid = false
tick()
check("no retry before the retry delay", spawnsAt(3300) == 0, spawnsAt(3300) .. " spawns")
CLOCK.t = CLOCK.t + 11
tick()
check("the spot is retried, not forgotten", spawnsAt(3300) == 1,
      spawnsAt(3300) .. " spawns after the retry")

--------------------------------------------------------------------------------
-- 15. A fresh node at a recycled address is not mistaken for a far-away one
--------------------------------------------------------------------------------
-- Positions are cached by actor address and trusted for up to a minute. The engine
-- reuses addresses, so a replacement could inherit a far-away actor's cached position,
-- look out of range, leave its spot "empty", and get a second node spawned on top. The
-- mod now seeds the cache with the position it spawned at.
section("15. recycled address + spawn trace")

quiesce()
cfgT.Trace = "axum"
local far15 = addNode("BP_ResourceDeposit_Titanium", 9000000, 0, 0, false)
local cage15 = addNode("BP_AxumBioprintCulture_Cage", 3500, 0, 0, false)
tick()                                     -- both cached; the cage is seen standing
removeNode(far15) removeNode(cage15)       -- far one streams out, cage harvested
tick()                                     -- cage spot queued
CLOCK.t = CLOCK.t + 16
world.recycleAddr = far15.__addr           -- the replacement reuses the far actor's address
local inList0 = logsMatching("is in the engine's list this scan")
tick()                                     -- spawns the replacement
tick()                                     -- must see it standing, not "far away"
check("trace confirms the spawned node is in the engine's list",
      logsMatching("is in the engine's list this scan") == inList0 + 1,
      logsMatching("is in the engine's list this scan") - inList0)
CLOCK.t = CLOCK.t + 16
tick(2)
check("no second node stacked on a recycled address", spawnsAt(3500) == 1,
      spawnsAt(3500) .. " spawns at the spot")

-- The other trace outcome: the engine removes the replacement before the next scan.
local cage15b = addNode("BP_AxumBioprintCulture_Cage", 3700, 0, 0, false)
tick()
removeNode(cage15b)
tick()
CLOCK.t = CLOCK.t + 16
local notIn0 = logsMatching("is NOT in the engine's list")
tick()                                     -- spawns
world.nodes[#world.nodes] = nil            -- the game deletes it straight away
tick()
check("trace reports a replacement the engine removed",
      logsMatching("is NOT in the engine's list") == notIn0 + 1,
      logsMatching("is NOT in the engine's list") - notIn0)
cfgT.Trace = ""

--------------------------------------------------------------------------------
-- 16. Switching a resource off is not a harvest
--------------------------------------------------------------------------------
-- Seen in the 2026-11-04 menu test: Titanium OFF made every standing Titanium node look
-- harvested and queued. Had it stayed off until they came due, each would have had a
-- second node spawned on top of it.
section("16. switching a resource off is not a harvest")

quiesce()
local ti16 = addNode("BP_ResourceDeposit_Titanium", 3900, 0, 0, false)
tick()                                    -- seen standing, in the snapshot
local function writeSavedRaw(body)
    local f = assert(realopen(SAVED_PATH, "w")) f:write(body) f:close()
end
writeSavedRaw("return { Enabled = true, RespawnSeconds = 15, Titanium = false }\n")
CLOCK.t = CLOCK.t + 60                    -- settings TTL: the OFF is picked up
tick(4)
CLOCK.t = CLOCK.t + 60
tick(4)
check("no node stacked on a standing node of a switched-off resource", spawnsAt(3900) == 0,
      spawnsAt(3900) .. " spawns while the node was still there")
check("the node itself is untouched", ti16.__alive == true, "node was destroyed")
writeSaved(15)                            -- back on (Titanium = true)
CLOCK.t = CLOCK.t + 60
tick(2)
removeNode(ti16)
tick()
CLOCK.t = CLOCK.t + 16
tick(2)
check("after switching it back on, a real harvest still respawns", spawnsAt(3900) == 1,
      spawnsAt(3900) .. " spawns")

--------------------------------------------------------------------------------
-- 17. A node that streams out is not a harvest
--------------------------------------------------------------------------------
-- 2026-11-05 in game: nodes dropped out of the engine's list while the player was still
-- inside 150m, just because the area streamed out, and were queued as "harvested". One
-- respawned while its original was still streamed out, a duplicate in waiting. A
-- vanish now counts only if the node was seen breaking first, or a player is within
-- harvest range (50m).
section("17. streaming out is not a harvest")

quiesce()
-- 102m away: inside the 150m scan range, outside the 50m harvest range.
local st17 = addNode("BP_ResourceDeposit_Celestine", 10200, 0, 0, false)
writeSaved(15)
CLOCK.t = CLOCK.t + 60
tick()                                    -- seen standing
removeNode(st17)                          -- streams out: no flags, just gone
tick()
CLOCK.t = CLOCK.t + 61
tick(3)
check("a node that streamed out is not respawned", spawnsAt(10200) == 0,
      spawnsAt(10200) .. " spawns for a node nobody harvested")
world.nodes[#world.nodes + 1] = st17      -- the original streams back in
tick(2)
check("so there is no duplicate when the original streams back", spawnsAt(10200) == 0,
      spawnsAt(10200) .. " spawns")

-- Same distance, but the node is seen breaking first: that is a harvest.
local h17 = addNode("BP_ResourceDeposit_Celestine", 10600, 0, 0, false)
tick()                                    -- seen standing
h17.bActorIsBeingDestroyed = true         -- harvested: lingers flagged for a while
h17.bHasBeenGathered = true
tick()                                    -- seen breaking -> queued
removeNode(h17)                           -- then the dying actor goes
tick()
CLOCK.t = CLOCK.t + 16
tick(2)
check("a node seen breaking still respawns, even 100m away", spawnsAt(10600) == 1,
      spawnsAt(10600) .. " spawns")

-- 2026-11-05 re-check in game: a husk handed back already gathered by a save load was
-- remembered as "seen breaking"; restored in place, then streamed out later, it was
-- counted as a harvest. Only a node seen standing first and then breaking counts.
local load17 = addNode("BP_ResourceDeposit_Celestine", 11000, 0, 0, true)  -- gathered on load
tick()                                    -- flagged husk (refill-on-load queues it)
CLOCK.t = CLOCK.t + 16
tick(2)                                   -- restored in place (no longer gathered)
local before17 = spawnsAt(11000)
tick()                                    -- seen standing intact
-- A deposit's husk is replaced by a fresh node rather than un-flagged; whichever stands
-- on the spot now is what streams out.
for _, a in ipairs(world.nodes) do
    if a.__alive and a.K2_GetActorLocation().X == 11000 then removeNode(a) break end
end                                       -- streams out, 110m away
tick()
CLOCK.t = CLOCK.t + 61
tick(3)
check("a load-restored husk that later streams out is not re-harvested",
      spawnsAt(11000) == before17, (spawnsAt(11000) - before17) .. " extra spawns")

--------------------------------------------------------------------------------
-- 18. Tar Trek: Tar Graphene and Rebar Clump have their own switches
--------------------------------------------------------------------------------
-- Tar Trek (0.2) added BP_ResourceDeposit_TarGraphene_C and BP_ResourceDeposit_AxumRebar_C.
-- 2.1.1 ignored the first and respawned the second under the Axum Bacterial Culture
-- switch, because its "axum" substring matched "AxumRebar" too.
section("18. Tar Graphene and Rebar Clump (Tar Trek)")

quiesce()
writeSaved(15)
CLOCK.t = CLOCK.t + 60
tick(2)
local tg18 = addNode("BP_ResourceDeposit_TarGraphene", 12000, 0, 0, false)
local rb18 = addNode("BP_ResourceDeposit_AxumRebar", 12200, 0, 0, false)
tick()                                    -- both seen standing
tg18.bHasBeenGathered = true
rb18.bHasBeenGathered = true
tick()                                    -- seen breaking -> queued
removeNode(tg18)
removeNode(rb18)
tick()
CLOCK.t = CLOCK.t + 16
tick(2)
check("a harvested Tar Graphene deposit respawns", spawnsAt(12000) == 1, spawnsAt(12000) .. " spawns")
check("a harvested Rebar Clump respawns", spawnsAt(12200) == 1, spawnsAt(12200) .. " spawns")

writeSavedRaw("return { Enabled = true, RespawnSeconds = 15, RebarClump = false }\n")
CLOCK.t = CLOCK.t + 60                    -- settings TTL: Rebar Clump OFF, Axum still ON
tick(2)
local rb18b = addNode("BP_ResourceDeposit_AxumRebar", 12400, 0, 0, false)
local ax18 = addNode("BP_AxumBioprintCulture_Cage", 12600, 0, 0, false)
tick()
rb18b.bHasBeenGathered = true
ax18.bHasBeenGathered = true
tick()
removeNode(rb18b)
removeNode(ax18)
tick()
CLOCK.t = CLOCK.t + 16
tick(2)
check("Rebar Clump OFF: it no longer respawns under the Axum switch", spawnsAt(12400) == 0,
      spawnsAt(12400) .. " spawns")
check("the Axum culture itself still respawns", spawnsAt(12600) == 1, spawnsAt(12600) .. " spawns")
writeSaved(15)
CLOCK.t = CLOCK.t + 60
tick(2)

-- The Tar Delta's "Troilite Deposit" is BP_ResourceDeposit_Troilite_C, not the
-- DeepRootResonatableResource class the Troilite switch matched until 2.2 (seen in game
-- 2026-12-05). Both belong to the one Troilite switch.
local tr18 = addNode("BP_ResourceDeposit_Troilite", 12800, 0, 0, false)
tick()
tr18.bHasBeenGathered = true
tick()
removeNode(tr18)
tick()
CLOCK.t = CLOCK.t + 16
tick(2)
check("a harvested Tar Delta Troilite Deposit respawns", spawnsAt(12800) == 1, spawnsAt(12800) .. " spawns")

-- Every other class seen on the 2026-12-05 Tar Delta tour must fall under a switch, and
-- the Clamthulu-only pearl must stay out.
local seen18 = {
    "BP_ResourceDeposit_TarGraphene_ScanFilterTagged", "BP_ResourceNode_TarGraphene",
    "BP_WorldPopSpawnedTarGrapheneLoose_Enlarged", "BP_WorldPopSpawnedLithiumLoose",
    "BP_WorldPopSpawnedAtacamiteLoose", "BP_WorldPopSpawnedSilverLoose",
    "BP_WorldPopSpawnedGoldLoose", "BP_WorldPopSpawnedSulfurLoose",
    "BP_WorldPopSpawnedCelestineLoose", "BP_WorldPopSpawnedSaltLoose",
}
local missed18 = {}
world.player = { X = 14000, Y = 0, Z = 0 }   -- every spot below is within 150m of this
tick(2)
for i, cn in ipairs(seen18) do
    local x = 13000 + i * 200
    local a = addNode(cn, x, 0, 0, false)
    local static = cn:find("ResourceDeposit", 1, true) or cn:find("ResourceNode", 1, true)
    tick()
    a.bHasBeenGathered = true             -- harvested
    tick()
    if static then removeNode(a) end      -- a deposit is destroyed, a loose piece stays as a husk
    tick()
    CLOCK.t = CLOCK.t + 16
    tick(2)
    local back
    if static then back = spawnsAt(x) >= 1 else back = (a.bHasBeenGathered == false) end
    if not back then missed18[#missed18 + 1] = cn end
end
check("every Tar Delta resource class seen in game is covered", #missed18 == 0, table.concat(missed18, ", "))
local pearl18 = addNode("BP_ResourceDeposit_LithiumPearl_ClamthuluOnly", 15400, 0, 0, false)
tick()
pearl18.bHasBeenGathered = true
tick()
removeNode(pearl18)
tick()
CLOCK.t = CLOCK.t + 16
tick(2)
world.player = { X = 0, Y = 0, Z = 0 }
check("the Clamthulu-only Lithium Pearl is still left alone", spawnsAt(15400) == 0, spawnsAt(15400) .. " spawns")

-- 2.2.2: the Great Jaw's pearls have their own switch, OFF unless the player turns it on.
do
    local f = assert(realopen("./ue4ss/Mods/SN2ModSettings/registrations/ResourceRespawn.lua", "r"))
    local reg = f:read("a") f:close()
    local line = reg:match('[^\n]*key="GreatJawLithium"[^\n]*') or ""
    check("the menu lists Great Jaw Lithium, off by default",
          line:find("default=false", 1, true) ~= nil, line ~= "" and line or "not in the menu")
    local tline = reg:match('[^\n]*key="Titanium"[^\n]*') or ""
    check("other resources still default to on", tline:find("default=true", 1, true) ~= nil, tline)
end
writeSavedRaw("return { Enabled = true, RespawnSeconds = 15, GreatJawLithium = true }\n")
CLOCK.t = CLOCK.t + 60
world.player = { X = 15600, Y = 0, Z = 0 }
tick(2)
local pearl18b = addNode("BP_ResourceDeposit_LithiumPearl_ClamthuluOnly", 15800, 0, 0, false)
tick()
pearl18b.bHasBeenGathered = true
tick()
removeNode(pearl18b)
tick()
CLOCK.t = CLOCK.t + 16
tick(2)
check("switched on: a mined Great Jaw pearl comes back", spawnsAt(15800) == 1, spawnsAt(15800) .. " spawns")
local li18 = addNode("BP_ResourceDeposit_Lithium_Medium", 16000, 0, 0, false)
tick()
li18.bHasBeenGathered = true
tick()
removeNode(li18)
tick()
CLOCK.t = CLOCK.t + 16
tick(2)
check("ordinary Lithium still respawns under its own switch", spawnsAt(16000) == 1, spawnsAt(16000) .. " spawns")
world.player = { X = 0, Y = 0, Z = 0 }
writeSaved(15)
CLOCK.t = CLOCK.t + 60
tick(2)

--------------------------------------------------------------------------------
-- 19. Two nodes of one class inside the same 1m cell are two spots
--------------------------------------------------------------------------------
-- Found by Bon with a real Resonator on 2026-12-05: two Tar Graphene Deposits 0.93m apart
-- (the coordinates below are the real ones) were broken in one blast and only one came
-- back. Up to 2.2.0 the spot key was the 1m cell, so the pair shared every table entry.
section("19. twins: two same-class nodes in one 1m cell")

local TW = "BP_ResourceDeposit_TarGraphene_ScanFilterTagged"
local AX, BX = -288114, -288174            -- both floor to cell -2882
local function twinWorld()
    quiesce()
    world.nodes  = {}
    world.player = { X = -288150, Y = 348250, Z = -43320 }
    local A = addNode(TW, AX, 348220, -43316, false)
    local B = addNode(TW, BX, 348290, -43326, false)
    tick(3)
    return A, B
end
local function after(fn)                   -- spawns at A and at B caused by fn()
    local a0, b0 = spawnsAt(AX), spawnsAt(BX)
    fn()
    return spawnsAt(AX) - a0, spawnsAt(BX) - b0
end

local A19, B19 = twinWorld()
local a19, b19 = after(function()
    removeNode(A19) removeNode(B19)        -- one blast breaks both
    tick(2)
    CLOCK.t = CLOCK.t + 400
    tick(8)
end)
check("both broken in one blast: both come back, one each",
      a19 == 1 and b19 == 1, string.format("spawns at A=%d, at B=%d", a19, b19))
a19, b19 = after(function() CLOCK.t = CLOCK.t + 400 tick(8) end)
check("and nothing is stacked on them afterwards",
      a19 == 0 and b19 == 0, string.format("extra spawns at A=%d, at B=%d", a19, b19))

A19, B19 = twinWorld()
a19, b19 = after(function()
    removeNode(A19)                        -- B keeps standing
    tick(2)
    CLOCK.t = CLOCK.t + 400
    tick(8)
end)
check("only A broken while B stands: A comes back, B is left alone",
      a19 == 1 and b19 == 0, string.format("spawns at A=%d, at B=%d", a19, b19))

A19, B19 = twinWorld()
a19, b19 = after(function()
    removeNode(B19)                        -- the other way round
    tick(2)
    CLOCK.t = CLOCK.t + 400
    tick(8)
end)
check("only B broken while A stands: B comes back, A is left alone",
      a19 == 0 and b19 == 1, string.format("spawns at A=%d, at B=%d", a19, b19))

-- The key of a twin must not depend on the order the engine lists the actors in, nor on
-- the cell having been forgotten in between (the pruner drops cells nobody has been near).
A19, B19 = twinWorld()
world.player = { X = 5e8, Y = 5e8, Z = 5e8 }   -- away for a long time: cells are pruned
for _ = 1, 3 do CLOCK.t = CLOCK.t + 100000 tick(70) end
world.nodes  = { B19, A19 }                    -- listed the other way round on return
world.player = { X = -288150, Y = 348250, Z = -43320 }
tick(3)
a19, b19 = after(function()
    removeNode(A19)
    tick(2)
    CLOCK.t = CLOCK.t + 400
    tick(8)
end)
check("after a long absence and a reversed actor order: A still comes back at A",
      a19 == 1 and b19 == 0, string.format("spawns at A=%d, at B=%d", a19, b19))

-- A respawn still queued must keep its key through a long absence. If the cell were
-- forgotten, the surviving twin would be learned as the first spot, take the queued key
-- and read as "a node is already there": the broken one would never come back.
A19, B19 = twinWorld()
a19, b19 = after(function()
    removeNode(A19)
    tick(2)                                    -- A is queued
    world.player = { X = 5e8, Y = 5e8, Z = 5e8 }
    for _ = 1, 3 do CLOCK.t = CLOCK.t + 100000 tick(70) end
    world.player = { X = -288150, Y = 348250, Z = -43320 }
    tick(8)
end)
check("a queued twin survives a long absence: A comes back, B is left alone",
      a19 == 1 and b19 == 0, string.format("spawns at A=%d, at B=%d", a19, b19))

-- "Seen breaking" is remembered per spot too. From 100m away that is the only thing that
-- makes a vanished node count as harvested, so the second twin needs its own entry.
quiesce()
world.nodes  = {}
world.player = { X = -288150 + 10000, Y = 348250, Z = -43320 }   -- 100m off
A19 = addNode(TW, AX, 348220, -43316, false)
B19 = addNode(TW, BX, 348290, -43326, false)
tick(3)
a19, b19 = after(function()
    B19.bActorIsBeingDestroyed = true          -- the second twin is harvested by someone
    B19.bHasBeenGathered = true
    tick()                                     -- seen breaking
    removeNode(B19)
    tick()
    CLOCK.t = CLOCK.t + 400
    tick(8)
end)
check("the second twin seen breaking from 100m away: it comes back, the first is left alone",
      a19 == 0 and b19 == 1, string.format("spawns at A=%d, at B=%d", a19, b19))

-- Loose pickups are restored in place, one husk per key: the pair must not share one.
quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
local q1 = addNode("BP_WorldPopSpawnedQuartz", 1010, 20, 0, false)
local q2 = addNode("BP_WorldPopSpawnedQuartz", 1070, 60, 0, false)
tick(3)
q1.bHasBeenGathered = true
q2.bHasBeenGathered = true
tick(2)
CLOCK.t = CLOCK.t + 400
tick(8)
check("two loose pickups in one cell, both picked up: both are restored",
      q1.bHasBeenGathered == false and q2.bHasBeenGathered == false,
      string.format("still gathered: q1=%s q2=%s", tostring(q1.bHasBeenGathered), tostring(q2.bHasBeenGathered)))

q1.bHasBeenGathered = true                     -- only one of the pair this time
tick(2)
CLOCK.t = CLOCK.t + 400
tick(8)
check("one loose pickup of a pair picked up: it is restored although its twin is there",
      q1.bHasBeenGathered == false, "q1 still gathered")

-- A husk and the replacement spawned on it share one position, so they must still share
-- one key: the old "do not stack a second node on the spot" behaviour.
quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
local h19 = addNode("BP_ResourceDeposit_Titanium", 1500, 0, 0, false)
tick(2)
local h19b = addNode("BP_ResourceDeposit_Titanium", 1500, 0, 0, true)   -- husk on the same spot
local hx0 = spawnsAt(1500)
tick(2)
CLOCK.t = CLOCK.t + 400
tick(8)
check("a husk under a standing node at the same position is not a second spot",
      spawnsAt(1500) - hx0 == 0, (spawnsAt(1500) - hx0) .. " spawns")

--------------------------------------------------------------------------------
-- 20. A pickup restored in place is pushed to the other players (co-op)
--------------------------------------------------------------------------------
-- Fe1eNinamu24, 2026-12-05/06: small pieces picked up by a friend came back on the host's
-- screen but not on the friend's. The flag is written through reflection, so the mod now
-- wakes the actor for the network around the change. Only the calls and their order can
-- be checked here; whether a client then sees the piece needs two machines.
section("20. co-op: a restored pickup is sent to the other players")

quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
local n20 = addNode("BP_WorldPopSpawnedTitanium", 900, 0, 0, false)
tick(2)
n20.bHasBeenGathered = true
tick(2)
reset()
n20.__flushSaw = {}
CLOCK.t = CLOCK.t + 400
tick(4)
check("the pickup is restored", n20.bHasBeenGathered == false, "still gathered")
check("the actor is woken for the network before AND after the flag changes",
      #n20.__flushSaw == 2 and n20.__flushSaw[1] == true and n20.__flushSaw[2] == false,
      string.format("%d flushes, flag seen: %s / %s", #n20.__flushSaw,
          tostring(n20.__flushSaw[1]), tostring(n20.__flushSaw[2])))
check("a send is forced once, after the flag is cleared",
      got("ForceNet") == 1 and n20.__forceSaw == false,
      got("ForceNet") .. " calls, flag seen: " .. tostring(n20.__forceSaw))

reset()
tick(6)
check("an intact pickup is left alone on later scans",
      got("FlushNet") == 0 and got("ForceNet") == 0,
      got("FlushNet") .. " flushes, " .. got("ForceNet") .. " forced sends")

-- An actor without those two functions (another game build) must still be restored.
local m20 = addNode("BP_WorldPopSpawnedCopper", 950, 300, 0, false)
m20.FlushNetDormancy = nil
m20.ForceNetUpdate   = nil
tick(2)
m20.bHasBeenGathered = true
tick(2)
CLOCK.t = CLOCK.t + 400
tick(4)
check("a pickup without the network calls is still restored",
      m20.bHasBeenGathered == false, "still gathered")

-- A deposit is a new actor, which the engine sends by itself: no extra calls for it.
quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
local d20 = addNode("BP_ResourceDeposit_Copper", 1300, 0, 0, false)
tick(2)
removeNode(d20)
tick(2)
reset()
CLOCK.t = CLOCK.t + 400
tick(4)
check("a respawned deposit does not use them",
      got("BeginSpawn") == 1 and got("FlushNet") == 0 and got("ForceNet") == 0,
      got("BeginSpawn") .. " spawns, " .. got("FlushNet") .. " flushes")

--------------------------------------------------------------------------------
-- 21. The game puts its own node back after ours: ours goes
--------------------------------------------------------------------------------
-- Seen in game 2026-12-08 (2.2.1, Tar Graphene node at WetPits): break a node, swim
-- 600m away, come back. The mod respawned it two scans after the return, then the game's
-- PCG re-created its own node on the same spot a moment later: two nodes stacked.
section("21. the game re-creates a node on a spot we refilled: ours is removed")

local GN = "BP_ResourceNode_TarGraphene"
local function aliveAt(x)
    local n = 0
    for _, a in ipairs(world.nodes) do
        if a.__alive and a.K2_GetActorLocation().X == x then n = n + 1 end
    end
    return n
end

quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
local g21 = addNode(GN, 1700, 0, 0, false)
tick(2)
removeNode(g21)                                -- mined
tick(2)
CLOCK.t = CLOCK.t + 400
tick(3)                                        -- our replacement goes in
local ours21 = spawned[#spawned]
check("the mined node is respawned", spawnsAt(1700) >= 1 and ours21 and ours21.__alive, spawnsAt(1700))
reset()
local game21 = addNode(GN, 1700, 0, 0, false)  -- the game's own copy streams in on top
tick(2)
check("ours is removed, the game's own node stays",
      ours21.__alive == false and game21.__alive == true and aliveAt(1700) == 1,
      string.format("ours alive=%s, game's alive=%s, nodes on the spot=%d",
          tostring(ours21.__alive), tostring(game21.__alive), aliveAt(1700)))
check("nothing is spawned in its place", got("BeginSpawn") == 0, got("BeginSpawn"))
removeNode(game21)                             -- and the spot still works afterwards
local s21 = spawnsAt(1700)
tick(2)
CLOCK.t = CLOCK.t + 400
tick(4)
check("mining the game's node later still brings it back", spawnsAt(1700) - s21 == 1, spawnsAt(1700) - s21)

-- Same, with the engine listing the game's node before ours.
quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
g21 = addNode(GN, 1800, 0, 0, false)
tick(2)
removeNode(g21)
tick(2)
CLOCK.t = CLOCK.t + 400
tick(3)
ours21 = spawned[#spawned]
game21 = makeActor(GN, 1800, 0, 0, false)
table.insert(world.nodes, 1, game21)
tick(2)
check("in either order: ours goes, the game's stays",
      ours21.__alive == false and game21.__alive == true and aliveAt(1800) == 1,
      string.format("ours alive=%s, game's alive=%s", tostring(ours21.__alive), tostring(game21.__alive)))

-- Two of the game's own nodes on one position are not ours to touch.
quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
local p1 = addNode("BP_WorldPopSpawnedQuartz", 1900, 0, 0, false)
local p2 = addNode("BP_WorldPopSpawnedQuartz", 1900, 0, 0, false)
tick(4)
check("two of the game's own on one spot are left alone",
      p1.__alive and p2.__alive and got("Destroy") == 0, got("Destroy") .. " destroyed")

-- A recycled address: an actor of ours is gone, and the engine hands its address to a
-- different node elsewhere. That node must not count as ours.
quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
g21 = addNode(GN, 2000, 0, 0, false)
tick(2)
removeNode(g21)
tick(2)
CLOCK.t = CLOCK.t + 400
tick(3)
ours21 = spawned[#spawned]
removeNode(ours21)                             -- ours is mined and gone
tick(1)
local reuse = makeActor(GN, 2300, 0, 0, false) -- a game node elsewhere gets its address
reuse.__addr = ours21.__addr
local twin = makeActor(GN, 2300, 0, 0, false)  -- with a game twin on the same spot
world.nodes[#world.nodes + 1] = twin
world.nodes[#world.nodes + 1] = reuse
reset()
tick(2)
check("a recycled address elsewhere is not mistaken for ours",
      reuse.__alive and twin.__alive and got("Destroy") == 0, got("Destroy") .. " destroyed")

--------------------------------------------------------------------------------
-- 22. A respawned spot is standing again in the game's own record (Scanner Station)
--------------------------------------------------------------------------------
-- Seen in game 2026-12-08: mining marks the spot's ResourceId gathered (1) in the game's
-- record; up to 2.2.1 the replacement got a new id and the old one stayed gathered, so the
-- Scanner Station (which reads that record) never showed the spot again.
section("22. respawned spots are standing again in the game's record")

quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
local RID = { A = 11, B = -22, C = 33, D = 44 }
world.gatherStates = { [ridKey(RID)] = 0, ["9,9,9,9"] = 1 }
local n22 = addNode("BP_ResourceDeposit_Copper", 2400, 0, 0, false)
n22.ResourceId = { A = RID.A, B = RID.B, C = RID.C, D = RID.D }
tick(2)
removeNode(n22)
world.gatherStates[ridKey(RID)] = 1            -- the game marks the mined spot gathered
tick(2)
CLOCK.t = CLOCK.t + 400
tick(3)
local r22 = spawned[#spawned]
check("the replacement carries the original spot's id",
      r22 and r22.ResourceId.A == RID.A and r22.ResourceId.B == RID.B and r22.ResourceId.D == RID.D,
      r22 and ridKey(r22.ResourceId) or "nothing spawned")
check("the game's record for that spot is standing again", world.gatherStates[ridKey(RID)] == 0,
      tostring(world.gatherStates[ridKey(RID)]))
check("other spots in the record are left alone", world.gatherStates["9,9,9,9"] == 1,
      tostring(world.gatherStates["9,9,9,9"]))

-- A deposit that reads the record while spawning must not come out a husk (in game it
-- did, then looped husk -> respawn -> husk).
world.depositReadsRecord = true
local DID = { A = 101, B = 102, C = 103, D = 104 }
world.gatherStates[ridKey(DID)] = 0
local d22 = addNode("BP_ResourceDeposit_TarGraphene", 2500, 0, 0, false)
d22.ResourceId = { A = DID.A, B = DID.B, C = DID.C, D = DID.D }
tick(2)
removeNode(d22)
world.gatherStates[ridKey(DID)] = 1
tick(2)
local s22 = spawnsAt(2500)
CLOCK.t = CLOCK.t + 400
tick(3)
local dr22 = spawned[#spawned]
check("a deposit that reads the record comes out standing, not as a husk",
      dr22 and dr22.bHasBeenGathered == false, dr22 and tostring(dr22.bHasBeenGathered) or "nothing spawned")
tick(4)
check("and it is spawned once, no husk loop", spawnsAt(2500) - s22 == 1, (spawnsAt(2500) - s22) .. " spawns")
world.depositReadsRecord = nil

-- A loose piece restored in place keeps its id now, and its record is reset too.
local PID = { A = 55, B = 66, C = 77, D = 88 }
world.gatherStates[ridKey(PID)] = 0
local p22 = addNode("BP_WorldPopSpawnedTitanium", 2600, 0, 0, false)
p22.ResourceId = { A = PID.A, B = PID.B, C = PID.C, D = PID.D }
tick(2)
p22.bHasBeenGathered = true
world.gatherStates[ridKey(PID)] = 1
tick(2)
CLOCK.t = CLOCK.t + 400
tick(3)
check("a restored piece keeps its id", ridKey(p22.ResourceId) == ridKey(PID), ridKey(p22.ResourceId))
check("and its record is standing again", world.gatherStates[ridKey(PID)] == 0,
      tostring(world.gatherStates[ridKey(PID)]))

-- Without the record (another game build, menu, world not ready) it behaves as before:
-- the piece gets a fresh id so a re-streamed copy cannot come back gathered.
world.gatherStates = nil
local q22 = addNode("BP_WorldPopSpawnedTitanium", 2800, 0, 0, false)
q22.ResourceId = { A = 1, B = 2, C = 3, D = 4 }
tick(2)
q22.bHasBeenGathered = true
tick(2)
CLOCK.t = CLOCK.t + 400
tick(3)
check("no record: the piece is still restored, with a fresh id",
      q22.bHasBeenGathered == false and ridKey(q22.ResourceId) ~= "1,2,3,4", ridKey(q22.ResourceId))

-- An all-zero id is not looked up at all.
world.gatherStates = { ["0,0,0,0"] = 1 }
reset()
local z22 = addNode("BP_ResourceDeposit_Copper", 3000, 0, 0, false)
tick(2)
removeNode(z22)
tick(2)
CLOCK.t = CLOCK.t + 400
tick(3)
check("an all-zero id is left out of the record",
      got("GatherForEach") + got("GatherLookup") == 0 and world.gatherStates["0,0,0,0"] == 1,
      (got("GatherForEach") + got("GatherLookup")) .. " lookups")
world.gatherStates = nil

--------------------------------------------------------------------------------
-- 23. The Tar Graphene icon points at a file the game does not ship
--------------------------------------------------------------------------------
section("23. missing Tar Graphene icon")

local ICON_ITEM = "/Game/Data/ItemType/Resource/DA_TarGraphene_ItemType.DA_TarGraphene_ItemType"
local ICON_BAD  = "/Game/Utility/Editor/IconBaker/IconTextures/IconBaker_Resources/T_Resource_TarGraphene_01a_Icon.T_Resource_TarGraphene_01a_Icon"
local ICON_GOOD = "/Game/Utility/Editor/IconBaker/IconTextures/IconBaker_Resources/T_Resource_Placeholder_TarGraphene_Loose_Icon.T_Resource_Placeholder_TarGraphene_Loose_Icon"
local function iconItem(path)
    local it = { __path = ICON_ITEM, Thumbnail = { path = path } }
    it.IsValid = function() return true end
    return it
end
quiesce()
world.player = { X = 0, Y = 0, Z = 0 }

world.iconItem = iconItem(ICON_BAD)
world.assets   = { [ICON_GOOD] = true }
CLOCK.t = CLOCK.t + 120
tick(2)
check("missing icon: the item now points at the game's crystal picture",
      world.iconItem.Thumbnail.path == ICON_GOOD, world.iconItem.Thumbnail.path)

world.iconItem.Thumbnail = { path = ICON_BAD }   -- the item data was loaded again
reset()
CLOCK.t = CLOCK.t + 120
tick(2)
check("after the item data is loaded again, it is fixed again",
      world.iconItem.Thumbnail.path == ICON_GOOD, world.iconItem.Thumbnail.path)
check("the missing file is not loaded again to find out", got("LoadAsset") == 1,
      got("LoadAsset") .. " loads (1 expected: the placeholder)")

-- A game patch ships an icon (which means a restart, so the mod starts fresh): the item
-- points at a file that exists, and it must be left alone.
local ICON_PATCHED = "/Game/Utility/Editor/IconBaker/IconTextures/IconBaker_Resources/T_Resource_TarGraphene_Icon.T_Resource_TarGraphene_Icon"
world.iconItem = iconItem(ICON_PATCHED)
world.assets   = { [ICON_GOOD] = true, [ICON_PATCHED] = true }
CLOCK.t = CLOCK.t + 120
tick(2)
check("once the game ships its own icon it is left alone",
      world.iconItem.Thumbnail.path == ICON_PATCHED, world.iconItem.Thumbnail.path)

world.iconItem = nil                                     -- item not loaded (main menu)
CLOCK.t = CLOCK.t + 120
local okI = pcall(tick, 2)
check("with the item not loaded nothing happens and nothing breaks", okI, "tick raised an error")
world.assets = nil

--------------------------------------------------------------------------------
-- 24. Scan cost (2.3.0): Fe1eNinamu24 reported "a performance lag every time the timer is
--     checked" on 2.2.2. Measured in game 2026-12-08: the game's record held 3965 entries
--     and 2.2.2 walked all of it (9 ms) up to 3 times per respawn; and every scan re-read
--     rotation, scale and class of all 846 nodes within 150 m (~21 ms).
--------------------------------------------------------------------------------
section("24. scan cost: direct record lookup, fixed facts read once")

quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
local LID = { A = 7, B = 8, C = 9, D = 10 }
world.gatherStates = { [ridKey(LID)] = 0 }
for i = 1, 200 do world.gatherStates[string.format("%d,1,1,1", 1000 + i)] = 0 end
local l24 = addNode("BP_ResourceDeposit_Copper", 2700, 0, 0, false)
l24.ResourceId = { A = LID.A, B = LID.B, C = LID.C, D = LID.D }
tick(2)
removeNode(l24)
world.gatherStates[ridKey(LID)] = 1
tick(2)
reset()
CLOCK.t = CLOCK.t + 400
tick(3)
check("a respawn sets the record back to standing", world.gatherStates[ridKey(LID)] == 0,
      tostring(world.gatherStates[ridKey(LID)]))
check("by looking the id up, never by walking the whole record",
      got("GatherForEach") == 0 and got("GatherLookup") > 0,
      got("GatherForEach") .. " walks, " .. got("GatherLookup") .. " lookups")

-- A still world: rotation and scale (and class) are read once per node, not every scan.
quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
for i = 1, 4 do addNode("BP_ResourceNode_Quartz", 3000 + i * 300, 0, 0, false) end
tick(3)
reset()
tick(4)
check("rotation and scale are not read again while nothing changes",
      got("GetRot") == 0 and got("GetScale") == 0, got("GetRot") .. " rot, " .. got("GetScale") .. " scale reads")
check("the position is still checked live every scan", got("GetLoc") >= 16, got("GetLoc") .. " position reads")

-- An address the engine hands to another actor somewhere else: everything is read again,
-- and a harvest of the new actor respawns the new actor, not the old record.
quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
local old24 = addNode("BP_ResourceDeposit_Copper", 2700, 0, 0, false)
tick(2)
removeNode(old24)
local new24 = addNode("BP_ResourceDeposit_Silver", 2900, 0, 0, false)
new24.__addr = old24.__addr
tick(2)
removeNode(new24)
tick(2)
CLOCK.t = CLOCK.t + 400
tick(3)
local right24, wrong24 = 0, 0
for _, sp in ipairs(spawned) do
    local nm = sp:GetClass():GetFName():ToString()
    local x  = sp:K2_GetActorLocation().X
    if nm:find("Silver", 1, true) and x == 2900 then right24 = right24 + 1 end
    if (nm:find("Silver", 1, true) and x ~= 2900) or (nm:find("Copper", 1, true) and x == 2900) then
        wrong24 = wrong24 + 1
    end
end
check("a recycled address is read afresh: the new actor's class and spot come back",
      right24 == 1 and wrong24 == 0, right24 .. " silver at its spot, " .. wrong24 .. " mixed up")

-- A piece restored with a fresh id (no record for it) carries that new id from then on.
quiesce()
world.nodes  = {}
world.player = { X = 0, Y = 0, Z = 0 }
world.gatherStates = {}
local g24 = addNode("BP_WorldPopSpawnedTitanium", 3100, 0, 0, false)
g24.ResourceId = { A = 1, B = 2, C = 3, D = 4 }
tick(2)
g24.bHasBeenGathered = true
tick(2)
CLOCK.t = CLOCK.t + 400
tick(3)
local fresh24 = ridKey(g24.ResourceId)
tick(2)
removeNode(g24)
tick(2)
CLOCK.t = CLOCK.t + 400
tick(3)
local r24 = spawned[#spawned]
check("a piece that got a fresh id respawns with that id, not the old one",
      fresh24 ~= "1,2,3,4" and r24 and ridKey(r24.ResourceId) == fresh24,
      fresh24 .. " vs " .. (r24 and ridKey(r24.ResourceId) or "nothing spawned"))
world.gatherStates = nil

--------------------------------------------------------------------------------
-- 25. Collector Curio (2.3.0, own switch, off by default). Seen in game 2026-12-08: a
--     curio at the Collector nest is handed out by a placeable proxy; crushing it turns the
--     proxy's bShouldSpawnActorOnBeginPlay off for good. The mod refills a spent proxy
--     through the dynamic items manager with an id derived from the proxy's id.
--------------------------------------------------------------------------------
section("25. Collector Curio")

quiesce()
world.nodes   = {}
world.player  = { X = 0, Y = 0, Z = 0 }
world.curios  = {}
world.dynSave, world.dynActive = {}, {}
local PG1 = { A = 101, B = 202, C = 303, D = 404 }
local PG2 = { A = -5, B = 6, C = -7, D = 8 }
local px1 = makeProxy(4000, 0, 0, PG1, false)          -- spent: its curio was crushed
local px2 = makeProxy(4200, 0, 0, PG2, true)           -- still hands out its own (2 m away,
                                                       -- like the nest's 2.1 m)
local pxEgg = makeProxy(4600, 0, 0, { A = 9, B = 9, C = 9, D = 9 }, false,
    "/Game/Creatures/DeepwingBrooder/BP_DeepwingBrooderEggItem.BP_DeepwingBrooderEggItem_C")
world.proxies = { px1, px2, pxEgg }
world.curios[1] = makeCurio(4200, 0, 0)                -- px2's own curio
reset()
CLOCK.t = CLOCK.t + 400
tick(4)
check("switch off (the default): a spent curio spot stays empty", got("CurioSpawn") == 0,
      got("CurioSpawn") .. " curio spawns")

writeSavedRaw("return { Enabled = true, RespawnSeconds = 120, CollectorCurio = true }\n")
CLOCK.t = CLOCK.t + 60
reset()
tick(2)
check("switched on: nothing yet before the short wait is over", got("CurioSpawn") == 0,
      got("CurioSpawn") .. " curio spawns")
CLOCK.t = CLOCK.t + 16
tick(2)
check("a spent curio spot gets one curio back", got("CurioSpawn") == 1, got("CurioSpawn") .. " curio spawns")
local ls25 = world.lastCurioSpawn
check("on the proxy's spot, facing its way",
      ls25 and ls25.xf.loc.X == 4000 and ls25.xf.rot.Yaw == 90,
      ls25 and (ls25.xf.loc.X .. " yaw " .. ls25.xf.rot.Yaw) or "nothing spawned")
check("with an id derived from the proxy's, not the proxy's own",
      ls25 and gkey(ls25.g) ~= gkey(PG1) and ls25.g.C == PG1.C, ls25 and gkey(ls25.g) or "-")
check("through the game's own curio class", ls25 and ls25.cls.__path == CURIO_PATH, ls25 and ls25.cls.__path or "-")
check("an armed proxy and a proxy for another item are left alone", got("CurioSpawn") == 1,
      got("CurioSpawn") .. " curio spawns")

-- The refill is towed home and kept: it is still in the game's save, so no second one.
world.curios[#world.curios].__alive = false
world.dynActive[gkey(ls25.g)] = nil                    -- unloaded, but saved
reset()
CLOCK.t = CLOCK.t + 400
tick(4)
check("a refill that still exists somewhere (saved) blocks another", got("CurioSpawn") == 0,
      got("CurioSpawn") .. " curio spawns")

-- Crushed: the game drops its id from the save, the spot is refilled again.
world.dynSave[gkey(ls25.g)] = nil
reset()
tick(2)                                                -- (one scan every 2 ticks at 120 s)
CLOCK.t = CLOCK.t + 16
tick(4)
check("a spot seen filled this session waits the full respawn time, not the short one",
      got("CurioSpawn") == 0, got("CurioSpawn") .. " curio spawns after 16 s")
CLOCK.t = CLOCK.t + 120
tick(4)
check("once the refill is crushed the spot comes back again", got("CurioSpawn") == 1,
      got("CurioSpawn") .. " curio spawns")
check("with the same derived id", gkey(world.lastCurioSpawn.g) == gkey(ls25.g), gkey(world.lastCurioSpawn.g))

-- The proxy's own curio rolled or was towed away: it lives on under the proxy's own id
-- (seen at the Wet Pits, 2026-12-08), so the spot is NOT refilled.
world.dynSave, world.dynActive, world.curios = {}, {}, {}
world.dynSave[gkey(PG1)] = true
reset()
CLOCK.t = CLOCK.t + 400
tick(4)
check("a curio that only rolled or was towed away (own id still known): no refill",
      got("CurioSpawn") == 0, got("CurioSpawn") .. " curio spawns")

-- A curio already lying on the spot (any curio) means nothing is added.
world.dynSave, world.dynActive = {}, {}
world.curios = { makeCurio(4000, 60, 0) }              -- rolled 60 cm off the spot
reset()
CLOCK.t = CLOCK.t + 400
tick(4)
check("a curio lying on the spot already: nothing added", got("CurioSpawn") == 0,
      got("CurioSpawn") .. " curio spawns")

-- Queued, then the player leaves: nothing happens while nobody is near, even long past due.
world.curios = {}
tick(2)                                                -- queued while near
world.player = { X = 5e8, Y = 5e8, Z = 5e8 }
reset()
CLOCK.t = CLOCK.t + 4000
tick(4)
check("nobody near the spot: nothing spawned", got("CurioSpawn") == 0, got("CurioSpawn") .. " curio spawns")
-- Coming back past due: the first scan in range does not fire (the area is streaming in).
world.player = { X = 0, Y = 0, Z = 0 }
reset()
tick(2)
check("coming back: not on the very first scan", got("CurioSpawn") == 0, got("CurioSpawn") .. " curio spawns")
tick(2)
check("but a scan later", got("CurioSpawn") == 1, got("CurioSpawn") .. " curio spawns")

-- Spawned only with a player close by (60 m): a physics item at the edge of the loaded
-- area can drop before the ground is there.
world.dynSave, world.dynActive, world.curios = {}, {}, {}
world.player = { X = 4000 + 10000, Y = 0, Z = 0 }      -- 100 m from the spot
reset()
CLOCK.t = CLOCK.t + 400
tick(6)
CLOCK.t = CLOCK.t + 400
tick(6)
check("a player 100 m away: queued, not spawned", got("CurioSpawn") == 0, got("CurioSpawn") .. " curio spawns")
world.player = { X = 4000 + 3000, Y = 0, Z = 0 }       -- 30 m
tick(6)
check("a player within 60 m: spawned", got("CurioSpawn") == 1, got("CurioSpawn") .. " curio spawns")
world.player = { X = 0, Y = 0, Z = 0 }

-- A proxy with an all-zero id is left alone (it would share one record with every other).
world.dynSave, world.dynActive, world.curios = {}, {}, {}
local pxZero = makeProxy(3800, 0, 0, { A = 0, B = 0, C = 0, D = 0 }, false)
world.proxies = { pxZero }
reset()
CLOCK.t = CLOCK.t + 400
tick(6)
CLOCK.t = CLOCK.t + 400
tick(6)
check("a proxy with an all-zero id is left alone", got("CurioSpawn") == 0, got("CurioSpawn") .. " curio spawns")

-- A failed read of what a proxy spawns is tried again later, not remembered as "no curio".
local PG3 = { A = 31, B = 32, C = 33, D = 34 }
world.proxies = { makeProxy(3600, 0, 0, PG3, false) }
world.convFail = true
reset()
CLOCK.t = CLOCK.t + 400
tick(6)
check("while the class can't be read: nothing", got("CurioSpawn") == 0, got("CurioSpawn") .. " curio spawns")
world.convFail = nil
CLOCK.t = CLOCK.t + 400
tick(6)
CLOCK.t = CLOCK.t + 400
tick(6)
check("once it can be read again, the spot is handled", got("CurioSpawn") == 1, got("CurioSpawn") .. " curio spawns")
world.proxies = { px1, px2, pxEgg }

-- Co-op client: never.
world.dynSave, world.dynActive, world.curios = {}, {}, {}
world.netClient = true
reset()
CLOCK.t = CLOCK.t + 400
tick(4)
check("a co-op client never spawns curios", got("CurioSpawn") == 0, got("CurioSpawn") .. " curio spawns")
world.netClient = nil

-- No manager (menu, other build): nothing, no error.
world.dynSave, world.dynActive = nil, nil
local ok25 = pcall(tick, 3)
check("without the game's item manager nothing happens and nothing breaks", ok25, "tick raised")
world.proxies, world.curios = nil, nil
writeSavedRaw("return { Enabled = true, RespawnSeconds = 15 }\n")

--------------------------------------------------------------------------------
section("summary")
realprint(string.format("  %d passed, %d failed", passes, failures))

if failures > 0 then
    realprint("")
    realprint("-- mod output --")
    for _, line in ipairs(logs) do realprint("  " .. line) end
end

return failures
