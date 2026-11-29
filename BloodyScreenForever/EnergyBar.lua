-- Energy bar: a small, translucent bar for your main resource (energy, rage,
-- mana, ...), just below the screen centre, so it sits under your character,
-- with combo point baubles beneath it for rogues (and druids in cat form).
--
-- On Midnight/Forever the player's primary power is a SECRET value in combat:
-- addon code may pass it on but not compare it or do maths with it. So the
-- values go straight from UnitPower/UnitPowerMax into StatusBar:SetMinMaxValues
-- and SetValue (which accept secrets), and the number into the text via
-- string.format (allowed with secrets). No comparisons, no arithmetic.
-- Combo points are a secondary resource and documented as non-secret; their
-- reads are still guarded, and the baubles just stay empty if they are not.

local ADDON, ns = ...

local WIDTH, HEIGHT = 160, 10
local TEXTURE = "Interface\\TargetingFrame\\UI-StatusBar"
local FALLBACK_COLOR = { r = 1, g = 0.96, b = 0.41 } -- energy yellow
local COMBO = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4
-- combo point baubles: round beads of blood (tools/gen_drops.py)
local BAUBLE_W, BAUBLE_H, BAUBLE_GAP = 12, 12, 5
local DROP_FULL = "Interface\\AddOns\\" .. ADDON .. "\\Textures\\Drops\\drop_full"
local DROP_EMPTY = "Interface\\AddOns\\" .. ADDON .. "\\Textures\\Drops\\drop_empty"
local MAX_BAUBLES = 10

