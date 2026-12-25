-- Settings panel (Esc > Options > AddOns > Bloody Screen), built on Blizzard's
-- Settings API. Built from ADDON_LOADED inside a pcall: if the API differs on
-- this client, the addon still works (defaults, /bs test, /bs reset).
-- Mirrors the original's settings: trigger, timer, max splatters, splatter
-- size, drawing area (the original's draggable corners become width/height in %),
-- plus "avoid the centre", the raid / battleground switches and the energy bar.

local _, ns = ...
local category
local optionVariables = {}

function ns.BuildOptions()
    optionVariables = {}
    BloodyScreenForeverDBChar = BloodyScreenForeverDBChar or {}
    local layout
    category, layout = Settings.RegisterVerticalLayoutCategory("Bloody Screen")

    local function Setting(key, name)
        local default = ns.DEFAULTS[key]
        local variable = "BloodyScreenForever_" .. key
        optionVariables[#optionVariables + 1] = variable
        -- Proxy settings follow ns.db when the active scope changes. The
        -- panel is notified by ns.RefreshOptions rather than rebuilt here.
        return Settings.RegisterProxySetting(category, variable, type(default), name, default,
            function() return ns.db and ns.db[key] end,
            function(value) if ns.db then ns.db[key] = value end end)
    end

    local function Slider(key, name, tooltip, lo, hi, step, fmt, onChange)
        local s = Setting(key, name)
        local opts = Settings.CreateSliderOptions(lo, hi, step)
        opts:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(v) return fmt:format(v) end)
        Settings.CreateSlider(category, s, opts, tooltip)
        if onChange then s:SetValueChangedCallback(function() onChange() end) end
    end

    local function Header(title)
        if layout and CreateSettingsListSectionHeaderInitializer then
            layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(title))
        end
    end

    -- Settings scope -------------------------------------------------------
    Header("Settings scope")
    local characterScope = Settings.RegisterAddOnSetting(category,
        "BloodyScreenForever_useCharacterSettings", "useCharacterSettings",
        BloodyScreenForeverDBChar, "boolean", "Use character-specific settings", false)
    Settings.CreateCheckbox(category, characterScope,
        "Copy the current account-wide settings to this character. Unchecking warns before resetting to global settings.")
    optionVariables[#optionVariables + 1] = "BloodyScreenForever_useCharacterSettings"
    characterScope:SetValueChangedCallback(function()
        if ns.updatingCharacterScope then return end
        if ns.CharacterSettingsChanged then ns.CharacterSettingsChanged() end
    end)
    function ns.SetCharacterScopeCheckbox(value)
        if not characterScope.SetValue then return end
        ns.updatingCharacterScope = true
        characterScope:SetValue(value)
        ns.updatingCharacterScope = false
    end

    -- Blood splatters ------------------------------------------------------
    Header("Blood splatters")
    local mode = Setting("mode", "Trigger")
    Settings.CreateDropdown(category, mode, function()
        local c = Settings.CreateControlTextContainer()
        for _, m in ipairs(ns.MODES) do c:Add(m[1], m[2]) end
        return c:GetData()
    end, "Automatic: combo points for rogues (and druids in cat form), crits that fade after the timer for everyone else. With character-specific settings off, settings are shared across your characters; when on, this character's copy is used.\nCombo points: one splatter per combo point.\nCrits: your target is taking a beating. While you're in combat, every critical hit it takes splatters, whoever landed it (you, your pet, your group), hidden when combat ends or after the timer.")
    mode:SetValueChangedCallback(function() ns.ClearNow() end)

    Slider("timer", "Hide the splatters after", "For the crit timer triggers (the original: 10 s).", 1, 60, 1, "%d s")
    Slider("max", "Maximal number of splatters", "Most splatters on screen at once.", 1, 20, 1, "%d", ns.ApplyLayout)
    Slider("sizePct", "Splatter size", "Splatter size as a share of the screen height (the original: about 35%). Each splatter varies a little around it.", 5, 100, 1, "%d%%")
    Slider("areaW", "Drawing area width", "Splatters are placed inside a centred area this share of the screen width.", 10, 100, 5, "%d%%", ns.ApplyLayout)
    Slider("areaH", "Drawing area height", "Splatters are placed inside a centred area this share of the screen height.", 10, 100, 5, "%d%%", ns.ApplyLayout)
    local avoidCentre = Setting("avoidCentre", "Avoid the centre")
    Settings.CreateCheckbox(category, avoidCentre,
        "Keep splatters off the centre of the screen (about 20% around your character).")
    avoidCentre:SetValueChangedCallback(function()
        if ns.ApplyLayoutMode then ns.ApplyLayoutMode() end
    end)
    local function ZoneCheck(key, name, tooltip)
        local s = Setting(key, name)
        Settings.CreateCheckbox(category, s, tooltip)
        s:SetValueChangedCallback(function() ns.RecheckZone() end)
    end
    ZoneCheck("offInRaids", "Disable in raids",
        "No blood splatters inside raid instances. The energy bar stays.")
    ZoneCheck("offInBattlegrounds", "Disable in battlegrounds",
        "No blood splatters inside battlegrounds and arenas. The energy bar stays.")
    ZoneCheck("offInGroups", "Disable in groups",
        "No blood splatters in any group (party, raid, or open-world). The energy bar stays.")
    local sound = Setting("sound", "Sound on splat")
    Settings.CreateDropdown(category, sound, function()
        local c = Settings.CreateControlTextContainer()
        for _, p in ipairs(ns.SOUND_PRESETS) do c:Add(p[1], p[2]) end
        return c:GetData()
    end, "A short sound each time a splatter appears. Plays at the game's master sound volume.")
    if layout and CreateSettingsButtonInitializer then
        layout:AddInitializer(CreateSettingsButtonInitializer("Sound", "Listen",
            function() ns.PlaySplatSound() end, "Play the selected sound once.", true))
    end
    if layout and CreateSettingsButtonInitializer then
        layout:AddInitializer(CreateSettingsButtonInitializer("Preview", "Test",
            function() ns.Test() end, "Show all splatters for a few seconds (same as /bs test).", true))
    end
    if layout and CreateSettingsButtonInitializer then
        layout:AddInitializer(CreateSettingsButtonInitializer("Move / Position", "Move",
            function() ns.ToggleLayoutMode() end, "Show layout outlines and drag the energy bar vertically.", true))
    end

    -- Energy bar -----------------------------------------------------------
    Header("Energy bar")
    local function Check(key, name, tooltip)
        local s = Setting(key, name)
        Settings.CreateCheckbox(category, s, tooltip)
        s:SetValueChangedCallback(function() ns.ApplyBar() end)
    end
    local function Pct(key, name, tooltip)
        local s = Setting(key, name)
        local opts = Settings.CreateSliderOptions(0, 1, 0.05)
        opts:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(v) return ("%d%%"):format(v * 100 + 0.5) end)
        Settings.CreateSlider(category, s, opts, tooltip)
        s:SetValueChangedCallback(function() ns.ApplyBar() end)
    end
    Check("bar", "Show energy bar",
        "A small translucent bar for your energy (or rage, mana...) under your character, with combo points below it.")
    Check("barHideFull", "Hide when idle out of combat",
        "Hide the bar out of combat while your power is at rest (energy or mana full, rage empty) and you have no combo points.")
    Slider("barY", "Position", "Distance below the screen centre.", ns.BAR_Y_MIN, ns.BAR_Y_MAX, 5, "%d px", ns.ApplyBar)
    Pct("barAlphaCombat", "Opacity in combat", "How visible the energy bar and combo points are in combat.")
    Pct("barAlphaIdle", "Opacity out of combat", "How visible the energy bar and combo points are out of combat.")

    Settings.RegisterAddOnCategory(category)
end

function ns.RefreshOptions()
    if not Settings.NotifyUpdate then return end
    for _, variable in ipairs(optionVariables) do
        Settings.NotifyUpdate(variable)
    end
end

-- Returns true if the panel opened.
function ns.OpenOptions()
    if not category then return false end
    return (pcall(Settings.OpenToCategory, category:GetID()))
end
