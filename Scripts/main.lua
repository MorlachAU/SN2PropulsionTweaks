--[[
    SN2PropulsionTweaks — Underwater speed tuning for Subnautica 2

    Version : 1.1.0
    Author  : MorlachAU
    License : MIT (see LICENSE)

    Simple ON/OFF toggles (the effect is binary — the game soft-caps swim speed
    at ~2x base, so there's nothing meaningful between vanilla and the ceiling):
      - Faster Swimming  -> player base swim speed x2 (the game's max-swim ceiling)
      - Faster Tadpole   -> Tadpole swim acceleration x2 (higher top speed)
    Turning a toggle OFF restores the vanilla value.

    Targets (UE4SS dumps):
      - /Script/UWEAbilitySystem.UWEMovementSetComponent:SetBaseSwimSpeed()  (player)
      - /Script/UWEMovement.UWESubmersibleMovementComponent:MaxSwimAcceleration (Tadpole)

    Safety: player-only for swim (owner-matched so creatures aren't sped up);
    2x is the game's natural ceiling. Single-player / host only.
]]

local ConfigManager = require("ConfigManager")

local SWIM_FACTOR    = 2.0   -- the game's max-swim ceiling (~2x base)
local VEHICLE_FACTOR = 2.0   -- Tadpole acceleration boost (clip-safe cap)

local MOD_INFO = {
    name = "SN2PropulsionTweaks",
    display = "Propulsion Tweaks",
    version = "1.1.0",
    -- After publishing, uncomment + fill in for in-game View on Nexus/GitHub buttons:
    -- github   = "MorlachAU/SN2PropulsionTweaks",
    -- nexus_id = "XXX",
}

local SETTINGS = {
    { key = "Debug", title = "Enable Debug Logging",
      description = "Write each apply step to UE4SS.log for troubleshooting.",
      type = "toggle", default = false },

    { key = "FasterSwimming", title = "Faster Swimming",
      description = "Swim at the game's max swim speed (about 2x), without needing fins. Off = vanilla. Fins/Wakemaker still stack on top.",
      type = "toggle", default = true },

    { key = "FasterTadpole", title = "Faster Tadpole",
      description = "Boost the Tadpole vehicle's acceleration and top speed (2x). Off = vanilla.",
      type = "toggle", default = true },
}

local ConfigLib = ConfigManager.Setup(MOD_INFO, SETTINGS)
ConfigLib:WriteManifest()

local Config = {
    Debug = false,
    FasterSwimming = true,
    FasterTadpole  = true,
}

local function dbg(msg)
    if Config.Debug then print("[SN2PropulsionTweaks] " .. tostring(msg)) end
end

local function fullName(obj)
    local ok, n = pcall(function() return obj:GetFullName() end)
    if ok and n then return n end
    return tostring(obj)
end

local function getPlayerPawn()
    local pc = FindFirstOf("PlayerController")
    if not pc or not pc:IsValid() then return nil end
    local ok, pawn = pcall(function() return pc.Pawn end)
    if ok and pawn and pawn:IsValid() then return pawn end
    local ok2, pawn2 = pcall(function() return pc.AcknowledgedPawn end)
    if ok2 and pawn2 and pawn2:IsValid() then return pawn2 end
    return nil
end

-- =====================================================================
-- SWIM SPEED — player movement set component (owner-matched)
-- =====================================================================
local BaseSwim = nil

local function getPlayerMoveComp(pawnName)
    local comps = FindAllOf("UWEMovementSetComponent")
    if not comps then return nil end
    for _, c in pairs(comps) do
        if c:IsValid() then
            local owner = nil
            pcall(function() owner = c:GetOwner() end)
            if owner and owner:IsValid() and fullName(owner) == pawnName then
                return c
            end
        end
    end
    return nil
end

local function applySwim(pawnName)
    local comp = getPlayerMoveComp(pawnName)
    if not comp then dbg("player movement component not found yet"); return end
    pcall(function()
        if BaseSwim == nil then
            local b = comp:GetBaseSwimSpeed()
            if b and b > 0 then BaseSwim = b end
        end
        if BaseSwim then
            local factor = Config.FasterSwimming and SWIM_FACTOR or 1.0
            comp:SetBaseSwimSpeed(BaseSwim * factor)
            dbg("SetBaseSwimSpeed -> " .. tostring(BaseSwim * factor) .. " (factor " .. tostring(factor) .. ")")
        end
    end)
end

-- =====================================================================
-- VEHICLE — Tadpole swim acceleration (submersible movement components)
-- =====================================================================
local VehBase = {}  -- fullname -> base MaxSwimAcceleration

local function applyVehicle()
    local comps = FindAllOf("UWESubmersibleMovementComponent")
    if not comps then return end
    local factor = Config.FasterTadpole and VEHICLE_FACTOR or 1.0
    for _, c in pairs(comps) do
        if c:IsValid() then
            pcall(function()
                local k = fullName(c)
                if not VehBase[k] then
                    local b = c.MaxSwimAcceleration
                    if b and b > 0 then VehBase[k] = b else return end
                end
                local target = VehBase[k] * factor
                if math.abs((c.MaxSwimAcceleration or 0) - target) > 0.001 then
                    c.MaxSwimAcceleration = target
                    dbg("Tadpole MaxSwimAcceleration -> " .. tostring(target) .. " (factor " .. tostring(factor) .. ")")
                end
            end)
        end
    end
end

-- =====================================================================
-- BOOTSTRAP
-- =====================================================================
local appliedPawn = nil

local function reapply(force)
    local pawn = getPlayerPawn()
    if not pawn then return end
    local pawnName = fullName(pawn)
    if force or appliedPawn ~= pawnName then
        applySwim(pawnName)               -- setter: pawn-change / config-change only
        appliedPawn = pawnName
    end
    applyVehicle()                        -- direct write: every cycle (re-assert)
end

local tick = 0
LoopAsync(1000, function()
    local changed = ConfigLib:UpdateConfig(Config)
    tick = tick + 1
    if changed then
        dbg("Config changed -> re-applying")
        reapply(true)
        tick = 0
    elseif tick >= 2 then
        reapply(false)
        tick = 0
    end
end)

print("[SN2PropulsionTweaks] v" .. MOD_INFO.version .. " loaded")
