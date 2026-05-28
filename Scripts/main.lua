--[[
    SN2PropulsionTweaks — Underwater speed tuning for Subnautica 2

    Version : 1.0.0
    Author  : MorlachAU
    License : MIT (see LICENSE)

    Two sliders, deliberately conservative (speed clips through terrain at
    high values):
      - Swim Speed (1-2x)     -> player base swim speed. 2x = the game's natural
                                 max-swim ceiling (the speed you'd hit with
                                 Improved Fins + Wakemaker), available always.
                                 The game soft-caps swim speed there, which
                                 doubles as a safety ceiling against clipping.
      - Vehicle Speed (1-2x)  -> Tadpole swim acceleration -> higher top speed.

    Targets (UE4SS dumps):
      - /Script/UWEAbilitySystem.UWEMovementSetComponent:SetBaseSwimSpeed()  (player)
      - /Script/UWEMovement.UWESubmersibleMovementComponent:MaxSwimAcceleration (Tadpole)

    Safety: player-only for swim (owner-matched so creatures aren't sped up);
    everything capped at 2x. Single-player / host only (server-authoritative).
]]

local ConfigManager = require("ConfigManager")

local MOD_INFO = {
    name = "SN2PropulsionTweaks",
    display = "Propulsion Tweaks",
    version = "1.0.0",
    -- After publishing, uncomment + fill in for in-game View on Nexus/GitHub buttons:
    -- github   = "MorlachAU/SN2PropulsionTweaks",
    -- nexus_id = "XXX",
}

local SETTINGS = {
    { key = "Debug", title = "Enable Debug Logging",
      description = "Write each apply step to UE4SS.log for troubleshooting.",
      type = "toggle", default = false },

    { key = "SwimEnabled", title = "Faster Swimming",
      description = "Swim at the game's max swim speed without needing fins. Fins/Wakemaker still feel snappy on top.",
      type = "toggle", default = true },
    { key = "SwimSpeedMult", title = "Swim Speed (x)",
      description = "1x = vanilla, 2x = the game's max swim ceiling. The game soft-caps swim speed here, so this is intentionally limited to 2x (higher would just clamp, and risks clipping).",
      type = "slider", default = 2, min = 1, max = 2, step = 1, format = "integer", enabled_by = "SwimEnabled" },

    { key = "VehicleEnabled", title = "Faster Tadpole",
      description = "Increase the Tadpole vehicle's acceleration and top speed.",
      type = "toggle", default = true },
    { key = "VehicleSpeedMult", title = "Vehicle Speed (x)",
      description = "1x = vanilla. Hard-capped at 2x - vehicles clip through the seafloor far more easily than a swimming player.",
      type = "slider", default = 2, min = 1, max = 2, step = 1, format = "integer", enabled_by = "VehicleEnabled" },
}

local ConfigLib = ConfigManager.Setup(MOD_INFO, SETTINGS)
ConfigLib:WriteManifest()

local Config = {
    Debug = false,
    SwimEnabled = true,    SwimSpeedMult = 2,
    VehicleEnabled = true, VehicleSpeedMult = 2,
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
    if not Config.SwimEnabled then return end
    local comp = getPlayerMoveComp(pawnName)
    if not comp then dbg("player movement component not found yet"); return end
    pcall(function()
        if BaseSwim == nil then
            local b = comp:GetBaseSwimSpeed()
            if b and b > 0 then BaseSwim = b end
        end
        if BaseSwim then
            comp:SetBaseSwimSpeed(BaseSwim * Config.SwimSpeedMult)
            dbg("SetBaseSwimSpeed " .. tostring(BaseSwim) .. " -> " .. tostring(BaseSwim * Config.SwimSpeedMult))
        end
    end)
end

-- =====================================================================
-- VEHICLE — Tadpole swim acceleration (submersible movement components)
-- =====================================================================
local VehBase = {}  -- fullname -> base MaxSwimAcceleration

local function applyVehicle()
    if not Config.VehicleEnabled then return end
    local comps = FindAllOf("UWESubmersibleMovementComponent")
    if not comps then return end
    for _, c in pairs(comps) do
        if c:IsValid() then
            pcall(function()
                local k = fullName(c)
                if not VehBase[k] then
                    local b = c.MaxSwimAcceleration
                    if b and b > 0 then VehBase[k] = b else return end
                end
                local target = VehBase[k] * Config.VehicleSpeedMult
                if math.abs((c.MaxSwimAcceleration or 0) - target) > 0.001 then
                    c.MaxSwimAcceleration = target
                    dbg("Tadpole MaxSwimAcceleration " .. tostring(VehBase[k]) .. " -> " .. tostring(target))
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