-- Poised (rogue, Forever 1.60.1): the aura the game puts on a rogue at maximum
-- Energy out of combat (spell 1328826; 1328825 is the passive that applies it,
-- 1328827 is the druid's, left out). Only its presence is read - no aura
-- fields, no comparisons, no arithmetic - and inside one pcall, so a client
-- that hides aura data or has no such call can never break the bar. The
-- indicator lights only with a hostile target selected too, so it says "opener
-- ready on the unit you have selected" and stays dim otherwise.
local POISED_IDS = { 1328826 }

-- Warrior procs: Overpower (your attack got dodged), Revenge (you blocked,
-- dodged or parried) and Victory Rush (after your kill) each open a window
-- the game reports as an aura on the player. Only its presence is read, in
-- the same guarded shape as Poised. The ids are the vanilla spells; Forever
-- may use its own, and /bs debug's procs= line reports which id answered.
local PROCS = {
    { key = "op", ids = { 7384 }, probeNames = { "Overpower", "Overpower!" } },
    { key = "rev", ids = { 6572 }, probeNames = { "Revenge", "Revenge!", "Revenge Ready" } },
    -- Forever renumbered Victory Rush (vanilla 34428 does not exist there):
    -- 402927, measured through /bs debug's probe reports and addon changelogs
    -- afterCombat: the window and the cooldown outlast the fight (the kill is
    -- what ends it), so the icon keeps showing out of combat (user, 11-30)
    { key = "vr", ids = { 402927 }, probeNames = { "Victory Rush", "Victory Rush!", "Victorious" },
      afterCombat = true },
}
local PROC_W, PROC_H, PROC_GAP = 32, 32, 5
-- glow behind the proc icons: the client's proc-alert texture, cropped to the
-- soft halo cells of its sprite sheet (the whole sheet is corner brackets and
-- diagonal spikes, which is what stretched into clutter at icon size),
-- additive, anchored symmetrically on the icon. The halo cell coordinates are
-- the ones modern glow addons use for this texture (EllesmereUI's glow module)
local PROC_GLOW_ART = "Interface\\SpellActivationOverlay\\IconAlert"
local PROC_GLOW_HALO = { left = 0.00781250, right = 0.50781250, top = 0.27734375, bottom = 0.52734375 }
local PROC_GLOW_INSET, PROC_GLOW_ALPHA = 8, 0.8
-- button chrome candidates for a rounded border on each icon: classic button
-- frame first, then the modern glow-border frame (its art is the client's own
-- rounded frame shape). Which one the client accepts is recorded for /bs
-- debug; none accepted leaves the icon square.
local PROC_CHROME = { "Interface\\Buttons\\UIActionButtonNormal",
                      "Interface\\TalentFrame\\GlowUnitFrameBorderNormal" }
-- the cooldown swipe, drawn by the client: a StatusBar over the icon, fed the
-- DurationObject through SetTimerDuration. A StatusBar is an ordinary addon
-- frame (the energy bar is one) and the timer animates on data Lua may not
-- read, so this needs no readable cooldown and no protected call - which is
-- why it replaces the Cooldown widget (Forever's own API documentation marks
-- every Cooldown-frame setter Blizzard-only; see CONTRIBUTING). Dark fill,
-- drains as the cooldown runs.
local PROC_VEIL_ALPHA = 0.65
-- window open but the cast is blocked: the icon stays, dimmed and unglowed
local PROC_DIM_ALPHA, PROC_DIM_MAX = 0.45, 6
-- how each answer is written into the sample log
local PROC_RUNG_LETTER = { aura = "a", usable = "u", cool = "d", cd = "c", power = "p" }

local bar, border, text, baubleRow
local procRow
local procIcon = {}      -- key -> icon frame (created on first need)
local coolDiag = {}      -- key -> what the client gave for the cooldown sink
                         -- (which sink / last feed), /bs debug
local CoolProbe          -- may addon code arm a Cooldown frame? asked once
local coolProbeDone      -- ...per session, before the first icon is built
local coolFrame          -- what CreateFrame("Cooldown", ...) answered, with the
                         -- client's own error text
local coolArm            -- "ok" once addon code armed such a frame, "protected"
                         -- when the client refused, nil until measured
local procOn = {}        -- key -> the game reports the proc aura
local procFound = {}     -- key -> which spell id the last read found
local procRung = {}      -- key -> which rung answered it: "aura" or "usable"
local procDim = {}       -- key -> hold the icon dimmed until this GetTime()
local procKnown = {}     -- key -> false once that proc's read proves unusable
local procPainted = false -- any icon actually showing
local procGlowArt        -- set once the client accepts the glow art (for /bs debug)
local procChromeArt      -- set once the client accepts a button-chrome border
                         -- texture for the icons (for /bs debug)
local procPreview = false -- /bs test: previewing the row, not a real proc
local previewUntil = 0
local PROC_PREVIEW_T = 5
local procWarrior        -- cached UnitClass answer; nil = not cached, false = unreadable
local poisedOn, poisedId = false, nil
local poisedKnown = true -- false once the read proves unusable: stop trying
local hostileKnown = true -- same latch for the target read
local hostileOn -- aura-independent: is the current target attackable
local poisedPainted      -- border colour actually painted, to avoid churn
local baubles = {}
local powerType, powerToken
local textOK = true
local inCombat = false     -- from the REGEN events: InCombatLockdown() is still false
                           -- while PLAYER_REGEN_DISABLED is being handled
local lastCur, lastMax     -- last drawn combo state
local pollElapsed = 0
local POLL = 0.05          -- s between combo point reads
local QUIET = 3.0          -- s without a power change, out of combat, that counts as full
                           -- (longer than vanilla's 2 s energy tick)
local lastPowerChange = 0  -- GetTime() of the last power event (or combat end)
local settleStart = -1     -- GetTime() of the last target switch or loading screen
local awake = false        -- poll attached? It detaches when nothing is left to settle
local Wake
local UpdateAlpha          -- defined below the proc block; the preview calls it
local ProcCoolDbg          -- ditto: the first sample of a fight records it too

local function Readable(v)
    if v == nil then return false end
    if issecretvalue == nil or not issecretvalue(v) then return true end
    return canaccessvalue ~= nil and canaccessvalue(v) == true
end

local function Color(token)
    local c = PowerBarColor and token and PowerBarColor[token]
    return c or FALLBACK_COLOR
end

-- Power that rests at empty out of combat (rage decays); everything else
-- (energy, mana) rests at full.
local EMPTY_AT_REST = { RAGE = true }

-- Power at rest (energy/mana full, rage empty)? Compare directly when the
-- values are readable. On Forever the player's primary power is secret even
-- out of combat (UnitPowerMax is not; measured with /bs debug, build 16001),
-- so then: power events stop once power is at rest, and QUIET seconds
-- without one means at rest.
local function IsFull()
    local ok1, cur = pcall(UnitPower, "player", powerType)
    local ok2, max = pcall(UnitPowerMax, "player", powerType)
    if ok1 and ok2 and Readable(cur) and Readable(max) and type(cur) == "number" and type(max) == "number" then
        if EMPTY_AT_REST[powerToken] then return cur <= 0 end
        return max > 0 and cur >= max
    end
    return GetTime() - lastPowerChange >= QUIET
end

-- Is the Poised aura on the player? Returns present, spell id; or no values
-- when the read itself failed (missing API, hidden aura data).
local function PoisedRead()
    for _, id in ipairs(POISED_IDS) do
        local ok, found = pcall(function()
            local aura = C_UnitAuras.GetPlayerAuraBySpellID(id)
            if aura == nil then return false end
            if issecretvalue and issecretvalue(aura) then error("aura data hidden") end
            return true
        end)
        if not ok then return end
        if found then return true, id end
    end
    return false
end

-- Can the player attack the current target? Returns true/false, or no value
-- when the read itself failed (missing call, hidden unit data). "Unknown" is
-- reported as not hostile: the indicator is meant to stay off unless it is sure.
local function HostileRead()
    local ok, found = pcall(function()
        if not UnitExists("target") then return false end
        local can = UnitCanAttack("player", "target")
        if issecretvalue and issecretvalue(can) then error("target data hidden") end
        return can and true or false
    end)
    if not ok then return end
    return found
end

local function UpdateHostile()
    if not hostileKnown then return end
    local found = HostileRead()
    if found == nil then -- unusable this session: the indicator can never light
        hostileKnown, hostileOn = false, false
    else
        hostileOn = found
    end
end

local function SetPoised(on)
    if not border or not border.SetBackdrop or poisedPainted == on then return end
    poisedPainted = on
    if on then border:SetBackdropBorderColor(1, 1, 1, 1)
    else border:SetBackdropBorderColor(0, 0, 0, 0.8) end
end

---------------------------------------------------------------------------
-- Warrior proc icons
---------------------------------------------------------------------------
local function IsWarrior()
    if procWarrior == nil then
        local ok, _, cls = pcall(UnitClass, "player")
        if ok and type(cls) == "string" and not (issecretvalue and issecretvalue(cls)) then
            procWarrior = cls == "WARRIOR"
        end
    end
    return procWarrior == true
end

-- Does the player actually know this spell? Required before the usability
-- rung may light an icon: measured 11-28 in game, `C_Spell.IsSpellUsable`
-- answers "usable" for spells the player has never learned (the Revenge icon
-- lit on a warrior with no Revenge trained - the id exists in the client's
-- spell database, so it has a cooldown/power check that passes). nil when the
-- client will not answer, which also means no icon.
local function SpellKnown(id)
    if not (C_SpellBook and C_SpellBook.IsSpellKnown) then return nil end
    local ok, known = pcall(C_SpellBook.IsSpellKnown, id)
    if not ok then return nil end
    return known == true
end

-- Is the proc open on the player? Rung a: the proc aura (the `PoisedRead`
-- shape: presence only, one pcall). Rung b, only in combat, only when the
-- aura read found nothing, and only for a spell the player knows: the spell
-- itself is usable, which for these three means "the window is open"
-- (measured 11-28: Forever does not report the aura under the ability ids -
-- proc auras are separate spells). Returns present, spell id, which rung
-- answered ("aura" or "usable"); or no values when the reads themselves
-- failed. The rung travels into the sample log so a fight shows which signal
-- the client actually answers.
local function ProcRead(entry)
    for _, id in ipairs(entry.ids) do
        local ok, found = pcall(function()
            local aura = C_UnitAuras.GetPlayerAuraBySpellID(id)
            if aura == nil then return false end
            if issecretvalue and issecretvalue(aura) then error("aura data hidden") end
            return true
        end)
        if not ok then return end
        if found then return true, id, "aura" end
    end
    -- out of combat only for afterCombat procs (Victory Rush). Unmeasured there:
    -- whether "usable" out of combat means the window - the combat-end sample in
    -- bar: proclog= answers it
    if (inCombat or entry.afterCombat) and C_Spell and C_Spell.IsSpellUsable then
        for _, id in ipairs(entry.ids) do
            local ok, usable = pcall(C_Spell.IsSpellUsable, id)
            if not ok then return end
            if usable == true and SpellKnown(id) == true then return true, id, "usable" end
        end
    end
    return false
end

-- Seconds left on a cooldown answer, or nil when that answer is unreadable
-- (secret or missing). enabled == false is the client saying "not on cooldown".
local function CooldownLeft(dur, start, enabled)
    if dur == nil or not Readable(dur) or type(dur) ~= "number" then return nil end
    if enabled ~= nil and Readable(enabled) and enabled == false then return 0 end
    if dur <= 0 then return 0 end
    local t0 = (Readable(start) and type(start) == "number") and start or 0
    return math.max(0, dur - (GetTime() - t0))
end

-- DurationObject: the cooldown calls on this client return an **object**, not
-- numbers (measured 11-29, Halls of Thane: GetSpellCooldownDuration answers a
-- LuaDurationObject, and every number in the GetSpellCooldown table is secret).
-- The object's methods do their arithmetic natively on data that may be secret
-- and answer plain yes/no questions, so those predicates are the only cooldown
-- signal available inside an instance. Forever has the API: C_DurationUtil is in
-- its function list.
local function DurAsk(d, name)
    if d == nil then return nil end
    local ok, f = pcall(function() return d[name] end)
    if not ok or type(f) ~= "function" then return nil end
    local okR, v = pcall(f, d)
    if not okR or not Readable(v) or type(v) ~= "boolean" then return nil end
    return v
end

-- Is the spell's own cooldown running? true, false, or nil when the client will
-- not say. ignoreGCD = true, so this is the spell's cooldown and not the global
-- cooldown: dimming on the GCD would flicker the icon on every swing. Measured
-- 11-29 (Halls of Thane + a later fight, both read from SavedVariables): the
-- object answers readable yes/no **out of combat** (act=false zero=true
-- exp=true secret=false) and every predicate is **secret during a fight**
-- (act=? zero=? exp=? secret=true) - the ladder works, but the client hides
-- the cooldown exactly when the icons are up.
local function ProcCooling(id)
    local ok, d = pcall(C_Spell.GetSpellCooldownDuration, id, true)
    if ok and d ~= nil then
        local active = DurAsk(d, "IsActive")
        if active ~= nil then
            if not active then return false end
            if DurAsk(d, "IsZero") == true then return false end
            return true
        end
        local zero = DurAsk(d, "IsZero")
        if zero ~= nil then return not zero end
        local expired = DurAsk(d, "HasExpired")
        if expired ~= nil then return not expired end
    end
    -- the other shape: a table of numbers, readable outside instances and secret
    -- inside them
    local okC, cd = pcall(C_Spell.GetSpellCooldown, id)
    if okC and type(cd) == "table" then
        local left = CooldownLeft(rawget(cd, "duration"), rawget(cd, "startTime"),
            rawget(cd, "isEnabled"))
        if left ~= nil then return left > 0 end
    end
    return nil
end


-- A spell that was available a moment ago is now not castable. Two reasons are
-- distinguishable and one is not: "cd" = a cooldown is running on the spell
-- (Forever reports the global cooldown through the spell's own cooldown, the
-- same way the cooldown spinner on action buttons gets it), remaining seconds
-- given; "power" = the client says what the cast lacks (rage), no duration
-- given so the hold is capped; nil = the client reports no reason at all, which
-- is treated as the window being closed. Measured 11-28: usability is the only
-- availability signal Forever gives for these spells, and on its own it cannot
-- tell "window closed" from "window open but blocked" - which is why a dim hold
-- only ever follows an icon that was showing, and is capped.
local function ProcBlockReason(id)
    if ProcCooling(id) == true then return "cd", PROC_DIM_MAX end
    local okU, usable, lacking = pcall(C_Spell.IsSpellUsable, id)
    if okU and Readable(usable) and usable == false and Readable(lacking)
      and type(lacking) == "number" and lacking > 0 then
        return "power", PROC_DIM_MAX
    end
    return nil
end

-- For the in-combat measurement: the player's helpful auras as name=spellID,
-- which is how a proc aura's real id is found when it is not the ability id
-- (measured 11-28: the aura reads answer 0 in combat for all three ability
-- ids). Index loop over C_UnitAuras.GetAuraDataByIndex (the field Forever's
-- API dump has; the legacy UnitAura global and C_UnitAuras.GetUnitAura are not
-- in it), guarded, run only for a debug line or the first sample of a fight.
local function ProcAurasProbe()
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return "n/a" end
    local out = {}
    for i = 1, 40 do
        local ok, nameOrData, spellID = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if not ok then out[#out + 1] = "read:err" break end
        if nameOrData == nil then break end
        if not Readable(nameOrData) then -- an instance hides the aura itself
            out[#out + 1] = "secret"
        else
            local name, id = nameOrData, spellID
            if type(nameOrData) == "table" then
                name, id = rawget(nameOrData, "name"), rawget(nameOrData, "spellID")
            end
            if Readable(name) then
                out[#out + 1] = tostring(name) .. "=" .. tostring(Readable(id) and id or "?")
            else
                out[#out + 1] = "secret"
            end
        end
    end
    return #out > 0 and table.concat(out, ",") or "none"
end

-- Short scale-up when an icon appears; plain hide when it goes. A client
-- without frame animations just shows the icon.
local function PopIcon(f)
    if not f.CreateAnimationGroup then return end
    pcall(function()
        local ag = f:CreateAnimationGroup()
        if not ag then return end
        local a = ag:CreateAnimation("Scale")
        a:SetScale(0.5)
        a:SetDuration(0.15)
        a:SetOrigin("CENTER")
        ag:PlayBackwards()
    end)
end

-- the client's own timer animation on a StatusBar: which way the bar moves is
-- an enum, and a client without it must get nil (the call's own defaults), not
-- a nil-indexed field read outside a pcall. RemainingTime, so the dark fill
-- unwinds as the cooldown runs - the clock-like look a cooldown has.
local sbInterp, sbDir
local function sbTimerArgs()
    if sbInterp == nil and sbDir == nil then
        sbInterp = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate
        sbDir = Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime
    end
    return sbInterp, sbDir
end

local function ProcIcon(entry)
    local f = procIcon[entry.key]
    if not f then
        f = CreateFrame("Frame", nil, procRow)
        f:SetSize(PROC_W, PROC_H)
        f.art = f:CreateTexture(nil, "ARTWORK")
        f.art:SetAllPoints()
        f.art:Show()
        f.glow = f:CreateTexture(nil, "BACKGROUND")
        -- the 5-argument form: without an explicit relativeTo a texture anchors
        -- to its parent frame, and the insets are symmetric so the glow stays
        -- centred and round
        f.glow:SetPoint("TOPLEFT", f, "TOPLEFT", -PROC_GLOW_INSET, PROC_GLOW_INSET)
        f.glow:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", PROC_GLOW_INSET, -PROC_GLOW_INSET)
        local lit = false
        if pcall(f.glow.SetTexture, f.glow, PROC_GLOW_ART) then
            local okC = pcall(f.glow.SetTexCoord, f.glow,
                PROC_GLOW_HALO.left, PROC_GLOW_HALO.right, PROC_GLOW_HALO.top, PROC_GLOW_HALO.bottom)
            if okC then
                lit = true
                procGlowArt = PROC_GLOW_ART
            end
        end
        if lit then
            f.glow:SetBlendMode("ADD")
            f.glow:SetAlpha(PROC_GLOW_ALPHA)
            f.glow:Show()
        else
            f.glow:Hide()
        end
        -- the client's own button chrome over the icon's edge: the spell icon
        -- stays a plain square art, the chrome gives it the rounded frame the
        -- action buttons have. Accepted on the first candidate the client will
        -- take a texture from; none accepted: no border (square icon).
        -- (rawget and pre-creation: a frame answers any missing key, so a
        -- never-created field must not be probed with a plain read)
        f.border = f:CreateTexture(nil, "OVERLAY")
        for _, art in ipairs(PROC_CHROME) do
            local okB = pcall(function()
                f.border:SetTexture(art)
                f.border:SetAllPoints(f)
            end)
            if okB then
                procChromeArt = art
                f.border:Show()
                break
            end
        end
        -- The cooldown sink over the icon. Inside a fight the client hands out
        -- cooldowns only as a DurationObject with hidden numbers (measured
        -- 11-29: every predicate refused, secret=true), so the client has to
        -- draw the cooldown from the object itself:
        --
        -- a) the game's own Cooldown widget (CooldownFrameTemplate), fed the
        --    object unread. Measured 11-29: addon code may arm it on Forever,
        --    in combat, on hidden data (arm=ok, cdframe feed=ok) - although
        --    Forever's API docs mark its setters Blizzard-only. This is the sink
        --    that ships; the template name matters (CooldownTemplate does not
        --    exist here).
        -- b) fallback where the probe says arming is refused: a radial StatusBar
        --    over the icon, animated by the client from the same object
        --    (SetTimerDuration). The client accepted the call in combat
        --    (timer=ok, feed=ok) but this fallback has never been seen drawing.
        -- coolDiag records what this client actually gave, for /bs debug.
        local diag = coolDiag[entry.key] or {}
        coolDiag[entry.key] = diag
        CoolProbe() -- which sink works is a fact about this client
        if coolArm == "ok" then
            local okC, cd = pcall(CreateFrame, "Cooldown", nil, f, "CooldownFrameTemplate")
            if okC and cd then
                pcall(cd.SetAllPoints, cd, f)
                pcall(cd.SetHideCountdownNumbers, cd, true)
                cd:Hide()
                f.cool = cd
                diag.sink = "cdframe"
            end
        end
        if not rawget(f, "cool") then
            local okS, sb = pcall(CreateFrame, "StatusBar", nil, f)
            if okS and sb then
                local mode = Enum.StatusBarRenderMode and Enum.StatusBarRenderMode.Radial
                diag.sink = mode ~= nil and pcall(sb.SetRenderMode, sb, mode)
                    and "veil-radial" or "veil-flat"
                local okV = pcall(function()
                    sb:SetAllPoints(f)
                    -- the fill needs a texture to draw anything
                    sb:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
                    sb:SetMinMaxValues(0, 1)
                    sb:SetStatusBarColor(0, 0, 0, PROC_VEIL_ALPHA)
                    sb:SetValue(0)
                end)
                if okV then
                    sb:Hide()
                    f.veil = sb
                else
                    diag.sink = "veil-err"
                end
            else
                diag.sink = "none"
            end
        end
        procIcon[entry.key] = f
    end
    return f
end

local function SetProc(entry, present, id)
    if procOn[entry.key] == present then return end
    procOn[entry.key] = present
    if present then
        local f = ProcIcon(entry)
        local ok, tex = false, nil
        if C_Spell and C_Spell.GetSpellTexture then
            local okT
            okT, tex = pcall(C_Spell.GetSpellTexture, id)
            -- the modern client answers with a numeric texture id, older ones
            -- a path; SetTexture takes either
            ok = okT and (type(tex) == "string" or type(tex) == "number")
        end
        if not ok then -- no texture lookup on this client: latch that proc off
            procKnown[entry.key], procOn[entry.key] = false, false
            return
        end
        f.art:SetTexture(tex)
        f:Show()
        PopIcon(f)
    elseif procIcon[entry.key] then
        procIcon[entry.key]:Hide()
    end
end

-- Repaint the row from the proc states: only a warrior shows it, and only
-- the showing icons are laid out, centred as a group in a fixed order.
local function PaintProcs()
    if not procRow then return end
    local n = 0
    if IsWarrior() then
        for _, entry in ipairs(PROCS) do
            if procOn[entry.key] then n = n + 1 end
        end
    end
    if n == 0 then
        for _, entry in ipairs(PROCS) do
            local f = procIcon[entry.key]
            if f then f:Hide() end
        end
        procRow:Hide()
        procPainted = false
        return
    end
    procRow:SetSize(n * PROC_W + (n - 1) * PROC_GAP, PROC_H)
    local slot = 0
    for _, entry in ipairs(PROCS) do
        local f = procIcon[entry.key]
        if procOn[entry.key] then
            slot = slot + 1
            f = ProcIcon(entry)
            f:ClearAllPoints()
            f:SetPoint("LEFT", procRow, "LEFT", (slot - 1) * (PROC_W + PROC_GAP), 0)
            f:Show()
            -- dimmed = window open, cast blocked: no glow either, the glow
            -- means "cast it now" (set after Show: showing a frame makes its
            -- textures visible)
            if procDim[entry.key] then
                f:SetAlpha(PROC_DIM_ALPHA)
                if f.glow then f.glow:Hide() end
            else
                f:SetAlpha(1)
                if f.glow then f.glow:Show() end
            end
            -- hand the cooldown to the client instead of reading it: both sinks
            -- animate on the DurationObject natively, so the swipe shows even
            -- where every number and predicate is secret - which is exactly what
            -- a fight does to these spells (measured 11-29). Fed on every paint,
            -- and the bar polls while any icon shows, so the swipe stays true.
            -- Nothing reported: clearIfZero / SetValue(0), no swipe.
            -- rawget: a frame answers any key, so "no sink on this client" is
            -- only visible through rawget.
            local cool, veil = rawget(f, "cool"), rawget(f, "veil")
            if cool or veil then
                local ok, d = pcall(C_Spell.GetSpellCooldownDuration,
                    procFound[entry.key] or entry.ids[1], true)
                local diag = coolDiag[entry.key]
                if cool then
                    cool:Show()
                    if ok and d ~= nil then
                        local okF = pcall(cool.SetCooldownFromDurationObject, cool, d, true)
                        if diag then diag.feed = okF and "ok" or "seterr" end
                    else
                        if diag then diag.feed = "noobj" end
                        pcall(cool.SetCooldown, cool) -- the client will not say: no swipe
                    end
                elseif ok and d ~= nil then
                    veil:Show()
                    local i, dir = sbTimerArgs()
                    local okT = pcall(veil.SetTimerDuration, veil, d, i, dir)
                    if diag then diag.feed = okT and "ok" or "seterr" end
                else
                    if diag then diag.feed = "noobj" end
                    veil:Hide()
                    pcall(veil.SetValue, veil, 0) -- the client will not say: no swipe
                end
            end
        elseif f then
            f:Hide()
        end
    end
    procRow:Show()
    procPainted = true
end

local procLog = {}     -- last few in-combat read answers, for /bs debug
local PROC_LOG_MAX = 12
local procLastSig = nil
local procLogOpen    -- this fight already has its first sample recorded?

-- afterCombatOnly: re-read only the procs that outlast combat (the combat-end
-- read: the others were just cleared and stay cleared)
local function UpdateProcs(logIt, afterCombatOnly)
    if not procRow then return end
    local now = GetTime()
    for _, entry in ipairs(PROCS) do
        local key = entry.key
        if procDim[key] and now >= procDim[key] then
            procDim[key] = nil -- the hold ran out; the read below decides whether
            -- the icon is still a window at all (bright) or nothing (hidden)
        end
        if procKnown[key] ~= false and (entry.afterCombat or not afterCombatOnly) then
            local present, id, rung = ProcRead(entry)
            if present == nil then -- unusable this session: this proc never lights
                procKnown[key], procFound[key], procRung[key], procDim[key] = false, nil, nil, nil
                SetProc(entry, false)
            elseif present then
                SetProc(entry, true, id)
                procFound[key], procRung[key] = id, rung
                -- Window open. A cooldown the client reports on the spell dims
                -- it even when the client still calls the spell usable: seen
                -- 11-28 in game, a Revenge icon stayed bright through the spell's
                -- own cooldown, so usability alone says nothing about it
                local cooling = ProcCooling(id)
                if cooling == true then
                    -- re-armed on every poll tick while the client says the
                    -- cooldown is running; the cap only matters if the poll ever
                    -- detaches with an icon up
                    procDim[key] = now + PROC_DIM_MAX
                    procRung[key] = "cool"
                else
                    procDim[key] = nil
                end
            else
                -- not castable. In combat only an icon that is already showing
                -- can go dim: the client gives no way to know a window opened
                -- behind a block. Out of combat an afterCombat proc that is
                -- cooling shows dimmed by itself: the cooldown read is readable
                -- there, so "on cooldown" is a real answer (user, 11-30)
                local reason, left
                if procOn[key] or (entry.afterCombat and not inCombat) then
                    reason, left = ProcBlockReason(entry.ids[1])
                end
                if reason then
                    procDim[key] = now + left
                    procFound[key], procRung[key] = entry.ids[1], reason
                    if not procOn[key] then SetProc(entry, true, entry.ids[1]) end
                else
                    procDim[key] = nil
                    SetProc(entry, false)
                    procFound[key], procRung[key] = nil, nil
                end
            end
        end
    end
    PaintProcs()
    if logIt then
        local sig = {}
        for _, entry in ipairs(PROCS) do
            if procKnown[entry.key] == false then
                sig[#sig + 1] = "x"
            elseif procFound[entry.key] ~= nil then
                sig[#sig + 1] = tostring(procFound[entry.key])
                    .. (PROC_RUNG_LETTER[procRung[entry.key]] or "?")
            else
                sig[#sig + 1] = "0"
            end
        end
        sig = table.concat(sig, "/")
        -- the first sample of each fight is recorded even when nothing changed,
        -- with the client's own aura list and its cooldown answers attached:
        -- that is the ground truth for which ids a live proc window is reported
        -- under, and whether the cooldown read is available at all (a fight
        -- needs no timed /bs debug to answer either)
        if sig ~= procLastSig or (inCombat and not procLogOpen) then
            procLastSig, procLogOpen = sig, true
            procLog[#procLog + 1] = ("%s procs %s combat=%s auras=%s cool=%s"):format(
                date("%H:%M:%S"), sig, tostring(inCombat), ProcAurasProbe(), ProcCoolDbg())
            if #procLog > PROC_LOG_MAX then table.remove(procLog, 1) end
        end
    end
end

-- In-combat proc measurement, called by the core on every attack that lands
-- on the target (the UNIT_COMBAT event crits already come from: no new
-- registration, no extra per-frame work). Procs open while you are hitting
-- things, so this samples exactly when a window could be there, and remembers
-- every answer that changed for /bs debug - the fight itself is then readable
-- afterwards, which chat scrolling never was.
function ns.BarProcSample()
    if not procRow or not inCombat then return end
    UpdateProcs(true)
end

local function EndProcPreview()
    if not procPreview then return end
    procPreview = false
    for _, entry in ipairs(PROCS) do
        procDim[entry.key] = nil
        SetProc(entry, false)
    end
    PaintProcs()
    UpdateAlpha()
end

-- For /bs test: light the whole proc row for a few seconds, so it can be
-- checked without triggering real procs. Warriors only; the icons use the
-- real spell ids and the real texture lookup, so the preview also proves
-- those. The next real aura event or the timer ends it; while it runs the
-- bar shows at combat opacity so the icons are actually visible.
function ns.TestProcs()
    if not procRow or ns.off.bar or not ns.db.bar then return end
    if not IsWarrior() then return end
    procPreview, previewUntil = true, GetTime() + PROC_PREVIEW_T
    for _, entry in ipairs(PROCS) do
        if procKnown[entry.key] ~= false then
            SetProc(entry, true, entry.ids[1])
        end
    end
    PaintProcs()
    UpdateAlpha()
    Wake()
end

local function UpdatePoised()
    UpdateHostile() -- the gate is checked with the aura, in the same places
    if not poisedKnown then return end
    local present, id = PoisedRead()
    if present == nil then -- unusable this session: the bar goes back to plain
        poisedKnown, poisedOn, poisedId = false, false, nil
    else
        poisedOn, poisedId = present, present and id or nil
    end
    SetPoised(poisedOn and hostileOn == true)
end

-- Is an afterCombat proc icon (Victory Rush) showing? Out of combat it holds
-- the bar visible (UpdateAlpha).
local function ProcAfterCombatShown()
    for _, entry in ipairs(PROCS) do
        if entry.afterCombat and procOn[entry.key] and IsWarrior() then return true end
    end
    return false
end

UpdateAlpha = function()
    if not bar or not ns.db then return end
    if inCombat then
        bar:SetAlpha(ns.db.barAlphaCombat)
    elseif poisedOn and hostileOn == true then
        -- opener ready on the selected target: kept visible so the white border
        -- shows, but dimmed - out of combat the bar never goes bright (user, 11-29)
        bar:SetAlpha(ns.db.barAlphaIdle)
    elseif procPreview then
        bar:SetAlpha(ns.db.barAlphaCombat) -- /bs test: the preview must be visible
    elseif ProcAfterCombatShown() then
        -- Victory Rush after a fight: rage decays to 0, which would hide the bar
        -- and the icon with it. Kept visible, dimmed like Poised (user, 11-30)
        bar:SetAlpha(ns.db.barAlphaIdle)
    elseif ns.db.barHideFull and (lastCur or 0) == 0 and IsFull() then
        bar:SetAlpha(0) -- hidden, but keeps running (so it reappears on any change)
    else
        bar:SetAlpha(ns.db.barAlphaIdle)
    end
end

-- The bar is switched off for the session (self-check): hidden, no updates.
local function BarOff(reason)
    ns.off.bar = reason
    bar:Hide()
    if ns.NoteSelfCheck then ns.NoteSelfCheck("bar write: off (" .. reason .. ")") end
end

local function UpdateValue()
    if not bar:IsShown() then return end
    -- the values go straight to the bar; if a patched client refuses them,
    -- switch the bar off once instead of raising an error on every power event
    local ok = pcall(bar.SetMinMaxValues, bar, 0, UnitPowerMax("player", powerType))
        and pcall(bar.SetValue, bar, UnitPower("player", powerType))
    if not ok then BarOff("refused during play") return end
    if textOK then
        -- string.format is documented as allowed with secrets; if this client
        -- disagrees, drop the number once and keep the bar.
        textOK = pcall(function() text:SetText(string.format("%d", UnitPower("player", powerType))) end)
        if not textOK then text:SetText("") end
    end
    if not inCombat then UpdateAlpha() end
end

---------------------------------------------------------------------------
-- Combo point baubles
---------------------------------------------------------------------------
local function Bauble(i)
    local b = baubles[i]
    if not b then
        b = baubleRow:CreateTexture(nil, "ARTWORK")
        b:SetSize(BAUBLE_W, BAUBLE_H)
        baubles[i] = b
    end
    return b
end

local function UpdateCombo()
    if not baubleRow then return end
    local okMax, max = pcall(UnitPowerMax, "player", COMBO)
    if ns.off.combo or not (ns.HasComboPoints and ns.HasComboPoints())
        or not okMax or not Readable(max) or type(max) ~= "number" or max <= 0 then
        baubleRow:Hide() -- not a rogue or a druid in cat form (or unreadable)
        lastCur = nil
        return
    end
    max = math.min(max, MAX_BAUBLES)
    local cur = ns.ComboOnTarget and ns.ComboOnTarget() or 0 -- points on your target
    if cur == lastCur and max == lastMax and baubleRow:IsShown() then return end
    lastCur, lastMax = cur, max
    ns.baubleCount = cur -- for /bs trace
    if not inCombat then UpdateAlpha() end
    local rowWidth = max * BAUBLE_W + (max - 1) * BAUBLE_GAP
    baubleRow:SetSize(rowWidth, BAUBLE_H)
    for i = 1, MAX_BAUBLES do
        local b = baubles[i]
        if i <= max then
            b = Bauble(i)
            b:ClearAllPoints()
            b:SetPoint("LEFT", baubleRow, "LEFT", (i - 1) * (BAUBLE_W + BAUBLE_GAP), 0)
            b:SetTexture(i <= cur and DROP_FULL or DROP_EMPTY)
            b:Show()
        elseif b then
            b:Hide()
        end
    end
    baubleRow:Show()
end

---------------------------------------------------------------------------
local function UpdateType()
    local ok, pt, tok = pcall(UnitPowerType, "player")
    if not ok then pt, tok = nil, nil end
    -- the token is only kept as a plain string: it is compared and used as a key
    if not (Readable(tok) and type(tok) == "string") then tok = nil end
    powerType, powerToken = pt, tok
    procWarrior = nil -- a class-bearing event: re-read the class for the proc row
    local c = Color(powerToken)
    bar:SetStatusBarColor(c.r, c.g, c.b)
    UpdateValue()
    UpdateCombo()
end

-- For /bs debug: one word per proc - the found id, none, or unavailable.
local function ProcDbgWord(key)
    if procKnown[key] == false then return "unavailable" end
    return tostring(procFound[key] or "none")
end

-- Which cooldown sink this client allows, asked once per session (it may raise,
-- so not per poll tick): may addon code arm a Cooldown frame? ProcIcon builds
-- the game's own widget only when it may.
local probeHolder -- hidden parent of the probe frame
CoolProbe = function()
    if coolProbeDone then return end
    coolProbeDone = true
    -- the probe frame lives under a hidden 1x1 holder, never UIParent: the
    -- template fills its parent and SetCooldown shows it, so on UIParent the
    -- probe drew a fullscreen swipe (seen 11-29). A child of a hidden frame
    -- never draws.
    probeHolder = CreateFrame("Frame", nil, UIParent)
    probeHolder:SetSize(1, 1)
    probeHolder:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -10, 10)
    probeHolder:Hide()
    local okT, cd = pcall(CreateFrame, "Cooldown", nil, probeHolder, "CooldownFrameTemplate")
    if okT and cd then
        coolFrame = "frame"
    else
        coolFrame = "noframe(" .. tostring(cd) .. ")"
        cd = nil
    end
    if cd then
        local okA = pcall(cd.SetCooldown, cd, GetTime(), 3)
        coolArm = okA and "ok" or "protected"
    else
        coolArm = "noframe"
    end
end

-- For /bs debug: what the client reports as a cooldown on each candidate spell
-- right now - the duration object's yes/no answers, the numbers the table shape
-- gives, what ProcCooling makes of them, and what the icon's sink is; then the
-- probe answer (which sink this client allows). Measured
-- 11-28 usability answers "usable" straight through a cooldown, and measured
-- 11-29 the duration call returns an object rather than numbers.
ProcCoolDbg = function()
    local out = {}
    for _, entry in ipairs(PROCS) do
        local id = entry.ids[1]
        local okD, d = pcall(C_Spell.GetSpellCooldownDuration, id, true)
        local dur
        if not okD then dur = "err"
        elseif d == nil then dur = "nothing"
        else
            local function A(name)
                local v = DurAsk(d, name)
                return v == nil and "?" or tostring(v)
            end
            dur = ("act=%s zero=%s exp=%s secret=%s"):format(
                A("IsActive"), A("IsZero"), A("HasExpired"), A("HasSecretValues"))
        end
        local tbl = "no"
        local okC, cd = pcall(C_Spell.GetSpellCooldown, id)
        if okC and type(cd) == "table" then
            local v = rawget(cd, "duration")
            tbl = Readable(v) and tostring(v) or "secret"
        end
        -- what the icon's cooldown sink is and how the last feed went: this is
        -- why a spinner is or is not on the icon
        local dg = rawget(coolDiag, entry.key)
        local w = "none"
        if dg then
            w = (rawget(dg, "sink") or "none") .. " feed=" .. (rawget(dg, "feed") or "never")
        end
        out[#out + 1] = ("%s %s: dur=%s tbl=%s cooling=%s %s"):format(entry.key, id, dur, tbl,
            tostring(ProcCooling(id)), w)
    end
    CoolProbe()
    out[#out + 1] = ("cool=%s arm=%s"):format(coolFrame, coolArm)
    return table.concat(out, " | ")
end

-- For /bs debug: which button-chrome border art the client accepts for the
-- proc icons (the rounded frame the action buttons have). Presence probes
-- only; runs only when /bs debug runs.
local function ProcChromeProbe()
    local out = {}
    for _, art in ipairs(PROC_CHROME) do
        local ok = pcall(function()
            local f = CreateFrame("Frame", nil, UIParent)
            local t = f:CreateTexture()
            t:SetTexture(art)
        end)
        out[#out + 1] = art:match("([^\\]+)$") .. "=" .. (ok and "ok" or "no")
    end
    return table.concat(out, " ")
end

-- For /bs debug: what the client says about the candidate spells themselves -
-- do the ids exist, what are they called, is there a texture. Presence and
-- strings only, every call behind a pcall; run only when /bs debug runs.
local function ProcProbe()
    local out = {}
    for _, entry in ipairs(PROCS) do
        local id = entry.ids[1]
        local okE, ex = pcall(function() return C_Spell and C_Spell.DoesSpellExist(id) end)
        local okN, nm = pcall(function() return C_Spell and C_Spell.GetSpellName(id) end)
        local okT, tx = pcall(function() return C_Spell and C_Spell.GetSpellTexture(id) end)
        -- learned: does the client say the *player* knows this spell. The
        -- usability rung needs it (measured 11-28: IsSpellUsable answers yes
        -- for spells the player has not learned)
        local okK, kn = pcall(function() return C_SpellBook and C_SpellBook.IsSpellKnown(id) end)
        -- name lookups: which ids the client knows these spells under (the
        -- proc aura may be a different spell from the ability)
        local found, err = {}, false
        for _, n in ipairs(entry.probeNames) do
            local okI, nid = pcall(C_Spell.GetSpellIDForSpellIdentifier, n)
            if not okI then err = true
            elseif type(nid) == "number" and nid > 0 then found[#found + 1] = n .. "=" .. nid end
        end
        out[#out + 1] = ("%s %s: exist=%s name=%s tex=%s learned=%s known=%s"):format(
            entry.key, id,
            okE and tostring(ex) or "err",
            okN and (type(nm) == "string" and nm or tostring(nm)) or "err",
            okT and (type(tx) == "string" or type(tx) == "number") and "yes" or tostring(tx),
            okK and tostring(kn) or "err",
            #found > 0 and table.concat(found, ",") or (err and "err" or "none"))
    end
    return table.concat(out, " | ")
end

-- For /bs debug: everything the "hide when full" decision looks at.
function ns.BarDebug()
    local function V(f, ...)
        local ok, v = pcall(f, ...)
        if not ok then return "err" end
        if issecretvalue and issecretvalue(v) then return "secret" end
        return tostring(v)
    end
    local pt, tok = UnitPowerType("player")
    return {
        ("idle: splatters=%s bar=%s"):format(ns.SplattersAwake and ns.SplattersAwake() and "running" or "idle",
            awake and "running" or "idle"),
        ("bar: shown=%s alpha=%.2f inCombat=%s InCombatLockdown=%s UnitAffectingCombat=%s"):format(
            tostring(bar and bar:IsShown()), bar and bar:GetAlpha() or -1, tostring(inCombat),
            tostring(InCombatLockdown()), V(UnitAffectingCombat, "player")),
        ("bar: powerType=%s/%s (cached %s/%s) UnitPower=%s UnitPowerMax=%s UnitPower(no type)=%s"):format(
            tostring(pt), tostring(tok), tostring(powerType), tostring(powerToken),
            V(UnitPower, "player", powerType), V(UnitPowerMax, "player", powerType), V(UnitPower, "player")),
        ("bar: hideFull=%s IsFull=%s sinceLastPowerChange=%.1fs lastCur(combo)=%s idle=%.2f combat=%.2f"):format(
            tostring(ns.db.barHideFull), tostring(IsFull()), GetTime() - lastPowerChange, tostring(lastCur),
            ns.db.barAlphaIdle, ns.db.barAlphaCombat),
        -- presence only: which Poised spell was found, what the target read
        -- answered, and what the border looks like
        ("bar: poised=%s target=%s border=%s"):format(
            poisedKnown and tostring(poisedId or "none") or "unavailable",
            hostileKnown and tostring(hostileOn and "hostile" or "none") or "unavailable",
            poisedPainted and "white" or "normal"),
        -- warrior procs: presence only, per spell, plus what the class read
        -- answered (the row only ever paints for a warrior)
        ("bar: procs=%s (warrior=%s painted=%s)"):format(
            table.concat({
                ProcDbgWord("op"), ProcDbgWord("rev"), ProcDbgWord("vr"),
            }, " "),
            tostring(procWarrior), tostring(procPainted)),
        ("bar: procprobe=%s"):format(ProcProbe()),
        -- what the client says the player actually has: the ids of the auras
        -- up on the buff bar right now (a proc aura is often its own spell)
        ("bar: procauras=%s"):format(ProcAurasProbe()),
        ("bar: proccool=%s"):format(ProcCoolDbg()),
        -- the in-combat samples taken during the last fight (only answers that
        -- changed): <id>a = found by the aura read, <id>u = by the usability
        -- read, <id>d = window open but the client reports a cooldown on the
        -- spell (icon dimmed), <id>c = window still held but dimmed because the
        -- client reports a cooldown on the spell, <id>p = held dimmed because
        -- the client says the cast lacks power, 0 = looked and found none, x =
        -- the read latched off; the first sample of each fight also lists the
        -- auras the client reports on the player
        ("bar: proclog=%s"):format(#procLog > 0 and table.concat(procLog, " | ") or "none"),
        -- which glow art the client accepted (a first icon that never showed
        -- leaves this unset: nothing was ever attempted)
        ("bar: glow=%s"):format(procGlowArt and "IconAlert halo cells" or "none"),
        -- which button-chrome border art the icons got, and what the client
        -- says about Cooldown frames right now (secure state, probe, templates)
        ("bar: chrome=%s | %s"):format(
            tostring(procChromeArt or "none"), ProcChromeProbe()),
    }
end

-- For the self-check: hand the current power values to the bar, the way every
-- power event does. Returns "ok" or "off" and a record line. Never compares
-- or does maths with the power value.
function ns.BarSelfTest()
    if not bar then return "unknown", "bar write: unknown (no bar)" end
    local okT, pt = pcall(UnitPowerType, "player")
    if not okT then pt = nil end
    local ok, err = pcall(function()
        bar:SetMinMaxValues(0, UnitPowerMax("player", pt))
        bar:SetValue(UnitPower("player", pt))
    end)
    if ok then return "ok", "bar write: ok" end
    return "off", "bar write: off (" .. tostring(err) .. ")"
end

-- Position, visibility and opacity from settings.
function ns.ApplyBar()
    if not bar or not ns.db then return end
    bar:ClearAllPoints()
    bar:SetPoint("CENTER", UIParent, "CENTER", 0, ns.db.barY)
    bar:SetShown(ns.db.bar and not ns.off.bar)
    if ns.off.bar then return end -- off for this session (self-check)
    Wake()
    UpdateAlpha()
    if ns.db.bar then UpdateType() end
end

function ns.SetupBar()
    bar = CreateFrame("StatusBar", "BloodyScreenForeverEnergyBar", UIParent)
    bar:SetSize(WIDTH, HEIGHT)
    bar:SetFrameStrata("LOW")
    bar:EnableMouse(false)
    bar:SetStatusBarTexture(TEXTURE)

    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.5)

    border = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    border:SetPoint("TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", 1, -1)
    if border.SetBackdrop then
        border:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        border:SetBackdropBorderColor(0, 0, 0, 0.8)
        poisedPainted = false
    end

    text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("CENTER")

    -- child of the bar, so it shares its opacity and visibility
    baubleRow = CreateFrame("Frame", nil, bar)
    baubleRow:SetPoint("TOP", bar, "BOTTOM", 0, -5)
    baubleRow:SetSize(1, BAUBLE_H)

    -- the warrior proc icon row, same slot as the beads (a warrior never
    -- shows beads); also a child of the bar, so it dims and hides with it
    procRow = CreateFrame("Frame", "BloodyScreenForeverProcRow", bar)
    procRow:SetPoint("TOP", bar, "BOTTOM", 0, -5)
    procRow:SetSize(1, PROC_H)
    procRow:Hide()
    for _, entry in ipairs(PROCS) do procKnown[entry.key] = true end

    bar:SetScript("OnEvent", function(_, event, _unit, token)
        Wake() -- none of the bar's events fire while it is truly idle
        if event == "UNIT_AURA" then
            -- Poised appears and goes on the server's own schedule, with no
            -- power event of its own; the same read shape covers the warrior
            -- proc auras
            UpdatePoised()
            UpdateProcs()
            UpdateAlpha()
        elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
            inCombat = (event == "PLAYER_REGEN_DISABLED")
            lastPowerChange = GetTime() -- the quiet period starts when combat ends
            procLogOpen = nil -- each fight records its own first sample
            UpdatePoised() -- combat (or combat ending) changes Poised too
            if event == "PLAYER_REGEN_ENABLED" then
                -- proc windows do not survive combat end, and neither does a
                -- dim hold on one - except afterCombat procs (Victory Rush),
                -- which are re-read instead; the read is logged, so the fight
                -- log says what the client answered once the fight was over
                for _, entry in ipairs(PROCS) do
                    if not entry.afterCombat then
                        procDim[entry.key] = nil
                        SetProc(entry, false)
                    end
                end
                UpdateProcs(true, true)
            end
            UpdateAlpha()
        elseif event == "PLAYER_TARGET_CHANGED" then
            settleStart = GetTime()
            -- combo points follow the target on Forever; no power event fires on a switch
            UpdateCombo()
            C_Timer.After(0, UpdateCombo)
            UpdatePoised() -- the gate depends on the target, which just changed
            UpdateProcs() -- re-read: a window opened on the old target is the game's call
            UpdateAlpha()
        elseif event == "UNIT_DISPLAYPOWER" or event == "PLAYER_ENTERING_WORLD" then
            lastPowerChange = GetTime()
            if event == "PLAYER_ENTERING_WORLD" then
                settleStart = GetTime() -- the combo count can arrive late here too
                inCombat = UnitAffectingCombat("player") and true or false
            end
            UpdatePoised() -- a form change or a login: look again
            UpdateType() -- re-reads power type and the class the proc row follows
            UpdateProcs() -- a stance change or a login: same for the proc auras
            UpdateAlpha()
        elseif token == "COMBO_POINTS" then -- power token strings are not secret
            UpdateCombo()
        elseif token == nil or token == powerToken then
            lastPowerChange = GetTime()
            UpdatePoised() -- power moved, so the opener is gone (or just arrived)
            UpdateValue()
        end
    end)
    -- combo points are also polled: on Forever a target switch mid-combat
    -- updates the count with no (or a late) event. The poll detaches itself
    -- once nothing is left to settle (see Busy), and any bar event or setting
    -- change reattaches it.
    local function Busy(now)
        -- the 3 s "at rest" test has not run past QUIET yet
        if not inCombat and now - lastPowerChange < QUIET then return true end
        -- a lit border must never go stale: the target can stop being attackable
        -- (or the aura drop) with no event reaching this frame
        if poisedPainted then return true end
        -- proc icons clear on events only (aura reads need no polling); keep the
        -- poll attached while one shows so its idle-opacity rule follows the bar
        if procPainted then return true end
        -- a running /bs test preview must be able to end itself on schedule
        if procPreview then return true end
        -- combo characters: points can change with no event in combat, while
        -- some are shown, and just after a target switch
        return baubleRow:IsShown()
            and (inCombat or (lastCur or 0) > 0 or now - settleStart < (ns.COMBO_SETTLE or 3))
    end
    local function BarUpdate(_, elapsed)
        if procPreview and GetTime() >= previewUntil then EndProcPreview() end
        pollElapsed = pollElapsed + elapsed
        if pollElapsed >= POLL then
            pollElapsed = 0
            UpdateCombo()
            -- a showing proc icon must not go stale: the usability rung has no
            -- event of its own (a window closing changes no aura), so while an
            -- icon is up the poll re-reads the procs every tick. Not while
            -- previewing: a preview is not a real window and has no read to
            -- confirm it
            if procPainted and not procPreview then UpdateProcs() end
            -- at full power no power events arrive, and right after combat the
            -- value may still be secret for a moment: re-check "full" here
            if not inCombat then
                -- Busy() keeps the poll attached while the border is lit: the
                -- aura or the target's attackability can change with no event
                -- reaching this frame, and a white border must not go stale
                if poisedOn then UpdatePoised() end
                UpdateAlpha()
            end
            if not Busy(GetTime()) then
                awake = false
                bar:SetScript("OnUpdate", nil)
            end
        end
    end
    Wake = function()
        if not awake then
            awake = true
            bar:SetScript("OnUpdate", BarUpdate)
        end
    end
    awake = false -- a new frame has no script yet
    bar:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
    bar:RegisterUnitEvent("UNIT_MAXPOWER", "player")
    bar:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player")
    bar:RegisterUnitEvent("UNIT_AURA", "player")
    bar:RegisterEvent("PLAYER_ENTERING_WORLD")
    bar:RegisterEvent("PLAYER_REGEN_DISABLED")
    bar:RegisterEvent("PLAYER_REGEN_ENABLED")
    bar:RegisterEvent("PLAYER_TARGET_CHANGED")

    UpdateProcs() -- login or /reload: what does the client report right now

    ns.ApplyBar()
end
