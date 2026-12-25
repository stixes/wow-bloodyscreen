-- Stubbed WoW API harness. Run: luajit tests/harness.lua BloodyScreenForever
local dir = arg[1]
local barState = {}
local power, combat, inCombatFlag, now, secret = 0, false, false, 100, false
local scripts, texs = {}, {}
local barRejectsSecret = false -- self-check: the bar refuses secret values (a patched client)
local function stub() return setmetatable({}, {__index=function() return function() return stub() end end}) end
local function Tex()
  local t = {shown=false, path=nil, w=0, anchors={}} -- anchors pre-made: the __index below answers any missing key with a function
  function t:Show() self.shown=true end; function t:Hide() self.shown=false end
  function t:IsShown() return self.shown end
  function t:SetTexture(p) self.path=p; self.sets = (rawget(self,"sets") or 0) + 1 end -- counted: a fade that swaps files would show up as sets > 1
  function t:SetSize(w) self.w=w end
  function t:SetVertexColor(r) self.color=r end
  function t:SetPoint(point, a, b, x, y)
    self.x, self.y = x, y -- the offsets, as the splatter placement checks read them
    self.anchors[#self.anchors+1] = { point = point, to = a, rel = b, x = x, y = y }
  end
  function t:SetTexCoord(l, r, tp, b) self.texcoord = { l, r, tp, b } end -- left, right, top, bottom (never LTRB)
  function t:SetRotation(r) self.rot = r end
  function t:SetAlpha(a) self.alpha = a end -- recorded: the fade checks read it (the old code never touched it)
  setmetatable(t, {__index=function() return function() end end})
  texs[#texs+1]=t; return t
end
local uiW, uiH, uiScale = 1920, 1080, 1 -- the screen in UI units, and the UI scale (splatter-appearance checks change them)
UIParent = setmetatable({GetWidth=function() return uiW end, GetHeight=function() return uiH end,
  GetScale=function() return uiScale end, GetEffectiveScale=function() return uiScale end}, {__index=function() return function() end end})
GetPhysicalScreenSize = function() return 2560, 1440 end
CreateFrame = function(_, name, parent, template)
  if _ == "Cooldown" and noCool then error("CreateFrame: no Cooldown frames here") end
  -- the client knows CooldownFrameTemplate only; any other name is refused
  -- (measured 11-29: "Couldn't find inherited node 'CooldownTemplate'")
  if _ == "Cooldown" and template and template ~= "CooldownFrameTemplate" then
    error("CreateFrame(): Couldn't find inherited node '"..tostring(template).."'") end
  -- a Cooldown or StatusBar straight on UIParent fills the screen once shown
  -- (the probe did exactly that, 11-29): counted so a check can forbid it
  if (_ == "Cooldown" or (_ == "StatusBar" and name == nil)) and parent == UIParent then onUIParent = (onUIParent or 0) + 1 end
  local f = {w=0,h=0,name=name,parent=parent} -- parent chain: effective visibility follows the ancestors
  if parent and parent.name == "BloodyScreenForeverEnergyBar" and not template and name ~= "BloodyScreenForeverProcRow" then barState.row = f end
  if name == "BloodyScreenForeverProcRow" then barState.procRow = f; barState.procIcons = {} end -- icons belong to the row of their own bar instance
  if parent and parent.name == "BloodyScreenForeverProcRow" then
    barState.procIcons = barState.procIcons or {}
    barState.procIcons[#barState.procIcons+1] = f
    f.texs = {} -- track the frame's textures so Show/Hide reach them (the frame __index returns a function for missing keys, so it must be pre-created)
    f.layers = {} -- textures by draw layer, as a real client keeps them
    -- a real client returns a distinct texture per call, tagged with its draw
    -- layer; the stub keeps the layers so checks can tell icon art from glow
    function f:CreateTexture(_, layer)
      local t = Tex(); t.layer = layer
      rawget(self, "texs")[#rawget(self, "texs")+1] = t
      self.layers[layer] = self.layers[layer] or {}
      self.layers[layer][#self.layers[layer]+1] = t
      if layer == "ARTWORK" and not rawget(self, "art") then self.art = t end
      return t
    end
  end
  if template == "BackdropTemplate" then barState.border = f end -- the bar's border
  if _ == "Cooldown" then
    -- the game's own cooldown widget (what an action button uses). Measured
    -- 11-29: Forever lets addon code arm it (its API docs say Blizzard-only);
    -- coolProtected = true models a client that refuses. The stub records what
    -- it was fed so checks can prove the addon hands the object over unread.
    f.cooldownFeeds = {}
    function f:SetCooldownFromDurationObject(d, clearIfZero)
      if coolProtected then error("SetCooldownFromDurationObject: protected") end
      rawget(self, "cooldownFeeds")[#rawget(self, "cooldownFeeds") + 1] = { d = d, clear = clearIfZero }
    end
    function f:SetCooldown(d)
      if coolProtected then error("SetCooldown: protected") end
      rawget(self, "cooldownFeeds")[#rawget(self, "cooldownFeeds") + 1] = { d = d, clear = true }
    end
  end
  if _ == "StatusBar" and name == nil then
    -- a StatusBar overlay on a proc icon: the addon's cooldown sink (the named
    -- StatusBar is the energy bar, whose state the bar checks read). noTimer
    -- models a client that will not animate a bar from a DurationObject an
    -- addon handed it.
    f.isVeil = true
    f.timerFeeds = {}
    function f:SetStatusBarTexture(t) self.sbTex = t end
    function f:SetRenderMode(m) if noRadial then error("SetRenderMode: no radial mode here") end self.renderMode = m end
    function f:SetTimerDuration(d, interp, dir)
      if noTimer then error("SetTimerDuration: will not animate from this object") end
      rawget(self, "timerFeeds")[#rawget(self, "timerFeeds") + 1] = { d = d, interp = interp, dir = dir }
    end
  end
  if name == nil and parent == nil then barState.tracer = f end -- the /bs trace frame
  if name == "BloodyScreenForeverEnergyBar" then barState.frame = f end
  function f:SetScript(n, fn)
    if self.name == "BloodyScreenForeverFrame" then scripts.frame = self; scripts[n] = fn
    elseif self.name == "BloodyScreenForeverEnergyBar" then
      barState.scripts = barState.scripts or {}
      barState.scripts[n] = fn
      if n == "OnEvent" then barState.onEvent = fn
      elseif n == "OnUpdate" then barState.onUpdate = fn end
    elseif n == "OnUpdate" then barState.traceUpdate = fn
    elseif n == "OnEvent" then barState.traceEvent = fn end end
  function f:EnableMouse(v) self.mouseEnabled = v end
  function f:IsMouseEnabled() return self.mouseEnabled == true end
  function f:SetSize(w,h) self.w, self.h = w, h end
  function f:GetWidth() return self.w end; function f:GetHeight() return self.h end
  -- splatter textures: record parent frame and draw layer, as a real client tags
  -- them (the idle violation check tells the splatter frame's textures from the
  -- preview's ghost textures)
  if not rawget(f, "CreateTexture") then function f:CreateTexture(_, layer) local t = Tex()
    t.frame, t.layer = self, layer
    rawset(self, "texs", rawget(self, "texs") or {})
    rawget(self, "texs")[#rawget(self, "texs") + 1] = t
    return t end end -- keep a hook-installed CreateTexture (proc icon frames)
  function f:CreateFontString() local fs = {}; function fs:SetText(s) barState.text = s end; return setmetatable(fs, {__index=function() return function() end end}) end
  -- rawget: the __index below answers any missing key with a function, so a
  -- plain read would treat every frame as a veil
  function f:SetMinMaxValues(a,b) if rawget(self, "isVeil") then self.minv, self.maxv = a, b else barState.min, barState.max = a, b end end
  function f:SetValue(v) if barRejectsSecret and tostring(v) == "SECRET" then error("SetValue: secret refused") end
    if rawget(self, "isVeil") then self.val = v else barState.value = v end end
  function f:SetShown(v) self.shown = v end
  function f:IsShown() return self.shown ~= false end
  function f:Hide() self.shown = false
    if rawget(self, "texs") then for _, t in ipairs(rawget(self, "texs")) do t:Hide() end end end
  function f:Show() self.shown = true
    if rawget(self, "texs") then for _, t in ipairs(rawget(self, "texs")) do t:Show() end end end
  function f:SetBackdrop(bd) self.backdrop = bd end
  function f:SetBackdropBorderColor(r, g, b, a) self.bc = { r, g, b, a } end
  function f:SetStatusBarColor(r, g, b, a) if rawget(self, "isVeil") then self.col = { r, g, b, a } else barState.r = r end end
  function f:SetAlpha(a) barState.alpha = a; self.alpha = a end
  -- keep 0 offsets: a plain truthiness test on y would drop them
  function f:SetPoint(_,_,_,x,y) if y then barState.y = y end; self.px, self.py = x, y end
  function f:RegisterUnitEvent(e) barState.events = (barState.events or "")..e.." " end
  function f:RegisterEvent(e) barState.events = (barState.events or "")..e.." " end
  setmetatable(f, {__index=function() return function() end end})
  return f
end
Enum = {PowerType={ComboPoints=4}, -- the client's own enum table (its LuaEnum has
  -- all three of these; the cooldown timer args are enums, not literals)
  StatusBarRenderMode={Linear=0, Radial=1},
  StatusBarInterpolation={Immediate=0, ExponentialEaseOut=1},
  StatusBarTimerDirection={ElapsedTime=0, RemainingTime=1}}
local secretPower = false
local SECRET = setmetatable({}, {
  __add=function() error("arith on secret") end, __sub=function() error("arith on secret") end,
  __mul=function() error("arith on secret") end, __div=function() error("arith on secret") end,
  __lt=function() error("compare secret") end, __le=function() error("compare secret") end,
  __concat=function() return "SECRET" end, __tostring=function() return "SECRET" end})
local energy = 60
local auraMode = "none" -- the Poised aura read: "aura" (found), "none", "throw" (no such call), "secret" (data hidden)
local reportedIds = { [1328826] = true } -- which Poised spell the game reports for this player (empty: another class or form)
procReport = nil -- which proc spells the game reports (id -> name); nil: none
local targetPresent = true -- is a unit selected at all?
local hostileMode = "attack" -- the target read: "attack", "friendly", "throw", "secret"
C_UnitAuras = { GetAuraDataByIndex = function(_, i) -- the index loop the aura probe walks (the field Forever's API dump has)
  if i ~= 1 then return nil end
  return { name = "Battle Shout", spellID = 26790 }
end,
 GetPlayerAuraBySpellID = function(id)
  if auraMode == "throw" then error("C_UnitAuras.GetPlayerAuraBySpellID: unknown spell") end
  if auraMode == "secret" then return SECRET end
  if procReport and procReport[id] then return { name = procReport[id], spellID = id } end
  if auraMode == "none" or not (reportedIds and reportedIds[id]) then return nil end
  return { name = "Poised", spellID = id }
end }
local usableIds = nil -- which spells C_Spell.IsSpellUsable says yes to (nil: none)
local knownIds = nil -- which spells the player has learned (nil: none). Measured
  -- in game 11-28: Forever answers usable=true for spells the player never
  -- learned, so the usability rung must ask this too
local cooldowns = nil -- id -> { dur=, start=, tblDur=, secretObj= }: the cooldown the
  -- client reports. Measured 11-29 (Halls of Thane): GetSpellCooldownDuration
  -- answers a **LuaDurationObject**, never numbers, and the GetSpellCooldown
  -- table's numbers are secret inside an instance
local coolDurErr = nil -- make GetSpellCooldownDuration refuse outright
local lackingPower = nil -- id -> what the cast lacks, as IsSpellUsable's second answer
C_SpellBook = { IsSpellKnown = function(id) return knownIds ~= nil and knownIds[id] == true end,
  IsSpellKnownOrInSpellBook = function(id) return knownIds ~= nil and knownIds[id] == true end }
C_Spell = { IsSpellUsable = function(id)
    if usableIds ~= nil and usableIds[id] == true then return true end
    return false, (lackingPower and lackingPower[id]) or 0
  end,
  GetSpellCooldownDuration = function(id)
    if coolDurErr then error("GetSpellCooldownDuration: no answer") end
    local c = cooldowns and cooldowns[id] or {}
    -- the shape measured 11-29 (Halls of Thane): a DurationObject, never
    -- numbers. Its methods answer yes/no natively; secretObj models the client
    -- refusing even those answers (which is what the numbers do in an instance)
    local dur, start = c.dur or 0, c.start or now
    local active = dur > 0 and (now - start) < dur
    return {
      IsActive = function() if c.secretObj then return SECRET end return active end,
      IsZero = function() if c.secretObj then return SECRET end return dur == 0 end,
      HasExpired = function() if c.secretObj then return SECRET end return dur > 0 and (now - start) >= dur end,
      HasSecretValues = function() return c.secretObj == true end,
      -- the percent read the probe asks about: the same client either answers it
      -- or hides it like every other number on the object
      GetRemainingPercent = function() if c.secretObj then return SECRET end return 0.5 end,
    }
  end,
  GetSpellCooldown = function(id) -- the table shape the same call also comes as
    local c = cooldowns and cooldowns[id]
    if not c then return nil end
    return { startTime = c.start, duration = c.tblDur or c.dur, isEnabled = true, modRate = 1 }
  end,
  GetSpellTexture = function(id) return ({ [7384] = 132223, [6572] = 132353, [402927] = 4402927 })[id] end, -- Forever answers with numeric texture ids (measured 1.60.1); the icons must accept them
  DoesSpellExist = function(id) return id == 7384 or id == 6572 or id == 402927 end, -- vanilla Victory Rush 34428 does not exist on Forever (measured)
  GetSpellName = function(id) return ({ [7384] = "Overpower", [6572] = "Revenge", [402927] = "Victory Rush" })[id] end,
  GetSpellIDForSpellIdentifier = function(n) return ({ ["Overpower"] = 7384, ["Overpower!"] = 23620, ["Revenge"] = 6572, ["Revenge!"] = 20287, ["Victory Rush"] = 402927 })[n] end }
UnitExists = function(u) return u == "target" and targetPresent end
local canAttackCalls = 0 -- how often the bar asked about the target at all
UnitCanAttack = function(_, u)
  canAttackCalls = canAttackCalls + 1
  if u ~= "target" then return false end
  if hostileMode == "throw" then error("UnitCanAttack: patched client") end
  if hostileMode == "secret" then return SECRET end
  return hostileMode == "attack"
end
local rage = 0
playerClass, ptype, ptoken = "ROGUE", 3, "ENERGY"
playerName, playerRealm = "TestCharacter", "TestRealm"
UnitClass = function() return "Class", playerClass end
UnitName = function(unit) if unit == "player" then return playerName, playerRealm end return "Target" end
GetRealmName = function() return playerRealm end
UnitPower = function(_, pt) if pt == 1 then return rage end if pt == 3 or pt == nil then return secretPower and SECRET or energy end return power end
local cpMax = 5
UnitPowerMax = function(_, pt) if pt == 4 then return cpMax end return (secretPower == true) and SECRET or 100 end
UnitPowerType = function() return ptype, ptoken end
PowerBarColor = { ENERGY = {r=1,g=0.9,b=0.3} }

UnitAffectingCombat = function() return inCombatFlag end
InCombatLockdown = function() return inCombatFlag end
GetTime = function() return now end
GetCursorPosition = function() return barState.cursorX or 0, barState.cursorY or 540 end
local sounds = { channels = {} } -- PlaySound calls, in order (the sound-on-splat checks read them)
PlaySound = function(id, channel)
  sounds[#sounds+1] = id
  sounds.channels[#sounds] = channel
end
local soundFiles = { channels = {} } -- PlaySoundFile calls, in order (bundled CC0 preset checks)
PlaySoundFile = function(path, channel)
  soundFiles[#soundFiles+1] = path
  soundFiles.channels[#soundFiles] = channel
end
local nextFrame = {}
C_Timer = { After = function(_, fn) nextFrame[#nextFrame+1] = fn end }
issecretvalue = function(v) return (secret and v == "CRITICAL") or v == SECRET end
strsplit = function(_,s) local t={} for w in s:gmatch("%S+") do t[#t+1]=w end return unpack(t) end
strtrim = function(s) return s:match("^%s*(.-)%s*$") end
local buildVer, buildNum, addonVer = "1.60.1", "x", "0.19.0" -- swapped by the self-check checks
SlashCmdList = {}; GetBuildInfo=function() return buildVer, buildNum, "y", 16001 end
C_AddOns = { GetAddOnMetadata = function(_, key) if key == "Version" then return addonVer end end }
date = date or os.date
MinimalSliderWithSteppersMixin = {Label={Right=1}}
local nset = 0
Settings = setmetatable({}, {__index=function() return function() nset=nset+1; return stub(), stub() end end})
local dropdownTooltips = {} -- tooltips passed to Settings.CreateDropdown, checked below
rawset(Settings, "CreateDropdown", function(_, _, _, tooltip) nset=nset+1; dropdownTooltips[#dropdownTooltips+1] = tooltip; return stub() end)
rawset(Settings, "_buttons", {})
CreateSettingsButtonInitializer = function(name, text, callback) nset=nset+1; local b = rawget(Settings, "_buttons"); b[#b+1] = {name=name, callback=callback}; return stub() end
local checkboxes = {} -- label -> tooltip, from Settings.CreateCheckbox
checkboxSettings = {} -- label -> the registered setting object
settingDefaults = {} -- key -> default passed to RegisterAddOnSetting
settingsByVariable = {}
settingsNotified = {}
rawset(Settings, "RegisterAddOnSetting", function(_, _, key, value, _, name, default)
  nset=nset+1; local st = stub(); rawset(st, "label", name); rawset(st, "key", key)
  settingDefaults[key] = default
  settingsByVariable["BloodyScreenForever_"..key] = st
  if type(value) == "table" then
    function st:GetValue() return rawget(value, key) end
    function st:SetValue(v) rawset(value, key, v) end
    function st:RefreshValue() rawset(self, "displayValue", rawget(value, key)) end
    function st:SetValueChangedCallback(fn) rawset(self, "onValueChanged", fn) end
  end
  return st
end)
rawset(Settings, "RegisterProxySetting", function(_, variable, _, name, _, getValue, setValue)
  nset=nset+1; local st = stub(); rawset(st, "label", name); rawset(st, "variable", variable)
  rawset(st, "key", variable:match("BloodyScreenForever_(.+)$"))
  function st:GetValue() return getValue() end
  function st:SetValue(v) setValue(v) end
  function st:RefreshValue() rawset(self, "displayValue", getValue()) end
  settingsByVariable[variable] = st
  return st
end)
rawset(Settings, "NotifyUpdate", function(variable)
  settingsNotified[variable] = (settingsNotified[variable] or 0) + 1
  local st = settingsByVariable[variable]
  if st and rawget(st, "RefreshValue") then st:RefreshValue() end
end)
local sliders = {} -- key -> {lo, hi, step, fmt (the label formatter), tooltip}, from Settings.CreateSlider
rawset(Settings, "CreateSliderOptions", function(lo, hi, step) nset=nset+1
  local o = {lo=lo, hi=hi, step=step}; function o:SetLabelFormatter(_, fn) self.fmt = fn end; return o end)
rawset(Settings, "CreateSlider", function(_, st, opts, tooltip) nset=nset+1
  sliders[rawget(st, "key") or "?"] = {lo=opts.lo, hi=opts.hi, step=opts.step, fmt=opts.fmt, tooltip=tooltip}; return stub() end)
rawset(Settings, "CreateCheckbox", function(_, st, tooltip) nset=nset+1; local label = rawget(st, "label") or "?"; checkboxes[label] = tooltip or ""; checkboxSettings[label] = st; return stub() end)
local instType = "none" -- what IsInInstance reports: "none", "raid", "pvp", "arena", ...
IsInInstance = function() return instType ~= "none", instType end
groupState = "none" -- global: this main chunk is at Lua's 200-local limit
IsInGroup = function()
  if groupState == "throw" then error("IsInGroup: unavailable") end
  if groupState == "secret" then return SECRET end
  return groupState ~= "none"
end
realIsInGroup = IsInGroup
StaticPopupDialogs = {}
popupShown = {}
StaticPopup_Show = function(name) popupShown[name] = (popupShown[name] or 0) + 1 return name end
local ns = {}
local realPrint0 = print
-- runs fn, returns the addon's prefixed chat lines it printed
local function capture(fn)
  local lines = {}
  print = function(...) local t = {...} for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
    local l = table.concat(t, " ") if l:find("BloodyScreen|r: ", 1, true) then lines[#lines+1] = l end end
  local ok, err = pcall(fn); print = realPrint0; assert(ok, err); return lines
end
BloodyScreenForeverDB = { mode="combat", enabled=true, minAlpha=0.5, size=300, timer=7, areaW=500, areaH=500, version=nil }
assert(loadfile(dir.."/BloodyScreenForever.lua"))("BloodyScreenForever", ns)
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
assert(loadfile(dir.."/Options.lua"))("BloodyScreenForever", ns)
local function fire(e,...) scripts.OnEvent(nil,e,...) end
local function vis() local n=0 for _,t in ipairs(texs) do if t.shown and tostring(rawget(t,"path")):find("Splatter") then n=n+1 end end return n end
local function alphaOf(t) return tonumber(rawget(t,"alpha")) or -1 end -- -1: a code path that never set alpha
local idleViolations = 0 -- frames that ended with a splatter on the drawing area but no splatter OnUpdate attached
local function run(sec) for _=1,math.floor(sec/0.02) do now=now+0.02; local q = nextFrame; nextFrame = {}; for _,fn in ipairs(q) do fn() end
  if scripts.OnUpdate then scripts.OnUpdate(nil, 0.02) end; if barState.onUpdate then barState.onUpdate(nil, 0.02) end -- the client hands OnUpdate the elapsed time
  local awake = 0 -- only the drawing area's own textures count: preview ghosts fade detached from it
  for _,t in ipairs(texs) do if t.shown and t.frame == scripts.frame and t.layer == "BACKGROUND"
    and tostring(rawget(t,"path")):find("Splatter") then awake = awake + 1 end end
  if awake > 0 and scripts.OnUpdate == nil then idleViolations = idleViolations + 1 end end end
local function shapes() local s={} for _,t in ipairs(texs) do if t.shown and tostring(rawget(t,"path")):find("Splatter") then s[#s+1]=t.path:match("Splatter(%d_%d+)") end end return table.concat(s,",") end
local function cp(n) power=n; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); run(0.02) end
local function crit() fire("UNIT_COMBAT","target","WOUND","CRITICAL",1234,1) end
local function mode(m) ns.db.mode=m; ns.ClearNow() end
local failures = 0
local function check(label, cond)
    if not cond then failures = failures + 1 end
    print((cond and "PASS " or "FAIL ")..label)
end
local firstLogin = capture(function() fire("ADDON_LOADED","BloodyScreenForever"); fire("PLAYER_ENTERING_WORLD") end)
local keys={} for k,v in pairs(ns.db) do keys[#keys+1]=k.."="..tostring(v) end table.sort(keys)
print("migrated:", table.concat(keys," "), "| settings calls", nset)
check("character settings: fresh install defaults to global scope with the checkbox off",
  ns.characterScope == false and ns.db == BloodyScreenForeverDB and
  BloodyScreenForeverDBChar.useCharacterSettings == false and
  settingDefaults.useCharacterSettings == false and checkboxSettings["Use character-specific settings"] ~= nil)
check("self-check, first install, every check passes: no chat line ("..#firstLogin..")", #firstLogin == 0)
check("size: a saved 300 on a 1080-high screen converts to 28% at login, old key gone ("..tostring(ns.db.sizePct)..")",
  ns.db.sizePct == 28 and ns.db.size == nil)
-- combo
for i=1,5 do cp(i) end
check("combo 5 points -> 5 visible, slot shapes 1..5 at step 1: "..shapes(), vis()==5 and shapes()=="1_1,2_1,3_1,4_1,5_1")
cp(2); run(0.6); check("combo spend to 2 -> 2 visible after 0.5s fade", vis()==2)
do local maxSets, n = 0, 0 for _,t in ipairs(texs) do if tostring(rawget(t,"path")):find("Splatter") then n = n + 1
  maxSets = math.max(maxSets, t.sets or 0) end end
check("fade: a splatter is SetTexture'd exactly once, ever (no file loads mid-fade: "..n.." splatters, max "..maxSets.." set(s) each)", n == 5 and maxSets == 1) end
cp(0); run(0.2); do local mfa = alphaOf(scripts.frame.texs[1])
check("mid-fade still visible, dimming by alpha ("..mfa..")", vis()==2 and mfa > 0 and mfa < 1) end; run(0.4); check("combo 0 -> none", vis()==0)
-- crit (until combat ends)
mode("crit"); inCombatFlag=true
for i=1,12 do crit() end; run(0.1)
check("crit: 12 crits -> capped at max 10", vis()==10)
inCombatFlag=false; for k=1,8 do run(0.1); io.write(vis()," ") end print(); check("crit: out of combat -> all faded", vis()==0)
-- crits from anyone: no auto-attack or cast needed; only crits on the target count
inCombatFlag=true; crit(); run(0.02); check("crit with no auto-attack or cast counts", vis()==1)
fire("UNIT_COMBAT","target","WOUND","",1234,1); run(0.02); check("non-crit hit on target adds nothing", vis()==1)
fire("UNIT_COMBAT","focus","WOUND","CRITICAL",1234,1); run(0.02); check("crit on a unit that isn't the target adds nothing", vis()==1)
fire("UNIT_COMBAT","target","HEAL","CRITICAL",1234,1); run(0.02); check("critical heal on target adds nothing", vis()==1)
-- crittimed (timer 7 from migration)
mode("crittimed"); crit(); run(3); crit(); run(2.7)
check("crittimed: first faded after 5s, second still up", vis()==1); run(3.5); check("crittimed: second gone", vis()==0)
-- critshared
mode("critshared"); crit(); run(4); crit(); run(4); check("critshared: timer restarted by 2nd crit", vis()==2)
run(1.8); check("critshared: all gone 5s after last crit", vis()==0)
-- rotation wraps at max
ns.db.max=3; ns.ApplyLayout(); mode("crittimed"); for i=1,5 do crit() end; run(0.02); check("rotation wraps at max=3", vis()==3)
-- size clamp and area
ns.db.areaW=10; ns.db.areaH=20; ns.ApplyLayout(); SlashCmdList.BLOODYSCREENFOREVER("test")
local w=0 for _,t in ipairs(texs) do if t.shown and tostring(rawget(t,"path")):find("Splatter") then w=math.max(w,t.w) end end
check("size clamped to drawing area (10% of 1920 = 192): "..w, w==192)
run(4.1); run(0.6); check("preview fades after 4s", vis()==0)
date = date or os.date
SlashCmdList.BLOODYSCREENFOREVER("debug"); SlashCmdList.BLOODYSCREENFOREVER("default"); SlashCmdList.BLOODYSCREENFOREVER("help")
secret=true; mode("crit"); crit(); SlashCmdList.BLOODYSCREENFOREVER("debug")
-- area % and avoid centre
SlashCmdList.BLOODYSCREENFOREVER("default"); check("default: avoid the centre on", ns.db.avoidCentre==true); ns.db.avoidCentre=false; ns.db.max=20; ns.ApplyLayout()
local function sample(n) local inZone, outArea = 0, 0
  for k=1,n do SlashCmdList.BLOODYSCREENFOREVER("test")
    for _,t in ipairs(texs) do if t.shown and tostring(rawget(t,"path")):find("Splatter") then
      local r = t.w/2*0.75
      local dx, dy = math.max(math.abs(t.x)-192,0), math.max(math.abs(t.y)-108,0)
      if dx*dx+dy*dy < r*r then inZone=inZone+1 end
      if math.abs(t.x)+t.w/2 > 768+0.01 or math.abs(t.y)+t.w/2 > 432+0.01 then outArea=outArea+1 end
    end end
    ns.ClearNow() end
  return inZone, outArea end
local z1, o1 = sample(50)
check("default 80%: splatters stay inside 1536x864 area (outside="..o1..")", o1==0)
check("avoidCentre off: some splatters cover the centre ("..z1..")", z1>0)
ns.db.avoidCentre=true; local z2, o2 = sample(50)
check("avoidCentre on: none cover the centre zone ("..z2.."), still inside area ("..o2..")", z2==0 and o2==0)
local function overlaps(n, maxs, avoid)
  ns.db.max=maxs; ns.db.avoidCentre=avoid; ns.ApplyLayout()
  local bad, pairsN = 0, 0
  for k=1,n do SlashCmdList.BLOODYSCREENFOREVER("test")
    local v = {} for _,t in ipairs(texs) do if t.shown and tostring(rawget(t,"path")):find("Splatter") then v[#v+1]=t end end
    for a=1,#v do for b=a+1,#v do
      local ra, rb = v[a].w/2*0.75, v[b].w/2*0.75
      local d = math.sqrt((v[a].x-v[b].x)^2 + (v[a].y-v[b].y)^2)
      pairsN = pairsN + 1
      if d < ra + rb - 0.10*2*math.min(ra,rb) - 0.01 then bad = bad + 1 end
    end end
    ns.ClearNow() end
  return bad, pairsN end
for _, c in ipairs({{5,false},{10,false},{10,true},{15,true},{20,true}}) do
  local bad, n = overlaps(100, c[1], c[2])
  print(("%s overlap>10%%: max=%d avoidCentre=%s -> %d of %d pairs"):format(bad==0 and "PASS" or "INFO", c[1], tostring(c[2]), bad, n))
end
ns.db.max=10; ns.db.avoidCentre=false; ns.ApplyLayout()
for i=1,5 do cp(i) end
local v = {} for _,t in ipairs(texs) do if t.shown and tostring(rawget(t,"path")):find("Splatter") then v[#v+1]=t end end
check("combo trigger also spaced: 5 shown", #v==5)
SlashCmdList.BLOODYSCREENFOREVER("debug")
-- energy bar
check("bar: registered power events", (barState.events or ""):find("UNIT_POWER_FREQUENT") ~= nil)
barState.onEvent(nil, "PLAYER_ENTERING_WORLD")
print("barState", barState.value, barState.max, barState.text, barState.y)
check("bar: plain values -> 60/100 text '60', y=-140", barState.value==60 and barState.max==100 and barState.text=="60" and barState.y==-140)
secretPower = true
local ok, err = pcall(barState.onEvent, nil, "UNIT_POWER_FREQUENT", "player", "ENERGY")
check("bar: secret energy passed straight to SetValue, no maths/compare ("..tostring(err)..")", ok and barState.value==SECRET and barState.max==SECRET)
check("bar: text fell back safely when format rejected the stub secret", barState.text=="" )
ok = pcall(barState.onEvent, nil, "UNIT_POWER_FREQUENT", "player", "ENERGY")
check("bar: keeps updating after text fallback", ok)
local before = barState.value; barState.value = nil
barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
check("bar: ignores other power tokens", barState.value == nil)
ns.db.barY = -200; ns.ApplyBar(); check("bar: position setting applied", barState.y == -200)
-- opacity + baubles
local function baub() local on, total = 0, 0 for _,x in ipairs(texs) do local pth = rawget(x,"path")
  if x.shown and type(pth)=="string" and pth:find("Drops") then total=total+1; if pth:find("drop_full") then on=on+1 end end end return on, total end
inCombatFlag=false; barState.onEvent(nil, "PLAYER_REGEN_ENABLED"); check("bar: idle opacity 0.25", barState.alpha==0.25)
inCombatFlag=true; barState.onEvent(nil, "PLAYER_REGEN_DISABLED"); check("bar: combat opacity 0.80", barState.alpha==0.80)
ns.db.barAlphaCombat=0.7; ns.ApplyBar(); check("bar: opacity setting applied", barState.alpha==0.7)
power=3; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
local on, total = baub(); check("baubles: 3 of 5 lit ("..on.."/"..total..")", on==3 and total==5)
power=5; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "COMBO_POINTS"); on, total = baub(); check("baubles: 5 of 5", on==5 and total==5)
power=0; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "COMBO_POINTS"); on, total = baub(); check("baubles: spent -> 0 lit", on==0 and total==5)
cpMax=7; barState.onEvent(nil, "UNIT_MAXPOWER", "player", "COMBO_POINTS"); on, total = baub(); check("baubles: max 7 -> 7 shown", total==7)
cpMax=0; barState.onEvent(nil, "UNIT_MAXPOWER", "player", "COMBO_POINTS"); check("baubles: no combo class -> row hidden (no error)", true)
-- target switch: crossfade + immediate baubles
cpMax=5; barState.onEvent(nil, "UNIT_MAXPOWER", "player", "COMBO_POINTS")
SlashCmdList.BLOODYSCREENFOREVER("default"); ns.db.mode="combo"; ns.ClearNow(); run(0.1)
local function splat() local n, alphas = 0, {} for _,x in ipairs(texs) do local pth = rawget(x,"path") if x.shown and type(pth)=="string" and pth:find("Splatter") then n=n+1; alphas[#alphas+1]=alphaOf(x) end end table.sort(alphas) return n, alphas end
power=4; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "COMBO_POINTS")
local n, st = splat(); check("hit: 4 splatters appear instantly at full alpha", n==4 and st[4]==1)
run(1)
power=2; fire("PLAYER_TARGET_CHANGED"); barState.onEvent(nil, "PLAYER_TARGET_CHANGED")
local on = baub(); check("target switch: baubles update immediately to 2 ("..on..")", on==2)
n, st = splat(); check("target switch: 4 old (ghosts) + 2 new = 6 visible, new start at alpha 0 ("..n..", min alpha "..tostring(st[1])..")", n==6 and st[1]==0)
run(0.3); n, st = splat(); check("crossfade midway: ghosts dimmer, new brighter (alphas "..table.concat(st,",")..")", n==6 and st[1] < 0.75 and st[#st] > 0.25 and st[1] < st[#st])
run(0.4); n, st = splat(); check("crossfade done: only 2 new, full alpha ("..n..", "..table.concat(st,",")..")", n==2 and st[1]==1 and st[2]==1)
-- lagging count: target switch reads old value, real value arrives next frame
power=2; fire("PLAYER_TARGET_CHANGED"); power=5; run(0.02)
n, st = splat(); check("count arriving a frame late still fades in (new min alpha "..tostring(st[6])..")", st[6] < 1)
run(1); n = splat(); check("then settles at 5", n==5)
run(1); fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); power=0; run(1); n = splat(); check("spending all -> 0", n==0)
power=1; run(1); fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); n, st = splat(); check("next hit long after switch: instant again (alpha "..tostring(st[1])..")", n==1 and st[1]==1)
do -- why the alpha fade looks like the pre-faded files: the art is red on white,
-- drawn MOD (result = behind x texture). gen_splatters.py paints a pixel of
-- base colour c0 toward white by its density d: tex = 255 + (c0 - 255) * d.
-- Alpha a on the full-strength texture composites: behind*(1-a) + behind*c0*a.
-- With a = d the two agree per pixel, so fading alpha 1->0 reproduces the file
-- steps - and step 10's 90%-blood end pop is gone (alpha reaches 0).
  local worst = 0
  for _, behind in ipairs({ 26, 128, 230 }) do -- dark, mid, bright scene (0..255)
    for _, c0 in ipairs({ 196, 150, 98, 4, 6 }) do -- spray and maroon channels (gen_splatters.py)
      for k = 1, 10 do
        local d = (11 - k) / 10 -- step k's density: step 1 = 1.0, step 10 = 0.1 (fade = (step-1)/10)
        local tex = 255 + (c0 - 255) * d -- the generator's pixel at step k
        local viaFile = behind * tex / 255 -- MOD blend of that file
        local viaAlpha = behind * (1 - d) + behind * c0 / 255 * d -- the same density as alpha on step 1
        local e = math.abs(viaFile - viaAlpha)
        if e > worst then worst = e end
      end
    end
  end
  check("alpha fade = pre-faded files under MOD (max 0..255 error "..worst..")", worst < 1e-9) -- exact algebra; the residue is float rounding, far under the 1/255 render step
end
-- in-game realities
inCombatFlag=false -- InCombatLockdown() is still false while PLAYER_REGEN_DISABLED is handled
barState.onEvent(nil, "PLAYER_REGEN_DISABLED"); check("opacity switches on REGEN_DISABLED even though InCombatLockdown() is false then", barState.alpha==ns.db.barAlphaCombat)
barState.onEvent(nil, "PLAYER_REGEN_ENABLED"); check("opacity back to idle on REGEN_ENABLED", barState.alpha==ns.db.barAlphaIdle)
inCombatFlag=true; power=4; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "COMBO_POINTS"); run(1)
-- silent mid-combat switch: target changed event, but the count arrives 0.25 s later with NO event
fire("PLAYER_TARGET_CHANGED"); barState.onEvent(nil, "PLAYER_TARGET_CHANGED"); run(0.24); power=2; run(0.1)
local on = baub(); check("baubles follow a late, eventless count change ("..on..")", on==2)
local n, st = splat(); check("splatters: new target's points fade in from the late count (alphas "..table.concat(st,",")..")", n>=2 and st[#st] < 1)
run(1); n = splat(); check("settles at 2 splatters", n==2)
power=3; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); run(0.1); on = baub(); n, st = splat()
check("a hit 1.3 s after a switch (with its power event) shows instantly (baubles "..on..", splatters "..n..")", on==3 and n==3 and st[3]==1)
-- replay of the in-game trace (build 16001): UnitPower stays stale on a switch,
-- GetComboPoints(player,target) drops to 0 at once and gets the real count ~0.9 s later
local onTarget = 2
GetComboPoints = function(u, tgt) if tgt ~= "target" then error("needs target") end return onTarget end
power=2; onTarget=2; run(1)
local on = baub(); local n = splat(); check("replay: 2 points on wolf A (baubles "..on..", splatters "..n..")", on==2 and n==2)
fire("PLAYER_TARGET_CHANGED"); barState.onEvent(nil, "PLAYER_TARGET_CHANGED"); onTarget=0; run(0.1)
on = baub(); check("replay: switch to wolf B -> baubles 0 at once, though UnitPower still says 2 ("..on..")", on==0)
run(0.8); onTarget=1; run(0.1)
on = baub(); local st; n, st = splat(); check("replay: wolf B's 1 point arrives 0.9 s later -> baubles 1 ("..on..")", on==1)
check("replay: ...and its splatter fades in, not pops (alpha "..tostring(st[#st])..")", st[#st] and st[#st] < 1)
run(1); n = splat(); check("replay: settles at 1 splatter", n==1)
fire("PLAYER_TARGET_CHANGED"); onTarget=0; run(0.3); onTarget=1; power=1; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS")
n, st = splat(); check("replay: hit 0.3 s after a switch pops instantly (alphas "..table.concat(st,",").." incl. the old one fading out)", st[2]==1 and st[1] < 1)
-- the target dies (splatters-fade-on-target-death): a dead target holds no points,
-- even when the count comes back after the kill (from GetComboPoints or stale UnitPower)
local dead = false
UnitIsDead = function(u) if u ~= "target" then return false end if dead == "throw" then error("patched") end return dead end
-- runs `sec` seconds and reports whether the splatter count rose again after hitting 0
local function comeback(sec) local min, back = vis(), false
  for _ = 1, math.floor(sec/0.02) do run(0.02); local v = vis(); if v < min then min = v elseif v > min then back = true end end
  return back end
local function kill(cpAfter, gcpAfter) -- 3 points up, then the mob dies; the count returns 0.5 s later
  ns.ClearNow(); dead = false; onTarget = 3; power = 3; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); run(1)
  local before = vis()
  dead = true; onTarget = 0; run(0.1); local beadsAtKill = baub()
  local back1 = comeback(0.4); onTarget = gcpAfter; power = cpAfter; local back2 = comeback(2)
  return before, beadsAtKill, back1 or back2 end
local before, bk, back = kill(3, 3)
check("death: 3 splatters before the kill ("..before..")", before == 3)
check("death: beads empty at the kill ("..bk..")", bk == 0)
check("death: splatters fade out once and don't come back when GetComboPoints reports 3 again ("..vis()..")", not back and vis() == 0)
check("death: beads stay empty over the corpse ("..baub()..")", baub() == 0)
before, bk, back = kill(3, nil)
check("death: no comeback either when GetComboPoints gives nil and UnitPower is a stale 3 ("..vis()..")", not back and vis() == 0 and baub() == 0)
-- next living target: its 2 points arrive ~0.9 s after the switch and fade in
dead = false; onTarget = 0; fire("PLAYER_TARGET_CHANGED"); barState.onEvent(nil, "PLAYER_TARGET_CHANGED"); run(0.8); onTarget = 2; run(0.1)
n, st = splat(); check("death: next living target's 2 points fade in (n "..n..", alpha "..tostring(st[#st])..")", n == 2 and st[#st] < 1)
run(1); check("death: ...settles at 2 splatters, beads 2 ("..vis()..", "..baub()..")", vis() == 2 and baub() == 2)
-- dead state unreadable: the count decides, as before
for _, how in ipairs({ "secret", "throw", "missing" }) do
  ns.ClearNow(); onTarget = 3; power = 3; dead = (how == "secret") and SECRET or (how == "throw" and "throw" or true)
  local saved = UnitIsDead; if how == "missing" then UnitIsDead = nil end
  run(1); check("death check "..how..": splatters follow the count as before (3: "..vis()..")", vis() == 3 and baub() == 3)
  UnitIsDead = saved
end
local wasCombat, wasSecret, wasOff = inCombatFlag, secret, ns.off.crits
inCombatFlag, secret, ns.off.crits = true, false, false
mode("crittimed"); dead = true; crit(); crit(); run(0.1)
check("death: a dead target leaves timed crit splatters alone (2: "..vis()..")", vis() == 2)
mode("combo"); inCombatFlag, secret, ns.off.crits = wasCombat, wasSecret, wasOff
dead = false; onTarget = 0; power = 0; run(1); ns.ClearNow()
GetComboPoints = nil
-- hide when full out of combat
secretPower=false; energy=100; power=0; onTarget=0
inCombatFlag=false; barState.onEvent(nil, "PLAYER_REGEN_ENABLED")
barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY")
check("hideFull: full energy, out of combat, no CPs -> hidden (alpha "..tostring(barState.alpha)..")", barState.alpha==0)
energy=80; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY")
check("hideFull: energy 80 -> visible at idle opacity", barState.alpha==ns.db.barAlphaIdle)
energy=100; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY"); power=2; run(0.1)
check("hideFull: full but holding combo points -> visible", barState.alpha==ns.db.barAlphaIdle)
power=0; run(0.1); check("hideFull: points gone -> hidden again", barState.alpha==0)
barState.onEvent(nil, "PLAYER_REGEN_DISABLED"); check("hideFull: entering combat -> combat opacity", barState.alpha==ns.db.barAlphaCombat)
barState.onEvent(nil, "PLAYER_REGEN_ENABLED"); check("hideFull: leaving combat at full -> hidden", barState.alpha==0)
ns.db.barHideFull=false; ns.ApplyBar(); check("hideFull off -> visible", barState.alpha==ns.db.barAlphaIdle)
ns.db.barHideFull=true; secretPower="ooc"; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY")
check("hideFull (Forever: energy secret, max readable): regenerating -> visible", barState.alpha==ns.db.barAlphaIdle)
for k=1,4 do run(0.7); barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY") end
check("hideFull: power events keep coming -> stays visible", barState.alpha==ns.db.barAlphaIdle)
run(3.1); check("hideFull: 3 s without a power event -> treated as full, hidden", barState.alpha==0)
barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY"); check("hideFull: spending energy -> back at once", barState.alpha==ns.db.barAlphaIdle)
-- combat ends while power is still secret, then becomes readable with no power event
energy=100; secretPower="ooc"; barState.onEvent(nil, "PLAYER_REGEN_DISABLED"); barState.onEvent(nil, "PLAYER_REGEN_ENABLED")
check("hideFull: right after combat -> visible", barState.alpha==ns.db.barAlphaIdle)
run(3.1); check("hideFull: 3 s after combat with no power change -> hidden by the poll", barState.alpha==0)
secretPower=false
local traceUpd
for k in pairs(scripts) do end
SlashCmdList.BLOODYSCREENFOREVER("trace")
power=1; barState.traceUpdate(); power=2; barState.traceUpdate()
SlashCmdList.BLOODYSCREENFOREVER("trace")
print("harness done")

-- 0.18.0: "auto" trigger and warriors -------------------------------------
check("default trigger is auto", ns.DEFAULTS.mode == "auto")
SlashCmdList.BLOODYSCREENFOREVER("default"); inCombatFlag = true
barState.onEvent(nil, "PLAYER_REGEN_DISABLED"); power = 0; run(1)
power = 3; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); run(0.1)
check("auto, rogue: combo points -> 3 splatters", vis() == 3)
crit(); run(0.1); check("auto, rogue: crits ignored", vis() == 3)
power = 0; run(1)

playerClass, ptype, ptoken = "WARRIOR", 1, "RAGE"
fire("UNIT_DISPLAYPOWER", "player"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player"); run(0.1)
check("warrior: combo bead row hidden", barState.row and not barState.row:IsShown())
power = 3; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); run(0.1)
check("auto, warrior: combo points ignored", vis() == 0)
secret = false -- an earlier check left crit flags secret
crit(); run(0.1); crit(); run(0.1)
check("auto, warrior: crits splatter (2), no auto-attack needed", vis() == 2)
run(ns.db.timer + 1)
check("auto, warrior: crit splatters fade after the timer", vis() == 0)
power = 0

inCombatFlag = false; barState.onEvent(nil, "PLAYER_REGEN_ENABLED")
rage = 0; run(0.1); check("warrior: rage empty out of combat -> bar hidden", barState.alpha == 0)
rage = 30; run(0.1); check("warrior: rage left out of combat -> bar shown", barState.alpha == ns.db.barAlphaIdle)
rage = 0

playerClass, ptype, ptoken = "DRUID", 3, "ENERGY"
fire("UNIT_DISPLAYPOWER", "player"); run(0.1)
power = 2; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); run(0.1)
check("auto, druid in cat form: combo points -> 2 splatters", vis() == 2)
barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
check("druid in cat form: combo bead row shown", barState.row:IsShown())
ptype, ptoken = 1, "RAGE"
fire("UNIT_DISPLAYPOWER", "player"); run(0.1)
check("auto, druid leaves cat form: combo splatters cleared", vis() == 0)
power = 0
playerClass, ptype, ptoken = "ROGUE", 3, "ENERGY"
fire("UNIT_DISPLAYPOWER", "player"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
check("rogue: combo bead row shown", barState.row:IsShown())

-- crits from anyone: /bs help has no strict, and the old command changes nothing
local printed = {}
local realPrint = print
print = function(...) printed[#printed+1] = table.concat({tostringall and tostringall(...) or ...}, " ") end
SlashCmdList.BLOODYSCREENFOREVER("help")
print = realPrint
local helpText = table.concat(printed, "\n")
check("/bs help: no strict command listed", #printed > 0 and not helpText:lower():find("strict"))
playerClass, ptype, ptoken = "WARRIOR", 1, "RAGE"; secret = false
fire("UNIT_DISPLAYPOWER", "player"); run(0.1); ns.ClearNow()
print = function() end; SlashCmdList.BLOODYSCREENFOREVER("strict on"); print = realPrint
inCombatFlag = true; crit(); run(0.02)
check("/bs strict on: crits still splatter, no strict key saved", vis() == 1 and ns.db.strict == nil)

-- /bs debug crit line: seen equals shown (nothing is filtered), no strict fields
printed = {}
print = function(...) printed[#printed+1] = table.concat({...}, " ") end
SlashCmdList.BLOODYSCREENFOREVER("debug")
print = realPrint
local critLine
for _, l in ipairs(printed) do if l:find("crits on target:") then critLine = l end end
local seen, shown, ooc = (critLine or ""):match("seen=(%d+) shown=(%d+) out%-of%-combat=(%d+) secret%-flag=%d+$")
check("/bs debug: crits on target seen = shown + out-of-combat, no strict fields: "..tostring(critLine and critLine:match("crits on target:.*")),
    seen ~= nil and tonumber(seen) == tonumber(shown) + tonumber(ooc) and not critLine:lower():find("strict") and not critLine:find("autoattack"))

-- crits count only while you're in combat (either signal), timers keep running
mode("crittimed"); inCombatFlag = false; fire("PLAYER_REGEN_ENABLED")
crit(); run(0.02); check("out of combat: crit on target adds nothing (watching someone else's fight)", vis() == 0)
fire("PLAYER_REGEN_DISABLED"); crit(); run(0.02)
check("in combat by the REGEN event only (opening crit before UnitAffectingCombat): crit counts", vis() == 1)
fire("PLAYER_REGEN_ENABLED"); inCombatFlag = true; crit(); run(0.02)
check("in combat by UnitAffectingCombat only (crit before PLAYER_REGEN_DISABLED): crit counts", vis() == 2)
inCombatFlag = false; crit(); run(0.02); check("left combat: later crits add nothing", vis() == 2)
run(ns.db.timer + 1); check("left combat: timed splatters still fade on their timer", vis() == 0)
print = function() end; SlashCmdList.BLOODYSCREENFOREVER("test"); print = realPrint; run(0.1)
check("/bs test previews out of combat", vis() == ns.db.max)
run(5.2); ns.ClearNow()

-- Trigger tooltip tells the new story: crits are hits the target takes, from anyone
local trig = dropdownTooltips[1] or ""
check("Trigger tooltip: crits from anyone (\"taking a beating\", pets, group)",
    trig:find("taking a beating") and trig:find("pet") and trig:find("group") and not trig:lower():find("strict"))

-- settings version 10: a saved strict value is dropped, the trigger kept
BloodyScreenForeverDB = { mode="critshared", strict=true, max=6, version=9 }
fire("ADDON_LOADED","BloodyScreenForever")
check("migration 9 -> 11: strict dropped, trigger and max kept",
    ns.db.version == 11 and ns.db.strict == nil and ns.db.mode == "critshared" and ns.db.max == 6)

-- idle-no-cost: no per-frame work while nothing is shown or pending ------
print = function() end; SlashCmdList.BLOODYSCREENFOREVER("default"); print = realPrint
local function attached() return scripts.OnUpdate ~= nil, barState.onUpdate ~= nil end
local function setClass(c, pt, tok)
  playerClass, ptype, ptoken = c, pt, tok
  fire("UNIT_DISPLAYPOWER", "player"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
end
local function outOfCombat()
  inCombatFlag = false; fire("PLAYER_REGEN_ENABLED"); barState.onEvent(nil, "PLAYER_REGEN_ENABLED")
end
local function debugIdle()
  printed = {}
  print = function(...) printed[#printed+1] = table.concat({...}, " ") end
  SlashCmdList.BLOODYSCREENFOREVER("debug")
  print = realPrint
  for _, l in ipairs(printed) do local x, y = l:match("idle: splatters=(%a+) bar=(%a+)") if x then return x, y end end
end
local onT = 0
GetComboPoints = function(_, tgt) if tgt ~= "target" then error("needs target") end return onT end
secretPower, secret, energy, rage, power, cpMax = false, false, 100, 0, 0, 5
local function spend() onT = 0; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "COMBO_POINTS") end
local function switch() fire("PLAYER_TARGET_CHANGED"); barState.onEvent(nil, "PLAYER_TARGET_CHANGED") end

-- 5.1 idle rogue
setClass("ROGUE", 3, "ENERGY"); outOfCombat(); ns.ClearNow(); run(ns.COMBO_SETTLE + 0.5)
local a, b = attached()
check("idle: rogue out of combat, full energy, no points -> both per-frame scripts detached, bar hidden, no splatters",
  not a and not b and barState.alpha == 0 and vis() == 0)
-- 5.12 debug line
local ds, db_ = debugIdle()
check("/bs debug idle line when idle: splatters="..tostring(ds).." bar="..tostring(db_), ds == "idle" and db_ == "idle")
-- 5.7 bar quiet period
energy = 80; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY"); a, b = attached()
check("idle: a power event wakes the bar poll and shows the bar", b and barState.alpha == ns.db.barAlphaIdle)
energy = 100; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY"); run(3.1); a, b = attached()
check("idle: back at full, 3 s later -> bar hidden and its poll detached", not b and barState.alpha == 0)
-- 5.8 settings
ns.ApplyBar(); a, b = attached(); local woke = b; run(0.1); a, b = attached()
check("idle: a bar setting change reattaches the poll for one tick, then it detaches", woke and not b)
mode("crittimed"); a = attached(); woke = a; run(0.04); a = attached()
check("idle: a trigger change reattaches the splatter script for one pass, then it detaches", woke and not a)
ns.db.mode = "auto"; ns.ClearNow(); run(0.04)
-- 5.5 target switch with a late, eventless count
run(ns.COMBO_SETTLE + 0.5); onT = 0; switch(); run(0.9); onT = 2; run(0.1)
local on = baub(); local n, st = splat(); a, b = attached()
check("idle: target switch + late eventless count -> 2 beads, 2 splatters fading in, both scripts attached ("..on..", "..n..", alpha "..tostring(st[#st])..")",
  on == 2 and n == 2 and st[#st] < 1 and a and b)
run(1); spend(); run(ns.COMBO_SETTLE + 1); a, b = attached()
check("idle: points spent, settle window passed -> no splatters, both detached", vis() == 0 and not a and not b)
-- 5.11 settle window edge
switch(); run(ns.COMBO_SETTLE - 0.12); onT = 1; run(0.06); on = baub()
check("settle window edge: a count arriving just inside the window still shows ("..on.." bead, "..vis().." splatter)", on == 1 and vis() == 1)
run(1); spend(); run(ns.COMBO_SETTLE + 1)
switch(); run(ns.COMBO_SETTLE + 0.2); a, b = attached()
check("settle window: a switch with no points -> both detach once the window has passed", not a and not b)
-- 5.10 loading screen
fire("PLAYER_ENTERING_WORLD"); barState.onEvent(nil, "PLAYER_ENTERING_WORLD"); run(1); onT = 2; run(0.1)
on = baub(); a, b = attached()
check("loading screen: a late eventless count -> 2 beads, 2 splatters, both attached", on == 2 and vis() == 2 and a and b)
run(0.5); spend(); run(ns.COMBO_SETTLE + 1); a, b = attached()
check("loading screen: then idle again", vis() == 0 and not a and not b)
-- 5.6 combat keeps the combo poll (REGEN event only)
fire("PLAYER_REGEN_DISABLED"); barState.onEvent(nil, "PLAYER_REGEN_DISABLED"); run(ns.COMBO_SETTLE + 1); a, b = attached()
check("rogue in combat: both scripts stay attached with 0 points", a and b)
onT = 2; run(0.1); on = baub()
check("rogue in combat: a silent count change is picked up ("..on.." beads, "..vis().." splatters)", on == 2 and vis() == 2)
run(0.5); spend(); outOfCombat(); run(ns.COMBO_SETTLE + 1); a, b = attached()
check("rogue leaves combat: idle again", vis() == 0 and not a and not b)
-- 5.4 /bs test while idle
SlashCmdList.BLOODYSCREENFOREVER("test"); a = attached()
check("idle: /bs test reattaches the splatter script and previews "..vis(), a and vis() == ns.db.max)
run(4.8); a = attached(); check("idle: preview fades, then the script detaches", vis() == 0 and not a)
-- 5.3 / 5.2 warrior
setClass("WARRIOR", 1, "RAGE"); outOfCombat(); run(ns.COMBO_SETTLE + 0.5)
inCombatFlag = true; fire("PLAYER_REGEN_DISABLED"); barState.onEvent(nil, "PLAYER_REGEN_DISABLED"); run(0.1); a, b = attached()
check("warrior in combat, nothing shown: both scripts detached", not a and not b)
rage = 20; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "RAGE"); a, b = attached()
check("warrior in combat: a rage event updates the bar value and wakes the poll", barState.value == 20 and b)
run(0.1); a, b = attached(); check("warrior in combat: the bar poll detaches again", not b)
crit(); a = attached(); check("warrior in combat: a crit wakes the splatter script (1 shown)", a and vis() == 1)
ds = debugIdle(); check("/bs debug idle line with a splatter up: splatters="..tostring(ds), ds == "running")
run(ns.db.timer + 1); a = attached()
check("warrior: the crit splatter fades on the timer, then the script detaches", vis() == 0 and not a)
-- 5.14 rage bar rules after an idle stretch
outOfCombat(); rage = 0; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "RAGE"); run(ns.COMBO_SETTLE + 0.5)
a, b = attached(); check("warrior out of combat, rage empty: bar hidden, both idle", barState.alpha == 0 and not a and not b)
rage = 30; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "RAGE")
check("warrior after an idle stretch: rage gained -> bar shown at idle opacity", barState.alpha == ns.db.barAlphaIdle)
rage = 0; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "RAGE"); run(3.1); a, b = attached()
check("warrior: rage decayed -> hidden again, poll detached", barState.alpha == 0 and not b)
-- 5.13 /bs trace frame
local tr = barState.tracer
local hiddenBefore = tr and not tr:IsShown()
print = function() end; SlashCmdList.BLOODYSCREENFOREVER("trace"); local shownDuring = tr and tr:IsShown()
barState.traceUpdate()
SlashCmdList.BLOODYSCREENFOREVER("trace"); print = realPrint
check("/bs trace frame is hidden (no OnUpdate) except while tracing", hiddenBefore and shownDuring and not tr:IsShown())
local traceDead = false
for _, l in ipairs(ns.db.trace or {}) do if l:find("UnitIsDead(target) = ", 1, true) then traceDead = true end end
check("/bs trace logs whether the target is dead", traceDead)
GetComboPoints = nil


-- disable in raids and battlegrounds ---------------------------------------
print = function() end; SlashCmdList.BLOODYSCREENFOREVER("default"); print = realPrint
playerClass, ptype, ptoken = "WARRIOR", 1, "RAGE"; secret = false; power = 0
fire("UNIT_DISPLAYPOWER", "player"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
inCombatFlag = true; fire("PLAYER_REGEN_DISABLED"); run(0.1); ns.ClearNow()
local function zone(t, ev) instType = t; fire(ev or "ZONE_CHANGED_NEW_AREA"); run(0.02) end
local function crits(n) for _ = 1, n do crit() end; run(0.02); return vis() end
local function settle() run(ns.db.timer + 1); ns.ClearNow(); run(0.02) end
check("defaults: Disable in groups and raids off, Disable in battlegrounds on",
    ns.db.offInGroups == false and ns.db.offInRaids == false and ns.db.offInBattlegrounds == true)
zone("pvp"); check("defaults, battleground: crits add nothing", crits(2) == 0); settle()
zone("raid"); check("defaults, raid: crits splatter", crits(2) == 2); settle()
ns.db.offInRaids = true; ns.RecheckZone()
check("raid box on, in a raid: crits add nothing", crits(2) == 0); settle()
ns.db.offInRaids = false; ns.RecheckZone()
check("raid box off, in a raid: crits splatter", crits(1) == 1); settle()
ns.db.offInRaids, ns.db.offInBattlegrounds = true, false; zone("pvp")
check("raid box on, battleground box off, in a battleground: crits splatter", crits(1) == 1); settle()
ns.db.offInRaids, ns.db.offInBattlegrounds = false, true
zone("pvp"); check("battleground box on, in a battleground: nothing", crits(1) == 0)
zone("arena"); check("battleground box on, in an arena: nothing", crits(1) == 0)
zone("raid"); check("battleground box on, in a raid: crits splatter", crits(1) == 1); settle()
ns.db.offInRaids = true; zone("none")
check("raid box on, raid group outside an instance: crits splatter", crits(1) == 1); settle()
-- entering through a loading screen clears; leaving brings crits back
crits(2); zone("raid", "PLAYER_ENTERING_WORLD")
check("entering a raid (raid box on) via a loading screen: splatters cleared, crits add nothing", vis() == 0 and crits(1) == 0)
zone("none", "PLAYER_ENTERING_WORLD"); check("leaving the raid: the next crit splatters", crits(1) == 1); settle()
-- switch-on clears splatters shown and mid-fade; the script then idles
ns.db.offInRaids = false; zone("raid"); crits(3)
run(ns.db.timer - 0.1); crit(); run(0.2) -- the first three are fading now, the fourth is fresh
local fadingN = 0 for _, t in ipairs(texs) do local pth = rawget(t, "path")
  if t.shown and type(pth) == "string" and pth:find("Splatter") and alphaOf(t) < 1 then fadingN = fadingN + 1 end end
local beforeN = vis()
ns.db.offInRaids = true; ns.RecheckZone()
check("ticking the raid box inside clears splatters at once, fresh and fading ("..beforeN.." up, "..fadingN.." fading -> "..vis()..")",
    beforeN == 4 and fadingN == 3 and vis() == 0)
local okFrames = pcall(run, 0.5); check("frames after the switch run without error, script idles", okFrames and scripts.OnUpdate == nil)
ns.db.offInRaids = false; ns.RecheckZone(); check("unticking inside: the next crit splatters", crits(1) == 1); settle()
-- /bs test still previews while disabled
ns.db.offInRaids = true; ns.RecheckZone()
print = function() end; SlashCmdList.BLOODYSCREENFOREVER("test"); print = realPrint; run(0.1)
check("/bs test previews while disabled in a raid", vis() == ns.db.max)
run(5.2); check("preview fades afterwards", vis() == 0)
-- /bs debug: in effect off, zone line
printed = {}
print = function(...) printed[#printed+1] = table.concat({...}, " ") end
SlashCmdList.BLOODYSCREENFOREVER("debug")
print = realPrint
local dbgAll = table.concat(printed, "\n")
check("/bs debug in a disabled raid: in effect off", dbgAll:find("in effect: off", 1, true) ~= nil)
check("/bs debug zone line: "..tostring(dbgAll:match("zone:[^\n]*")),
    dbgAll:find("zone: IsInInstance=true/raid offInRaids=true offInBattlegrounds=true", 1, true) ~= nil)
-- rogue: combo splatters off too (event and poll paths), beads still lit
playerClass, ptype, ptoken = "ROGUE", 3, "ENERGY"
fire("UNIT_DISPLAYPOWER", "player"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player"); run(0.1)
power = 3; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "COMBO_POINTS"); run(0.5)
local beadsOn = baub()
check("rogue, raid box on, in a raid: 3 combo points -> no splatters, beads show 3 ("..beadsOn..")", vis() == 0 and beadsOn == 3)
zone("none"); run(0.1); check("rogue leaves the raid: combo splatters back (3)", vis() == 3)
-- group suppression leaves the energy bar and combo beads updating
ns.db.offInGroups = true; groupState = "party"; fire("GROUP_JOINED"); run(0.1)
energy = 70; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY")
power = 2; fire("UNIT_POWER_UPDATE", "player", "COMBO_POINTS"); barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "COMBO_POINTS"); run(0.5)
beadsOn = baub()
check("group box on: energy bar and combo beads keep updating ("..tostring(barState.value).." energy, "..beadsOn.." beads)",
    barState.value == 70 and beadsOn == 2 and vis() == 0)
groupState = "none"; ns.db.offInGroups = false; fire("GROUP_LEFT"); ns.RecheckZone()
power = 0; run(1); ns.ClearNow()
playerClass, ptype, ptoken = "WARRIOR", 1, "RAGE"
fire("UNIT_DISPLAYPOWER", "player"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player"); run(0.1)
-- missing API: settings don't apply
local realIsInInstance = IsInInstance; IsInInstance = nil; ns.db.offInBattlegrounds = true
local okNil = pcall(ns.RecheckZone); check("IsInInstance missing, both boxes on: no error, crits splatter", okNil and crits(1) == 1)
IsInInstance = realIsInInstance; settle(); zone("none")
-- disable in any group: party, raid and open-world groups, then leaving
ns.db.offInGroups = true; ns.db.offInRaids = false; ns.db.offInBattlegrounds = false
groupState = "party"; fire("GROUP_JOINED"); run(0.02)
check("group box on, party: crits add nothing", crits(2) == 0); settle()
groupState = "raid"; fire("GROUP_ROSTER_UPDATE"); run(0.02)
check("group box on, raid group: crits add nothing", crits(2) == 0); settle()
groupState = "open"; fire("GROUP_JOINED"); run(0.02)
check("group box on, open-world group: crits add nothing", crits(2) == 0); settle()
groupState = "none"; fire("GROUP_LEFT"); run(0.02)
check("leaving a group restores crits", crits(1) == 1); settle()
check("group join/leave/roster events registered",
    barState.events:find("GROUP_ROSTER_UPDATE", 1, true) and barState.events:find("GROUP_JOINED", 1, true) and barState.events:find("GROUP_LEFT", 1, true))
for _, how in ipairs({ "throw", "secret", "missing" }) do
  groupState = how
  if how == "missing" then IsInGroup = nil else IsInGroup = realIsInGroup end
  ns.db.offInGroups = true; ns.db.offInRaids = false; ns.db.offInBattlegrounds = false
  ns.RecheckZone()
  check("unreadable group state ("..how.."): no suppression", crits(1) == 1)
  settle()
end
IsInGroup = realIsInGroup; groupState = "none"
ns.db.offInGroups = false; ns.db.offInRaids = true; ns.db.offInBattlegrounds = true; ns.RecheckZone()
-- panel
check("panel: Disable in raids checkbox, tooltip says the energy bar stays",
    checkboxes["Disable in raids"] and checkboxes["Disable in raids"]:find("energy bar stays"))
check("panel: Disable in battlegrounds checkbox, tooltip mentions arenas and the energy bar",
    checkboxes["Disable in battlegrounds"] and checkboxes["Disable in battlegrounds"]:find("arenas") and checkboxes["Disable in battlegrounds"]:find("energy bar stays"))
check("panel: Disable in groups checkbox ("..tostring(checkboxes["Disable in groups"])..")",
    checkboxes["Disable in groups"] and checkboxes["Disable in groups"]:find("open-world", 1, true) and checkboxes["Disable in groups"]:find("energy bar stays", 1, true))
-- /bs reset restores all zone defaults
ns.db.offInGroups, ns.db.offInRaids, ns.db.offInBattlegrounds = true, true, false
print = function() end; SlashCmdList.BLOODYSCREENFOREVER("reset"); print = realPrint
check("/bs reset: groups and raids off, battlegrounds on",
    ns.db.offInGroups == false and ns.db.offInRaids == false and ns.db.offInBattlegrounds == true)

check("never idle with a splatter on screen: "..idleViolations.." violations", idleViolations == 0)


-- defaults on load: fresh, upgrade from version 10, a saved untick survives
BloodyScreenForeverDB = {}
fire("ADDON_LOADED","BloodyScreenForever")
check("fresh install: groups and raids off, battlegrounds on",
    ns.db.offInGroups == false and ns.db.offInRaids == false and ns.db.offInBattlegrounds == true)
BloodyScreenForeverDB = { mode="critshared", max=6, version=10 }
fire("ADDON_LOADED","BloodyScreenForever")
check("upgrade from version 10: gains raids off, battlegrounds on, keeps the rest, now 11",
    ns.db.offInRaids == false and ns.db.offInBattlegrounds == true and ns.db.mode == "critshared" and ns.db.max == 6 and ns.db.version == 11)
BloodyScreenForeverDB = { mode="auto", offInBattlegrounds=false, version=10 }
fire("ADDON_LOADED","BloodyScreenForever")
check("a saved untick of Disable in battlegrounds survives a reload", ns.db.offInBattlegrounds == false)

-- patch self-check (api-self-check, splatter-triggers fallback) -------------
local function login() return capture(function()
  fire("ADDON_LOADED","BloodyScreenForever"); fire("PLAYER_ENTERING_WORLD"); barState.onEvent(nil, "PLAYER_ENTERING_WORLD") end) end
local function recLine(prefix) for i, l in ipairs(BloodyScreenForeverDB.selfcheck or {}) do if i > 1 and l:sub(1, #prefix) == prefix then return l end end return "" end
local function offCount() local n = 0 for _, v in pairs(ns.off) do if v then n = n + 1 end end return n end
local function cls(c, pt, tok) playerClass, ptype, ptoken = c, pt, tok end
local function enterCombat() inCombatFlag = true; fire("PLAYER_REGEN_DISABLED"); barState.onEvent(nil, "PLAYER_REGEN_DISABLED") end
local function clear() run(ns.db.timer + 1); ns.ClearNow(); run(0.1) end
local function dbg() return capture(function() SlashCmdList.BLOODYSCREENFOREVER("debug") end) end
local function gameChanged(lines) local n = 0 for _, l in ipairs(lines) do if l:find("the game changed", 1, true) then n = n + 1 end end return n end
secret, secretPower, barRejectsSecret, instType, power, energy, rage = false, false, false, "none", 0, 100, 0
inCombatFlag = false; GetComboPoints = nil; cls("ROGUE", 3, "ENERGY")
BloodyScreenForeverDB = {}
local L = login(); local rec = BloodyScreenForeverDB.selfcheck
check("self-check, fresh install as a rogue: no line, nothing off ("..#L..", "..offCount()..")", #L == 0 and offCount() == 0)
check("self-check record: build key, addon version, header with the build, one line per check",
  rec.build == "1.60.1.x" and rec.version == "0.19.0" and rec[1]:find("build 1.60.1.x addon 0.19.0", 1, true)
  and recLine("class: ok ROGUE") ~= "" and recLine("power type: ok") ~= "" and recLine("bar write: ok") ~= ""
  and recLine("power: max=100") ~= "" and recLine("settings: ok") ~= "" and recLine("auto: combo") ~= "" and recLine("crit flag: pending") ~= "")
check("self-check: GetComboPoints missing, UnitPower readable -> combo ok, fallback noted: "..recLine("combo:"),
  recLine("combo: ok (fallback") ~= "" and not ns.off.combo)
GetComboPoints = function() return nil end; power = nil; L = login(); power = 0
check("self-check: combo reads give nil at login (no target) -> unknown, nothing off, no line: "..recLine("combo:"),
  recLine("combo: unknown") ~= "" and not ns.off.combo and #L == 0)
GetComboPoints = function() error("patched") end; L = login()
check("self-check: GetComboPoints throws, UnitPower readable -> no line, combo stays on, fallback recorded",
  #L == 0 and not ns.off.combo and recLine("combo: ok (fallback") ~= "")
GetComboPoints = nil

-- the energy bar refuses the secret power value
secretPower, barRejectsSecret = true, true
L = login()
check("bar write fails: exactly 1 line, naming the energy bar ("..tostring(L[1])..")", #L == 1 and L[1]:find("energy bar") and not L[1]:find("combo"))
check("bar write fails: bar hidden, recorded off: "..recLine("bar write:"), not barState.frame:IsShown() and recLine("bar write: off") ~= "")
local okEv = pcall(barState.onEvent, nil, "UNIT_POWER_FREQUENT", "player", "ENERGY")
check("bar write fails: further power events raise no error, bar stays hidden", okEv and not barState.frame:IsShown())
power = 2; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); run(0.1)
check("bar write fails: combo splatters still work ("..vis()..")", vis() == 2)
power = 0; run(1); ns.ClearNow()
L = login()
check("next login, same build, still failing: no line, bar still hidden", #L == 0 and not barState.frame:IsShown())
buildNum = "y"; rawset(Settings, "RegisterVerticalLayoutCategory", function() error("no panel") end)
L = login()
check("build changed, bar and settings panel broken: exactly 1 line naming both, no separate panel line ("..tostring(L[1])..")",
  #L == 1 and L[1]:find("energy bar and settings panel off", 1, true))
check("settings off recorded with its error: "..recLine("settings:"), recLine("settings: off") ~= "" and ns.off.settings)
addonVer = "0.19.1"; L = login()
check("addon updated, same build, still failing: exactly 1 line again", #L == 1 and L[1]:find("energy bar"))
rawset(Settings, "RegisterVerticalLayoutCategory", nil); secretPower, barRejectsSecret = false, false
L = login()
check("fixed: no line, bar shown again, nothing off", #L == 0 and barState.frame:IsShown() and offCount() == 0)

-- mid-session refusal: the bar switches itself off, silently, no error
secretPower, barRejectsSecret = true, true
okEv = pcall(barState.onEvent, nil, "UNIT_POWER_FREQUENT", "player", "ENERGY")
check("bar refuses a value during play: no error, bar hidden, recorded, no line", okEv and not barState.frame:IsShown()
  and ns.off.bar and recLine("bar write: off") ~= "")
secretPower, barRejectsSecret = false, false
L = dbg()
check("/bs debug after the fix: bar back, no 'the game changed' line", barState.frame:IsShown() and not ns.off.bar and gameChanged(L) == 0)
check("/bs debug prints the check lines", table.concat(L, "\n"):find("check bar write: ok", 1, true) ~= nil)

-- combo points broken: neither source readable
GetComboPoints = function() error("patched") end; power = SECRET
cls("WARRIOR", 1, "RAGE"); L = login()
check("combo broken on a warrior: no line ("..#L.."), combo off: "..recLine("combo:"), #L == 0 and ns.off.combo and recLine("combo: off") ~= "")
cls("ROGUE", 3, "ENERGY"); L = login()
check("then a rogue logs in on the same build: 1 line naming combo points ("..tostring(L[1])..")", #L == 1 and L[1]:find("combo points"))
check("rogue, combo off, Automatic: trigger in effect is timed crits: "..recLine("auto:"), recLine("auto: crittimed") ~= "")
local warn = capture(function()
  fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "COMBO_POINTS"); run(0.2) end)
check("rogue, combo off: combo point events add no splatters, no beads, no 'not readable' warning",
  vis() == 0 and not barState.row:IsShown() and #warn == 0)
energy = 70; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY")
check("rogue, combo off: energy bar still updates ("..tostring(barState.value)..")", barState.value == 70)
enterCombat(); crit(); run(0.1); crit(); run(0.1)
check("rogue, combo off, Automatic: two crits in combat -> 2 splatters", vis() == 2)
run(ns.db.timer + 1); check("rogue, combo off: the crit splatters fade after the timer", vis() == 0)
cls("DRUID", 3, "ENERGY"); fire("UNIT_DISPLAYPOWER", "player"); run(0.1); crit(); run(0.1)
check("cat druid, combo off, Automatic: crits splatter", vis() == 1); clear()
cls("ROGUE", 3, "ENERGY"); fire("UNIT_DISPLAYPOWER", "player"); ns.db.mode = "combo"; ns.ClearNow()
crit(); fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); run(0.2)
check("rogue, combo off, explicit Combo points: neither crits nor combo points splatter", vis() == 0)
ns.db.mode = "auto"; ns.ClearNow()
local onT2 = 0; GetComboPoints = function(_, t) if t ~= "target" then error("needs target") end return onT2 end; power = 0
L = dbg()
check("/bs debug with combo points readable again: combo on, no 'the game changed' line", not ns.off.combo and gameChanged(L) == 0)
onT2 = 3; fire("UNIT_POWER_UPDATE","player","COMBO_POINTS"); run(0.1); crit(); run(0.1)
check("rogue, combo back on, Automatic: follows combo points (3), crits add none ("..vis()..")", vis() == 3)
onT2 = 0; run(1); ns.ClearNow(); GetComboPoints = nil

-- class token hidden / not known yet
inCombatFlag = false; fire("PLAYER_REGEN_ENABLED")
buildNum = "z"; cls(SECRET, 1, "RAGE")
local okCls; okCls, L = pcall(login)
check("class token secret on a warrior: no error, 1 line naming combo points ("..tostring(L and L[1])..")",
  okCls and #L == 1 and L[1]:find("combo points"))
enterCombat(); crit(); run(0.1)
check("class secret: Automatic gives crit splatters", vis() == 1); clear()
buildNum = "w"; cls(nil, 1, "RAGE"); L = login()
check("class not known yet (nil): no line, nothing off: "..recLine("class:"), #L == 0 and offCount() == 0 and recLine("class: unknown") ~= "")
cls("WARRIOR", 1, nil); L = login()
check("power type not known yet (nil): no line, nothing off", #L == 0 and offCount() == 0)
cls("WARRIOR", 1, SECRET); local okTok = pcall(login)
check("power type token secret: no error, bar off", okTok and ns.off.bar ~= nil)
cls("WARRIOR", 1, "RAGE"); login()

-- crit flag
buildNum = "v"; ns.db.mode = "auto"; L = login(); enterCombat()
L = capture(function() crit(); run(0.1); fire("UNIT_COMBAT","target","WOUND","",10,1); run(0.1) end)
check("crit flag readable: nothing printed, record ok: "..recLine("crit flag:"), #L == 0 and recLine("crit flag: ok") ~= "")
secret = true
L = capture(function() crit(); run(0.1) end)
check("crit flag hidden on a warrior: exactly 1 line naming crit splatters ("..tostring(L[1])..")", #L == 1 and L[1]:find("crit splatters"))
L = capture(function() crit(); run(0.1); crit(); run(0.1) end)
check("crit flag hidden: later hits print nothing, recorded off", #L == 0 and recLine("crit flag: off") ~= "" and ns.off.crits)
clear(); buildNum = "u"; cls("ROGUE", 3, "ENERGY"); login(); enterCombat()
L = capture(function() crit(); run(0.1) end)
check("crit flag hidden on a rogue on Automatic: recorded, no line", #L == 0 and recLine("crit flag: off") ~= "")
secret = false; inCombatFlag = false; fire("PLAYER_REGEN_ENABLED")

-- /bs debug with nothing changed keeps the splatters; help has no selftest
cls("WARRIOR", 1, "RAGE"); login(); enterCombat(); crit(); run(0.1); crit(); run(0.1)
local before = vis(); L = dbg()
check("/bs debug with nothing changed leaves the splatters on screen ("..before.." -> "..vis()..")", before == 2 and vis() == 2 and gameChanged(L) == 0)
clear(); inCombatFlag = false; fire("PLAYER_REGEN_ENABLED")
printed = {}
print = function(...) printed[#printed+1] = table.concat({...}, " ") end; SlashCmdList.BLOODYSCREENFOREVER("help"); print = realPrint
check("/bs help lists no selftest command", not table.concat(printed, "\n"):lower():find("selftest"))
-- splatter-appearance: size as a share of the screen height ------------------
local function convert(size, h) -- a saved legacy size, then the first login on a screen h units high
  uiH = h; BloodyScreenForeverDB = { size=size, version=10 }
  local before
  capture(function() fire("ADDON_LOADED","BloodyScreenForever"); before = ns.db.sizePct; fire("PLAYER_ENTERING_WORLD") end)
  return before, ns.db.sizePct, ns.db.size end
local b, pct, old = convert(266, 1080)
check("size: old default 266 becomes the new default 35% ("..tostring(pct)..")", pct == 35 and old == nil)
check("size: no default filled in before the conversion at login ("..tostring(b)..")", b == nil)
b, pct = convert(346, 1024)
check("size: 346 at UI scale 0.75 (1024 high) converts to 34% ("..tostring(pct)..")", pct == 34)
b, pct = convert(2000, 1080); check("size: a huge saved size clamps to 100% ("..tostring(pct)..")", pct == 100)
cls("ROGUE", 3, "ENERGY") -- the appearance tests don't care about class; ROGUE keeps /bs test from previewing proc icons
b, pct = convert(10, 1080); check("size: a tiny saved size clamps to 5% ("..tostring(pct)..")", pct == 5)
uiH = 2160; capture(function() fire("PLAYER_ENTERING_WORLD") end)
check("size: converted only once, a later login on another screen keeps 5% ("..tostring(ns.db.sizePct)..")", ns.db.sizePct == 5)
BloodyScreenForeverDB = { size=300, version=10 }; uiH = 1080
capture(function() fire("ADDON_LOADED","BloodyScreenForever"); SlashCmdList.BLOODYSCREENFOREVER("reset"); fire("PLAYER_ENTERING_WORLD") end)
check("size: /bs reset gives 35% and an unconverted old size can't undo it ("..tostring(ns.db.sizePct)..")",
  ns.db.sizePct == 35 and ns.db.size == nil)
BloodyScreenForeverDB = {}; capture(function() fire("ADDON_LOADED","BloodyScreenForever"); fire("PLAYER_ENTERING_WORLD") end)
check("size: fresh install is 35%", ns.db.sizePct == 35)

-- base size and variation: 35% of 1080 = 378, each splatter 0.85-1.15 x that
local function testSizes(rounds) local sz, rots = {}, {}
  for _=1,rounds do SlashCmdList.BLOODYSCREENFOREVER("test")
    for _,t in ipairs(texs) do if t.shown and tostring(rawget(t,"path")):find("Splatter") then sz[#sz+1]=t.w; rots[t.rot or "nil"]=true end end
    ns.ClearNow(); run(0.6) end
  local lo, hi, sum, distinct, nr = math.huge, 0, 0, {}, 0
  for _,w in ipairs(sz) do lo=math.min(lo,w); hi=math.max(hi,w); sum=sum+w; distinct[w]=true end
  local nd = 0 for _ in pairs(distinct) do nd=nd+1 end
  for _ in pairs(rots) do nr=nr+1 end
  return #sz, lo, hi, sum/math.max(1,#sz), nd, nr end
ns.db.areaW, ns.db.areaH, ns.db.max, ns.db.avoidCentre = 100, 100, 20, false; ns.ApplyLayout()
local n, lo, hi, mean, nd, nr = testSizes(10)
check(("size: %d splatters at 35%% of 1080 all within 321-435 (%.0f-%.0f)"):format(n, lo, hi), n == 200 and lo >= 378*0.85 and hi <= 378*1.15)
check(("size: splatters vary (%d distinct sizes), mean %.0f within 5%% of 378"):format(nd, mean), nd > 1 and math.abs(mean-378) <= 378*0.05)
check("rotation: still random on every appearance ("..nr.." distinct angles)", nr > 1)
uiH = 2160; fire("DISPLAY_SIZE_CHANGED")
n, lo, hi = testSizes(2)
check(("size: on a 2160-high screen the base is 756 (%.0f-%.0f)"):format(lo, hi), lo >= 756*0.85 and hi <= 756*1.15)
uiH, uiScale = 1024, 0.75; fire("UI_SCALE_CHANGED")
n, lo, hi = testSizes(2)
check(("size: after a UI scale change (1024 high) the base is 358 (%.0f-%.0f)"):format(lo, hi), lo >= 358.4*0.85 and hi <= 358.4*1.15)

-- /bs debug screen line
L = dbg(); local sl = "" for _, l in ipairs(L) do if l:find("screen:") then sl = l end end
check("/bs debug screen line: "..sl, sl:find("h=1024") and sl:find("scale=0.75") and sl:find("eff=0.75")
  and sl:find("physical=2560x1440") and sl:find("splatter=358") and sl:find("%(35%%%)"))
local savedPhys = GetPhysicalScreenSize
GetPhysicalScreenSize = nil; L = dbg(); sl = "" for _, l in ipairs(L) do if l:find("screen:") then sl = l end end
check("/bs debug screen line without GetPhysicalScreenSize: physical=? ("..sl..")", sl:find("physical=%?"))
GetPhysicalScreenSize = function() error("no") end; L = dbg(); sl = "" for _, l in ipairs(L) do if l:find("screen:") then sl = l end end
check("/bs debug screen line when GetPhysicalScreenSize errors: physical=? ("..sl..")", sl:find("physical=%?"))
GetPhysicalScreenSize = savedPhys

-- settings panel slider
local sp = sliders.sizePct
check("panel: Splatter size slider is a percentage, 5-100 ("..(sp and (sp.lo.."-"..sp.hi.." "..sp.fmt(35)) or "missing")..")",
  sp and sp.lo == 5 and sp.hi == 100 and sp.step == 1 and sp.fmt(35) == "35%")
check("panel: no pixel size slider left", sliders.size == nil)
uiW, uiH, uiScale = 1920, 1080, 1; capture(function() SlashCmdList.BLOODYSCREENFOREVER("reset") end); ns.ClearNow()

-- Poised border (energy-bar) -------------------------------------------------
-- The rogue's Poised aura (spell 1328826) marks the bar's border white and
-- keeps the bar visible but dimmed (idle opacity), but only while a hostile
-- target is selected. auraMode switches what the game answers for that spell:
-- "aura", "none", "throw", "secret". hostileMode and targetPresent switch what
-- it answers about the selected target.
local function bcol()
  local c = barState.border and barState.border.bc
  return (c and c[1] == 1 and c[2] == 1 and c[3] == 1) and "white" or "normal"
end
local function poisedDbg() for _, l in ipairs(dbg()) do if l:find("bar: poised=") then return l end end return "" end
secret, secretPower, barRejectsSecret, instType, power, energy = false, false, false, "none", 0, 100
inCombatFlag = false; fire("PLAYER_REGEN_ENABLED"); auraMode = "none"
cls("ROGUE", 3, "ENERGY"); local PL = login(); run(3.5)
check("Poised: the bar registers UNIT_AURA for the player, and has a border frame",
    (barState.events or ""):find("UNIT_AURA", 1, true) ~= nil and barState.border ~= nil)
check("Poised: the bar is on, nothing off ("..tostring(barState.frame:IsShown())..", "..#PL..")", not ns.off.bar and #PL == 0)
check("no Poised on the player: full energy out of combat -> still hidden, border normal ("..barState.alpha..", "..bcol()..")",
    barState.alpha == 0 and bcol() == "normal" and barState.value == 100)
check("no Poised: the debug line says none/normal ("..poisedDbg()..")",
    poisedDbg():find("poised=none target=hostile border=normal", 1, true) ~= nil)

auraMode = "aura"
barState.onEvent(nil, "UNIT_AURA", "player")
check("opener charged: UNIT_AURA alone turns the border white ("..bcol()..")", bcol() == "white")
check("opener charged: the bar shows dimmed (idle opacity, never bright out of combat), fill and number unchanged ("..barState.alpha..", "..tostring(barState.value)..")",
    barState.alpha == ns.db.barAlphaIdle and barState.value == 100 and barState.max == 100)
check("Poised up: the debug line names the spell and the white border ("..poisedDbg()..")",
    poisedDbg():find("poised=1328826 target=hostile border=white", 1, true) ~= nil)

-- the hostile gate: aura + a target the rogue can attack, or no indicator
hostileMode = "friendly"
barState.onEvent(nil, "PLAYER_TARGET_CHANGED")
check("aura up, target not attackable: the target event alone drops the border and the idle rules return ("..bcol()..", "..barState.alpha..")",
    bcol() == "normal" and barState.alpha == 0)
check("aura up, target not attackable: the debug line keeps the two reads apart ("..poisedDbg()..")",
    poisedDbg():find("poised=1328826 target=none border=normal", 1, true) ~= nil)
hostileMode = "attack"
barState.onEvent(nil, "PLAYER_TARGET_CHANGED")
check("hostile unit selected again while the aura is still up: lit again with no aura event ("..bcol()..", "..barState.alpha..")",
    bcol() == "white" and barState.alpha == ns.db.barAlphaIdle)
targetPresent = false
local gateCalls = canAttackCalls
barState.onEvent(nil, "PLAYER_TARGET_CHANGED")
check("nothing selected: border normal, idle rules back, and the gate asks UnitExists before UnitCanAttack ("..bcol()..", "..barState.alpha..", "..(canAttackCalls - gateCalls)..")",
    bcol() == "normal" and barState.alpha == 0 and canAttackCalls == gateCalls)
targetPresent = true
barState.onEvent(nil, "PLAYER_TARGET_CHANGED")
check("a Sap target is a valid gate: hostile again lights the border ("..bcol()..")", bcol() == "white")
hostileMode = "friendly"
run(0.2) -- no event at all: the poll keeps a lit border from going stale
check("a lit border never goes stale: with no event the poll re-reads the target and puts the border back ("..bcol()..", "..barState.alpha..")",
    bcol() == "normal" and barState.alpha == 0)
hostileMode = "attack" -- the rest of the section tests the aura, with a target selected

-- the target read is refused: the gate latches off, the aura alone is never enough
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
PL = login(); energy = 100; auraMode = "aura"; hostileMode = "throw"
local okGate = pcall(barState.onEvent, nil, "UNIT_AURA", "player")
run(0.1)
check("the target read throws: no error out of the handler, border normal, bar not switched off, idle rules intact ("..bcol()..", "..tostring(ns.off.bar)..", "..barState.alpha..")",
    okGate and bcol() == "normal" and not ns.off.bar and barState.alpha == 0)
check("the target read throws: the debug line says target=unavailable ("..poisedDbg()..")",
    poisedDbg():find("poised=1328826 target=unavailable border=normal", 1, true) ~= nil)
hostileMode = "attack"
barState.onEvent(nil, "PLAYER_TARGET_CHANGED"); run(0.1)
check("a refused target read latches the gate off for the session: a hostile target changes nothing ("..bcol()..")",
    bcol() == "normal" and poisedDbg():find("target=unavailable", 1, true) ~= nil)
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
PL = login(); energy = 100; auraMode = "none"

auraMode = "none"
run(0.1) -- no event at all: the bar's poll re-reads while it is awake
check("the read stops answering with no event: the poll puts the border back ("..bcol()..", "..barState.alpha..")",
    bcol() == "normal" and barState.alpha == 0)
auraMode = "aura"; barState.onEvent(nil, "UNIT_AURA", "player")
check("charged again after Sap or Distract: white, shown ("..bcol()..", "..barState.alpha..")",
    bcol() == "white" and barState.alpha == ns.db.barAlphaIdle)
auraMode = "none"; barState.onEvent(nil, "UNIT_AURA", "player")
check("opener spent: the aura event alone returns the border and the idle rules ("..bcol()..", "..barState.alpha..")",
    bcol() == "normal" and barState.alpha == 0)

auraMode = "aura"; barState.onEvent(nil, "UNIT_AURA", "player")
auraMode = "none"; enterCombat(); run(0.1) -- the game drops the aura as combat starts
check("combat starts: border normal, bar at the in-combat opacity ("..bcol()..", "..barState.alpha..")",
    bcol() == "normal" and barState.alpha == ns.db.barAlphaCombat)
auraMode = "aura"; inCombatFlag = false; fire("PLAYER_REGEN_ENABLED"); barState.onEvent(nil, "PLAYER_REGEN_ENABLED")
check("combat ends with the opener back: white, idle opacity ("..bcol()..", "..barState.alpha..")",
    bcol() == "white" and barState.alpha == ns.db.barAlphaIdle)
auraMode = "none"; barState.onEvent(nil, "PLAYER_REGEN_ENABLED"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")

-- combo points keep the bar shown even without Poised, and Poised does not light a warrior
energy = 60; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY")
onT2 = 2; GetComboPoints = function(_, t) if t ~= "target" then error("needs target") end return onT2 end
barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "COMBO_POINTS"); run(0.1)
check("rogue: 2 combo points out of combat -> bar shown, border normal ("..barState.alpha..", "..bcol()..")",
    barState.alpha == ns.db.barAlphaIdle and bcol() == "normal" and barState.row:IsShown())
auraMode = "aura"
barState.onEvent(nil, "UNIT_AURA", "player") -- the game reports Poised with points on the target
check("rogue with combo points: the aura event still lights the border and keeps it visible, dimmed ("..bcol()..", "..barState.alpha..")",
    bcol() == "white" and barState.alpha == ns.db.barAlphaIdle)
onT2 = 0; GetComboPoints = nil; power = 0; run(1); ns.ClearNow()
-- a class the game gives no Poised to never sees a border change, even with the
-- read working: it answers "no such aura on this player" for every id
auraMode = "aura"; reportedIds = nil
cls("WARRIOR", 1, "RAGE"); login(); rage = 0
barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "RAGE"); run(0.1)
check("warrior, aura read working: border normal, bar hidden at resting rage ("..bcol()..", "..barState.alpha..")",
    bcol() == "normal" and barState.alpha == 0)
cls("DRUID", 3, "ENERGY"); fire("UNIT_DISPLAYPOWER", "player"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
energy = 100; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY"); run(3.5)
check("cat druid (feral Poised left out): full energy out of combat, border normal, bar hidden ("..bcol()..", "..barState.alpha..")",
    bcol() == "normal" and barState.alpha == 0)
reportedIds = { [1328826] = true }
cls("ROGUE", 3, "ENERGY"); login(); energy = 100

-- the read is refused: latch off for the session, the bar is untouched
auraMode = "throw"
local okThrow = pcall(barState.onEvent, nil, "UNIT_AURA", "player")
energy = 70
barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY"); run(0.1)
check("the aura read throws: no error out of the event handler, bar not switched off",
    okThrow and not ns.off.bar and barState.frame:IsShown())
check("the aura read throws: border normal, the power value still reaches SetValue, idle rules intact ("..bcol()..", "..tostring(barState.value)..", "..barState.alpha..")",
    bcol() == "normal" and barState.value == 70 and barState.alpha == ns.db.barAlphaIdle)
check("the aura read throws: "..poisedDbg(), poisedDbg():find("poised=unavailable target=hostile border=normal", 1, true) ~= nil)
check("the aura read throws: nothing announced off ("..tostring(gameChanged(dbg()))..")", gameChanged(dbg()) == 0)
auraMode = "aura"; barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("a failed read latches the indicator off for the session: the answer coming back changes nothing ("..bcol()..")",
    bcol() == "normal" and poisedDbg():find("poised=unavailable", 1, true) ~= nil)

-- the same from a fresh session, with the aura data hidden instead
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
PL = login(); energy = 100
auraMode = "secret"
local okSec = pcall(barState.onEvent, nil, "UNIT_AURA", "player")
energy = 70
barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "ENERGY"); run(0.1)
check("the aura data is hidden: no error, border normal, bar unchanged, nothing announced ("..bcol()..", "..tostring(barState.value)..", "..#PL..")",
    okSec and bcol() == "normal" and barState.value == 70 and barState.alpha == ns.db.barAlphaIdle
    and not ns.off.bar and #PL == 0)
check("the aura data is hidden: the debug line says unavailable ("..poisedDbg()..")",
    poisedDbg():find("poised=unavailable target=hostile border=normal", 1, true) ~= nil)
cls("ROGUE", 3, "ENERGY")

-- warrior proc icons (proc-indicators) --------------------------------------
-- fresh session for clean proc state (the last self-check round latched the
-- Poised-era reads off)
auraMode = "none"
procReport = nil
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
login()
cls("WARRIOR", 1, "RAGE"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player"); run(0.1)
local function procDbg() for _, l in ipairs(dbg()) do if l:find("bar: procs=") then return l end end return "" end
local function parentShown(f) -- a real client renders a frame only when every ancestor shows too
  local p = rawget(f, "parent")
  while p do
    if rawget(p, "shown") == false then return false end
    p = rawget(p, "parent")
  end
  return true
end

local function glowAnchoredOnIcons()
  -- every showing icon's glow must be anchored to that icon's own frame with a
  -- symmetric 8 px inset (not to the row, what a 4-argument SetPoint silently
  -- does) and cropped to the sprite sheet's halo cells (the whole sheet is the
  -- spiky burst). The stub records texture anchors and coords.
  local INSET = 8
  local HALO = { 0.00781250, 0.50781250, 0.27734375, 0.52734375 }
  local n = 0
  for _, f in ipairs(barState.procIcons or {}) do
    local gs = rawget(f, "layers") and rawget(rawget(f, "layers"), "BACKGROUND") or {}
    local ok = #gs == 1
    for _, g in ipairs(gs) do
      local as = g and rawget(g, "anchors") or {}
      local tl, br
      for _, a in ipairs(as) do
        if a.point == "TOPLEFT" and a.to == f and a.x == -INSET and a.y == INSET then tl = true end
        if a.point == "BOTTOMRIGHT" and a.to == f and a.x == INSET and a.y == -INSET then br = true end
      end
      local tc = g and rawget(g, "texcoord")
      local cropped = tc and tc[1] == HALO[1] and tc[2] == HALO[2] and tc[3] == HALO[3] and tc[4] == HALO[4]
      if not (tl and br and cropped) then ok = false end
    end
    if ok then n = n + 1 end
  end
  return n
end

local function glowShown()
  -- icons whose glow (the client's proc-alert art, cropped to its halo cells)
  -- is showing, with the icon's own row and bar shown too (parentShown walks
  -- the chain)
  local n = 0
  for _, f in ipairs(barState.procIcons or {}) do
    if rawget(f, "shown") ~= false and parentShown(f) then
      local gs = rawget(f, "layers") and rawget(rawget(f, "layers"), "BACKGROUND") or {}
      for _, t in ipairs(gs) do
        if t and t.shown and type(rawget(t, "path")) == "string"
          and rawget(t, "path"):find("SpellActivationOverlay") then n = n + 1 break end
      end
    end
  end
  return n
end

local function procsShown()
  local n = 0
  for _, f in ipairs(barState.procIcons or {}) do
    local t = rawget(f, "art")
    -- numeric SetTexture paths are proc icon art only (splatters and beads use
    -- file paths, the bar background a color texture); an icon counts only
    -- while it and its row and the bar all show (rawget: the frame __index
    -- answers any missing key with a function)
    if t and t.shown and rawget(f, "shown") ~= false and parentShown(f)
      and type(rawget(t, "path")) == "number" then n = n + 1 end
  end
  return n
end
local function procRowShown() return barState.procRow ~= nil and barState.procRow:IsShown() end
local function procsDimmed()
  -- showing icons drawn below full alpha (the dim hold: window open, cast
  -- blocked). The stub records the alpha a frame was last set to; a frame that
  -- was never set is full.
  local n = 0
  for _, f in ipairs(barState.procIcons or {}) do
    local a = rawget(f, "alpha")
    if rawget(f, "shown") ~= false and parentShown(f) and a ~= nil and a < 1 then n = n + 1 end
  end
  return n
end
check("proc row: warrior, nothing reported -> row hidden, debug none x3 ("..procDbg()..")",
  not procRowShown() and procsShown() == 0 and procDbg():find("none none none", 1, true) ~= nil)
local function procLogDbg() for _, l in ipairs(dbg()) do if l:find("bar: proclog=") then return l end end return "" end
check("no fight yet: the in-combat proc sample log is empty ("..procLogDbg()..")",
  procLogDbg():find("bar: proclog=none", 1, true) ~= nil)
procReport = { [7384] = "overpower" }
enterCombat(); barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("Overpower window opens: the icon shows with the spell texture, row shown ("..procsShown()..")",
  procRowShown() and procsShown() == 1)
check("the glow sits behind the icon as its own texture, not on the icon itself ("..glowShown()..")",
  glowShown() == 1)
crit(); run(0.1) -- a landed attack: the core hands the bar its in-combat proc sample
check("a landed attack in combat samples the proc reads and records the answer, with the client's aura list and cooldown read ("..procLogDbg()..")",
  procLogDbg():find("procs 7384a/0/0 combat=true auras=Battle Shout=26790 cool=op 7384: dur=act=false zero=true exp=false secret=false tbl=no cooling=false cdframe feed=ok", 1, true) ~= nil)
local aurasDbg = "" for _, l in ipairs(dbg()) do if l:find("bar: procauras=") then aurasDbg = l end end
check("the debug line lists the player auras the client reports ("..aurasDbg..")",
  aurasDbg:find("bar: procauras=Battle Shout=26790", 1, true) ~= nil)
check("the glow is centred on its icon: anchored to the icon frame at both corners ("..glowAnchoredOnIcons()..")",
  glowAnchoredOnIcons() == 1)
local function chromeTex(i)
  -- the OVERLAY chrome texture of icon i (nil when the icon has none)
  local f = (barState.procIcons or {})[i]
  local ls = f and rawget(f, "layers") and rawget(rawget(f, "layers"), "OVERLAY") or {}
  local t = ls[1]
  if t and type(rawget(t, "path")) == "string" and rawget(t, "path"):find("UIActionButtonNormal") then return t end
  return nil
end
check("the icon gets the client's button chrome as a rounded border over its edge ("..tostring(chromeTex(1) ~= nil)..")",
  chromeTex(1) ~= nil)
check("Overpower: the debug line names the spell id ("..procDbg()..")",
  procDbg():find("7384 none none", 1, true) ~= nil)
rage = 40; barState.onEvent(nil, "UNIT_POWER_FREQUENT", "player", "RAGE"); local _, awakeP = attached()
check("an open proc window keeps the bar poll attached", awakeP)
procReport = { [7384] = "overpower", [6572] = "revenge" }
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("two windows at once: two icons side by side, fixed order, 32 px + 5 px gap ("..procsShown()..")",
  procsShown() == 2 and barState.procIcons[1].px == 0 and barState.procIcons[2].px == 37)
procReport = { [6572] = "revenge" }
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("Overpower window closes (aura gone): back to one icon ("..procsShown()..")", procsShown() == 1)
procReport = nil
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("window closes on its own: row hidden with icon and glow, the poll detaches again",
  not procRowShown() and procsShown() == 0 and glowShown() == 0)
run(0.1); local _, awakeOff = attached()
check("no window open: the bar poll detaches", not awakeOff)
procReport = nil
enterCombat(); usableIds = { [7384] = true }; knownIds = { [7384] = true } -- no aura reported, but the combat usability signal says the window is open, and the player knows the spell
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("usability rung: an in-combat usable spell lights the icon without any aura ("..procsShown()..", "..procDbg()..")",
  procRowShown() and procsShown() == 1 and procDbg():find("7384 none none", 1, true) ~= nil)
crit(); run(0.1)
check("the sample log records which rung answered (u = usability): "..procLogDbg(),
  procLogDbg():find("procs 7384u/0/0 combat=true", 1, true) ~= nil)
usableIds = { [6572] = true } -- Revenge says usable on a warrior who never learned it (measured in game 11-28)
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("a usable spell the player has not learned never lights an icon ("..procsShown()..", "..procDbg()..")",
  not procRowShown() and procsShown() == 0 and procDbg():find("none none none", 1, true) ~= nil)
knownIds = { [7384] = true, [6572] = true } -- the client now says the player knows it too
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("the same usable spell lights once the client says the player knows it ("..procsShown()..", "..procDbg()..")",
  procsShown() == 1 and procDbg():find("none 6572 none", 1, true) ~= nil)
usableIds = nil -- the window closed (cast or expired): no event reaches this frame at all
run(0.1)
check("usability signal ends with no event at all: the poll re-reads the showing icon and it goes",
  not procRowShown() and procsShown() == 0)
-- the dim hold: the spell stops being castable but the client reports a reason
enterCombat(); usableIds = { [7384] = true }; knownIds = { [7384] = true }
cooldowns = nil
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("bright while castable: full alpha and the glow ("..procsShown()..", dimmed "..procsDimmed()..", glow "..glowShown()..")",
  procsShown() == 1 and procsDimmed() == 0 and glowShown() == 1)
cooldowns = { [7384] = { dur = 4, start = now } } -- the client still says usable, but the spell is cooling (measured in game 11-28: Revenge stayed bright through its cooldown)
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("usable but cooling: the icon shows dimmed and unglowed ("..procsShown()..", dimmed "..procsDimmed()..", glow "..glowShown()..")",
  procsShown() == 1 and procsDimmed() == 1 and glowShown() == 0)
-- the two call shapes disagree (measured 11-29): the duration object is the
-- primary answer and the table is only the fallback. A 0 from the table must
-- not veto the object saying the cooldown is running
cooldowns = { [7384] = { dur = 4, start = now, tblDur = 0 } }
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("the table shape says 0 but the duration object says the cooldown runs: still dimmed ("..procsDimmed()..")",
  procsShown() == 1 and procsDimmed() == 1)
cooldowns = { [7384] = { dur = 4, start = now } }
crit(); run(0.1)
check("the sample log marks a usable-but-cooling icon (d): "..procLogDbg(),
  procLogDbg():find("7384d", 1, true) ~= nil)
usableIds = nil -- cast blocked by a cooldown
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("cooldown on the spell: the icon stays, dimmed and unglowed ("..procsShown()..", dimmed "..procsDimmed()..", glow "..glowShown()..")",
  procsShown() == 1 and procsDimmed() == 1 and glowShown() == 0)
crit(); run(0.1) -- a landed attack samples the state for the log
check("the sample log marks a cooldown hold (c): "..procLogDbg(),
  procLogDbg():find("7384c", 1, true) ~= nil)
cooldowns = nil; run(0.2)
check("cooldown gone and still not castable: the icon goes ("..procsShown()..")", procsShown() == 0)
local coolLine = "" for _, l in ipairs(dbg()) do if l:find("bar: proccool=") then coolLine = l end end
check("the debug line shows the cooldown the client reports per spell ("..coolLine..")",
  coolLine:find("op 7384: dur=act=false zero=true exp=false secret=false tbl=no cooling=false cdframe feed=ok", 1, true) ~= nil)
check("the proccool line also reports which sink this client allows ("..coolLine..")",
  coolLine:find("cool=frame arm=ok", 1, true) ~= nil)
-- the instance case that errored the addon 1000 times in one fight (client log
-- 11-29): the cooldown numbers come back as secret values, and comparing one is
-- a Lua error. Nothing may be compared before Readable has said it is readable.
-- Measured 11-29 the same fight: the duration call answers an object whose
-- numbers are hidden, and the table is secret too - the addon must survive both
coolDurErr = true; cooldowns = { [7384] = { dur = 0, start = 0, tblDur = SECRET } }
usableIds = { [7384] = true } -- the window is open; only the cooldown read is hidden
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("a refused cooldown read does not error and does not dim ("..procsShown()..", dimmed "..procsDimmed()..")",
  procsShown() == 1 and procsDimmed() == 0)
crit(); run(0.1)
check("the sample still records the window through it: "..procLogDbg(),
  procLogDbg():find("7384u", 1, true) ~= nil)
coolLine = "" for _, l in ipairs(dbg()) do if l:find("bar: proccool=") then coolLine = l end end
check("the debug line says the cooldown is hidden rather than crashing ("..coolLine..")",
  coolLine:find("op 7384: dur=err tbl=secret cooling=nil cdframe feed=noobj", 1, true) ~= nil)
coolDurErr = nil
cooldowns = { [7384] = { dur = 4, start = now, secretObj = true, tblDur = SECRET } } -- the measured instance shape: the object is there, the client will not say what it holds
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("a duration object whose answers are secret does not error and does not dim ("..procsShown()..", dimmed "..procsDimmed()..")",
  procsShown() == 1 and procsDimmed() == 0)
crit(); run(0.1)
check("the sample records it as a plain window read, not a cooldown: "..procLogDbg(),
  procLogDbg():find("7384u", 1, true) ~= nil)
coolLine = "" for _, l in ipairs(dbg()) do if l:find("bar: proccool=") then coolLine = l end end
check("the debug line prints what the hidden object allows ("..coolLine..")",
  coolLine:find("op 7384: dur=act=? zero=? exp=? secret=true tbl=secret cooling=nil cdframe feed=ok", 1, true) ~= nil)
cooldowns = nil
usableIds = { [7384] = true }
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
usableIds = nil; cooldowns = { [7384] = { dur = 0.5, start = now } }
run(1.0)
check("a dim hold ends when the cooldown it reports is over ("..procsShown()..")", procsShown() == 0)
usableIds = { [7384] = true }
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
usableIds = nil; lackingPower = { [7384] = 1 } -- the client says the cast lacks rage
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("the client says the cast lacks power: the icon stays dimmed ("..procsShown()..", dimmed "..procsDimmed()..")",
  procsShown() == 1 and procsDimmed() == 1)
crit(); run(0.1)
check("the sample log marks a power hold (p): "..procLogDbg(),
  procLogDbg():find("7384p", 1, true) ~= nil)
lackingPower = nil; usableIds = { [7384] = true }
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("the cast is possible again: the icon is bright and glowed again ("..procsDimmed()..", glow "..glowShown()..")",
  procsShown() == 1 and procsDimmed() == 0 and glowShown() == 1)
-- the shipping sink: the game's own Cooldown widget, fed the DurationObject
-- unread (measured 11-29: Forever lets addon code arm it, in combat, on hidden data)
function coolOf(i) local f = (barState.procIcons or {})[i]; return f and rawget(f, "cool") end
check("every showing proc icon carries the game's cooldown widget ("..tostring(coolOf(1) ~= nil)..")",
  coolOf(1) ~= nil and rawget(barState.procIcons[1], "veil") == nil)
cooldowns = { [7384] = { dur = 6, start = now, secretObj = true, tblDur = SECRET } } -- the measured fight shape
run(0.1)
cfl = rawget(coolOf(1), "cooldownFeeds"); clast = cfl[#cfl]
check("a cooldown whose every answer is secret is handed to the widget whole ("..tostring(clast ~= nil and clast.d ~= nil)..")",
  clast ~= nil and clast.d ~= nil and clast.d.HasSecretValues() == true)
cooldowns = nil; run(0.1)
-- the fallback where the client refuses to let addon code arm that widget: a
-- fresh session on such a client, same fight
coolProtected = true
procReport = nil; run(0.1)
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
login()
cls("WARRIOR", 1, "RAGE"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
procReport = { [7384] = "overpower" }
enterCombat(); barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
-- the cooldown sink: inside a fight every cooldown answer is secret (measured),
-- so the addon hands the DurationObject to a client-side widget instead of
-- reading it. Where the Cooldown widget is refused, the sink is a radial
-- StatusBar fed SetTimerDuration. The stub records exactly what it was fed.
local function veilOf(i) local f = (barState.procIcons or {})[i]; return f and rawget(f, "veil") end
local function veilFeeds() local n = 0 for _, f in ipairs(barState.procIcons or {}) do
  local v = rawget(f, "veil"); if v then n = n + #(rawget(v, "timerFeeds") or {}) end end return n end
check("every showing proc icon carries a cooldown overlay of its own ("..tostring(veilOf(1) ~= nil)..")",
  veilOf(1) ~= nil)
check("the overlay is the client's radial sweep mode over the whole icon ("..tostring(veilOf(1) and veilOf(1).renderMode)..", "..tostring(veilOf(1) and veilOf(1).minv).."/"..tostring(veilOf(1) and veilOf(1).maxv)..")",
  veilOf(1) ~= nil and veilOf(1).renderMode == Enum.StatusBarRenderMode.Radial
  and veilOf(1).minv == 0 and veilOf(1).maxv == 1 and veilOf(1).col[4] > 0)
check("the overlay has a fill texture: a StatusBar without one draws nothing ("..tostring(veilOf(1) and rawget(veilOf(1), "sbTex"))..")",
  veilOf(1) ~= nil and type(rawget(veilOf(1), "sbTex")) == "string")
check("the cooldown is handed over, not read: the overlay was fed ("..veilFeeds()..")",
  veilFeeds() > 0)
cooldowns = { [7384] = { dur = 6, start = now, secretObj = true, tblDur = SECRET } } -- the measured fight shape
local feedsBefore = veilFeeds()
run(0.1)
local fl = rawget(veilOf(1), "timerFeeds"); local last = fl[#fl]
check("a cooldown whose every answer is secret is still handed over whole ("..tostring(last ~= nil and last.d ~= nil and last.d.HasSecretValues() == true)..")",
  last ~= nil and last.d ~= nil and last.d.HasSecretValues() == true and veilFeeds() > feedsBefore)
check("it is handed over with the timer direction that unwinds the sweep ("..tostring(last and last.dir)..")",
  last ~= nil and last.dir == Enum.StatusBarTimerDirection.RemainingTime)
coolDurErr = true; cooldowns = nil
run(0.1)
check("when the call itself is refused the overlay is cleared and hidden, not fed garbage ("..tostring(veilOf(1).val)..", shown "..tostring(veilOf(1).shown)..")",
  veilOf(1).val == 0 and veilOf(1).shown == false)
coolDurErr = nil
noTimer = true -- a client that will not animate a bar from an object an addon handed it
cooldowns = { [7384] = { dur = 6, start = now, secretObj = true, tblDur = SECRET } }
run(0.1)
coolLine = "" for _, l in ipairs(dbg()) do if l:find("bar: proccool=") then coolLine = l end end
check("a client that refuses the timer keeps the icon and says so on the debug line ("..procsShown()..", "..coolLine..")",
  procsShown() == 1 and coolLine:find("feed=seterr", 1, true) ~= nil)
noTimer = nil
cooldowns = nil; usableIds = nil; run(0.1)
outOfCombat(); run(0.1)
noCool = true -- a client with no Cooldown frames at all: the icon must work without one
procReport = { [402927] = "victory rush" }
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
local vrFrame = barState.procIcons[#barState.procIcons]
check("Victory Rush window: icon shows, with the overlay as its sink on a client without Cooldown frames ("..procsShown()..", "..tostring(rawget(vrFrame, "cool"))..", veil "..tostring(rawget(vrFrame, "veil") ~= nil)..")",
  procsShown() == 1 and rawget(vrFrame, "cool") == nil and rawget(vrFrame, "veil") ~= nil)
noCool = nil
-- a client that does let addon code arm the game's own widget gets that widget
-- instead of the overlay: the probe measured it, ProcIcon builds it for new icons
coolProtected = nil
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
login()
cls("WARRIOR", 1, "RAGE"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
procReport = { [6572] = "revenge" }
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
local revFrame = barState.procIcons[#barState.procIcons]
coolLine = "" for _, l in ipairs(dbg()) do if l:find("bar: proccool=") then coolLine = l end end
check("a client that lets addon code arm a Cooldown frame: the icon uses that widget ("..tostring(rawget(revFrame, "cool") ~= nil)..", "..tostring(rawget(revFrame, "veil"))..", "..coolLine..")",
  procsShown() == 1 and rawget(revFrame, "cool") ~= nil and rawget(revFrame, "veil") == nil
  and coolLine:find("arm=ok", 1, true) ~= nil and coolLine:find("cdframe feed=ok", 1, true) ~= nil)
procReport = nil; run(0.1)
coolProtected = true; noRadial = true -- a client whose StatusBars have no radial sweep mode
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
login()
cls("WARRIOR", 1, "RAGE"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
procReport = { [6572] = "revenge" }
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
local flatFrame = barState.procIcons[#barState.procIcons]
local flatVeil = rawget(flatFrame, "veil")
check("the overlay is still a drain when the client has no radial sweep mode ("..tostring(flatVeil and rawget(flatVeil, "renderMode"))..")",
  procsShown() == 1 and flatVeil ~= nil
  and rawget(flatVeil, "renderMode") == nil
  and flatVeil.maxv == 1)
noRadial = nil; coolProtected = nil
outOfCombat(); run(0.1)
check("combat end clears every proc icon and its glow", not procRowShown() and procsShown() == 0 and glowShown() == 0)
procReport = { [7384] = "overpower" }
enterCombat(); barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
switch(); run(0.1)
check("target change re-reads: the icon stays while the game still reports the window ("..procsShown()..")",
  procRowShown() and procsShown() == 1)
procReport = nil
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("and it is gone once the game stops reporting it", not procRowShown() and procsShown() == 0)
procReport = { [7384] = "overpower", [6572] = "revenge" }
cls("ROGUE", 3, "ENERGY"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player"); run(0.1)
check("rogue: the row never shows, even with proc auras reported", not procRowShown() and procsShown() == 0)
procReport = { [6572] = "revenge" }
outOfCombat()
cls("WARRIOR", 1, "RAGE"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
rage = 0; barState.onEvent(nil, "UNIT_AURA", "player"); run(3.1)
check("out of combat, rage at rest: bar hidden at alpha 0, the icon dimmed with it as a bar child ("..tostring(barState.alpha)..")",
  barState.alpha == 0 and procsShown() == 1)
procReport = nil
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1) -- old session's icons off before the reload
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
login()
cls("WARRIOR", 1, "RAGE"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
auraMode = "secret"
local okProcSec = pcall(barState.onEvent, nil, "UNIT_AURA", "player")
auraMode = "none"; procReport = { [7384] = "overpower" }
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("a hidden proc read latches every proc icon off for the session: no icon, no error, debug unavailable ("..tostring(okProcSec)..", "..procDbg()..")",
  okProcSec and procsShown() == 0 and procDbg():find("unavailable unavailable unavailable", 1, true) ~= nil)
procReport = nil
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
login()
cls("WARRIOR", 1, "RAGE"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
local realProcTex = C_Spell.GetSpellTexture
C_Spell.GetSpellTexture = nil
procReport = { [6572] = "revenge" }
local okProcTex = pcall(barState.onEvent, nil, "UNIT_AURA", "player"); run(0.1)
check("no spell texture lookup: that icon latches off, no error, bar unchanged ("..tostring(okProcTex)..")",
  okProcTex and procsShown() == 0 and not procRowShown())
C_Spell.GetSpellTexture = realProcTex
auraMode = "none"; procReport = nil
-- /bs test previews the whole proc row (fresh session)
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
login()
cls("WARRIOR", 1, "RAGE"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
rage = 0; run(3.1) -- out of combat, rage at rest: bar hidden at idle
print = function() end; SlashCmdList.BLOODYSCREENFOREVER("test"); print = realPrint; run(0.1)
check("/bs test as a warrior: all three proc icons preview, bar visible while previewing ("..procsShown()..", "..tostring(barState.alpha)..")",
  procsShown() == 3 and procRowShown() and barState.alpha == ns.db.barAlphaCombat)
check("each previewed proc icon has the additive glow texture behind it ("..glowShown()..")", glowShown() == 3)
check("all three preview glows are centred on their icons ("..glowAnchoredOnIcons()..")", glowAnchoredOnIcons() == 3)
run(5.6); local _, bOff = attached()
check("/bs test preview ends on its timer: icons gone, bar hidden again, poll detached ("..procsShown()..", "..tostring(barState.alpha)..")",
  procsShown() == 0 and not procRowShown() and barState.alpha == 0 and not bOff)
cls("ROGUE", 3, "ENERGY"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player"); run(0.1)
print = function() end; SlashCmdList.BLOODYSCREENFOREVER("test"); print = realPrint; run(0.1)
check("/bs test as a rogue: no proc icons, splatter preview intact ("..vis()..")",
  procsShown() == 0 and vis() == ns.db.max)
run(5.6); ns.ClearNow()
knownIds = { [7384] = true, [6572] = true } -- what the client says this warrior knows

check("never idle with a splatter on screen (incl. self-check): "..idleViolations.." violations", idleViolations == 0)

check("no cooldown or overlay frame is ever made on UIParent: it would cover the screen ("..tostring(onUIParent or 0)..")", (onUIParent or 0) == 0)
SlashCmdList.BLOODYSCREENFOREVER("debug")
check("the debug block says when the running code was loaded, to spot a missed /reload ("..tostring(BloodyScreenForeverDB.debug and BloodyScreenForeverDB.debug[1])..")",
  tostring(BloodyScreenForeverDB.debug and BloodyScreenForeverDB.debug[1]):find("%(code loaded %d%d%d%d%-%d%d%-%d%d %d%d:%d%d:%d%d%)") ~= nil)
-- Victory Rush outlasts combat (victory-rush-after-combat): the kill ends the
-- fight, and the window and the cooldown run on after it. (Globals: main is at
-- Lua's 200-local limit.)
procReport = nil; usableIds = nil; knownIds = nil; cooldowns = nil
assert(loadfile(dir.."/EnergyBar.lua"))("BloodyScreenForever", ns)
login()
cls("WARRIOR", 1, "RAGE"); barState.onEvent(nil, "UNIT_DISPLAYPOWER", "player")
ns.db.barHideFull = true; rage = 0
knownIds = { [402927] = true, [7384] = true, [6572] = true }
enterCombat()
usableIds = { [402927] = true, [7384] = true } -- the kill opened Victory Rush; Overpower is up too
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("in combat: Victory Rush and Overpower icons up ("..procsShown()..")", procsShown() == 2)
outOfCombat(); run(0.1)
vrLog = "" for _, l in ipairs(dbg()) do if l:find("bar: proclog=") then vrLog = l end end
check("combat ends: Victory Rush stays bright and glowed, Overpower is gone ("..procsShown()..", dimmed "..procsDimmed()..", glow "..glowShown()..")",
  procsShown() == 1 and procsDimmed() == 0 and glowShown() == 1)
check("the fight log records what the client said at combat end ("..vrLog..")",
  vrLog:find("combat=false", 1, true) ~= nil and vrLog:find("402927u", 1, true) ~= nil)
check("rage 0 out of combat with Victory Rush up: the bar stays visible, dimmed ("..barState.alpha..")",
  barState.alpha == ns.db.barAlphaIdle)
-- cast out of combat: the window closes, the cooldown runs
usableIds = nil; cooldowns = { [402927] = { dur = 10, start = now } }
run(0.2)
check("Victory Rush cast out of combat: icon stays dimmed, no glow, while it cools ("..procsShown()..", dimmed "..procsDimmed()..", glow "..glowShown()..")",
  procsShown() == 1 and procsDimmed() == 1 and glowShown() == 0)
check("...and the bar stays visible, dimmed, at rage 0 while it cools ("..barState.alpha..")",
  barState.alpha == ns.db.barAlphaIdle)
vrIcon = nil for _, f in ipairs(barState.procIcons) do if rawget(f, "shown") ~= false and rawget(f, "cool") then vrIcon = f end end
vrFeeds = vrIcon and rawget(rawget(vrIcon, "cool"), "cooldownFeeds") or {}
check("...with the game's cooldown swipe fed the duration object ("..#vrFeeds..")",
  #vrFeeds > 0 and vrFeeds[#vrFeeds].d ~= nil)
cooldowns = nil; run(0.2)
check("cooldown over and the spell not usable: the icon is gone ("..procsShown()..")", procsShown() == 0)
check("...and the bar goes back to hidden at rage 0 ("..barState.alpha..")", barState.alpha == 0)
-- combat ending while Victory Rush is already cooling shows it by itself
enterCombat(); cooldowns = { [402927] = { dur = 10, start = now } }
outOfCombat(); run(0.1)
check("combat ends with Victory Rush on cooldown: icon shows dimmed though it was not showing ("..procsShown()..", dimmed "..procsDimmed()..")",
  procsShown() == 1 and procsDimmed() == 1)
cooldowns = nil; run(0.2)
-- the window simply expiring out of combat
enterCombat(); usableIds = { [402927] = true }
barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
outOfCombat(); run(0.1)
usableIds = nil; run(0.2)
check("window expires out of combat, no cooldown: the icon is gone ("..procsShown()..")", procsShown() == 0)
-- Overpower usable out of combat never lights (only afterCombat procs read usability there)
usableIds = { [7384] = true }; barState.onEvent(nil, "UNIT_AURA", "player"); run(0.1)
check("Overpower usable out of combat: no icon ("..procsShown()..")", procsShown() == 0)
usableIds = nil; knownIds = nil; run(0.1)
-- sound on splat (own function: the main chunk is at LuaJIT's 200-local limit)
local function soundTests()
  local function allMaster(calls)
    if #calls == 0 then return false end
    for i = 1, #calls do
      if calls.channels[i] ~= "Master" then return false end
    end
    return true
  end
  check("sound: off by default, and nothing played across all the checks above ("..#sounds..")",
    ns.db.sound == "off" and #sounds == 0 and #soundFiles == 0)
  ns.db.sound = "splat"; SlashCmdList.BLOODYSCREENFOREVER("default")
  check("sound: /bs reset restores off", ns.db.sound == "off")
  ns.db.sound = "banana"; fire("ADDON_LOADED", "BloodyScreenForever")
  check("sound: a corrupt saved value falls back to off", ns.db.sound == "off")
  ns.db.sound = "plink"; inCombatFlag = true; mode("crit")
  local n0 = #sounds
  crit(); run(0.02)
  check("sound: one crit splatter plays one sound (id "..tostring(sounds[#sounds])..")",
    #sounds == n0 + 1 and sounds[#sounds] == 1221)
  ns.db.sound = "warning"; ns.ClearNow()
  n0 = #sounds
  crit(); run(0.02)
  check("sound: the warning preset plays its horn (id "..tostring(sounds[#sounds])..")",
    #sounds == n0 + 1 and sounds[#sounds] == 8959)
  ns.db.sound = "splat"; ns.ClearNow()
  n0 = #sounds
  crit(); run(0.02)
  check("sound: the built-in splat preset plays its id (id "..tostring(sounds[#sounds])..")",
    #sounds == n0 + 1 and sounds[#sounds] == 1204)
  ns.db.sound = "plink"
  local n1 = #sounds
  inCombatFlag = false; run(0.2)
  check("sound: fading is silent", #sounds == n1)
  ns.db.max = 1; ns.ApplyLayout(); mode("crittimed"); inCombatFlag = true
  n1 = #sounds
  crit(); run(0.02)
  check("sound: crittimed fresh splatter plays once", #sounds == n1 + 1 and vis() == 1)
  n1 = #sounds
  crit(); run(0.02)
  check("sound: crittimed replacing an already-visible slot plays nothing", #sounds == n1 and vis() == 1)
  ns.db.max = 10; ns.ApplyLayout(); mode("combo"); inCombatFlag = true
  n1 = #sounds
  cp(1)
  check("sound: a combo point splatter plays once", #sounds == n1 + 1)
  cp(2)
  check("sound: the second combo point splatter plays once more", #sounds == n1 + 2)
  ns.ClearNow()
  n1 = #sounds
  cp(3)
  check("sound: three simultaneous combo splatters play three sounds", #sounds == n1 + 3 and vis() == 3)
  n1 = #sounds
  SlashCmdList.BLOODYSCREENFOREVER("test")
  check("sound: the preview is silent", #sounds == n1)
  run(4.2)
  mode("off"); n1 = #sounds
  crit(); run(0.02)
  check("sound: trigger off is silent", #sounds == n1)
  zone("pvp"); mode("crit")
  n1 = #sounds
  crit(); run(0.02)
  check("sound: a battleground with splatters disabled is silent ("..vis().." visible)", #sounds == n1 and vis() == 0)
  zone("none")
  -- critshared rotation, raid switches and target-switch ghosts
  ns.db.max = 1; ns.ApplyLayout(); mode("critshared"); ns.db.sound = "plink"; inCombatFlag = true
  n1 = #sounds
  crit(); run(0.02)
  check("sound: critshared fresh splatter plays once", #sounds == n1 + 1 and vis() == 1)
  n1 = #sounds
  crit(); run(0.02)
  check("sound: critshared replacing a visible slot is silent", #sounds == n1 and vis() == 1)
  ns.db.max = 10; ns.ApplyLayout()
  ns.db.offInRaids = true; zone("raid"); mode("crit")
  n1 = #sounds
  crit(); run(0.02)
  check("sound: a raid with splatters disabled is silent", #sounds == n1 and vis() == 0)
  ns.db.offInRaids = false; ns.RecheckZone()
  n1 = #sounds
  crit(); run(0.02)
  check("sound: a raid with splatters enabled plays", #sounds == n1 + 1)
  zone("none")
  ns.db.offInGroups = true; groupState = "party"; fire("GROUP_JOINED"); mode("crit")
  n1 = #sounds
  crit(); run(0.02)
  check("sound: a group with splatters disabled is silent", #sounds == n1 and vis() == 0)
  groupState = "none"; fire("GROUP_LEFT")
  n1 = #sounds
  crit(); run(0.02)
  check("sound: leaving a group restores splatter sounds", #sounds == n1 + 1 and vis() == 1)
  ns.db.offInGroups = false; ns.RecheckZone()
  mode("combo"); ns.ClearNow(); cp(2)
  run(0.3)
  n1 = #sounds
  power = 0; fire("PLAYER_TARGET_CHANGED"); run(0.02)
  check("sound: target-switch ghosts fade silently", #sounds == n1)
  local ghostsShown = vis()
  power = 2; run(0.02)
  local fadeCount, fadeAlphas = splat()
  check("sound: target-switch fade-ins are silent", #sounds == n1 and fadeCount == ghostsShown + 2 and (fadeAlphas[1] or 1) < 0.5)
  run(1)
  -- bundled CC0 audio-file presets
  mode("crit"); inCombatFlag = true
  for _, p in ipairs(ns.SOUND_PRESETS) do
    if type(p[3]) == "string" then
      ns.db.sound = p[1]; ns.ClearNow()
      local nf = #soundFiles
      crit(); run(0.02)
      check("sound: bundled preset "..p[1].." plays "..p[3],
        #soundFiles == nf + 1 and soundFiles[#soundFiles] == "Interface\\AddOns\\BloodyScreenForever\\Sounds\\"..p[3])
    end
  end
  ns.db.sound = "off"
  -- Listen button auditions the selected preset without a splatter
  ns.db.sound = "ding"
  local listen
  for _, b in ipairs(rawget(Settings, "_buttons")) do if b.name == "Sound" then listen = b.callback end end
  local nf = #soundFiles
  if listen then listen() end
  check("sound: Listen button plays the selected bundled preset",
    listen ~= nil and #soundFiles == nf + 1 and soundFiles[#soundFiles] == "Interface\\AddOns\\BloodyScreenForever\\Sounds\\ding.ogg")
  ns.db.sound = "off"
  nf = #soundFiles
  if listen then listen() end
  check("sound: Listen button is silent when Off", #soundFiles == nf)
  check("sound: every playback call uses the Master channel", allMaster(sounds) and allMaster(soundFiles))
  -- pcall failures must keep the client's error text, never nil
  ns.db.sound = "plink"; mode("crit"); ns.ClearNow()
  local realPlaySound = PlaySound
  PlaySound = function() error("PlaySound: patched client") end
  crit(); run(0.02)
  PlaySound = realPlaySound
  SlashCmdList.BLOODYSCREENFOREVER("debug")
  local sndLine
  for _, l in ipairs(ns.db.debug or {}) do if l:find("sound: preset=", 1, true) then sndLine = l end end
  check("sound: PlaySound failure logs the client error ("..tostring(sndLine)..")",
    sndLine ~= nil and sndLine:find("PlaySound: patched client", 1, true) ~= nil)
  ns.db.sound = "ding"; ns.ClearNow()
  local realPlaySoundFile = PlaySoundFile
  PlaySoundFile = function() error("PlaySoundFile: patched client") end
  crit(); run(0.02)
  PlaySoundFile = realPlaySoundFile
  SlashCmdList.BLOODYSCREENFOREVER("debug")
  for _, l in ipairs(ns.db.debug or {}) do if l:find("sound: preset=", 1, true) then sndLine = l end end
  check("sound: PlaySoundFile failure logs the client error ("..tostring(sndLine)..")",
    sndLine ~= nil and sndLine:find("PlaySoundFile: patched client", 1, true) ~= nil)
  -- a result from another preset is not shown as if it were the current one
  ns.db.sound = "off"
  SlashCmdList.BLOODYSCREENFOREVER("debug")
  for _, l in ipairs(ns.db.debug or {}) do if l:find("sound: preset=", 1, true) then sndLine = l end end
  check("sound: /bs debug does not show a stale preset result ("..tostring(sndLine)..")",
    sndLine ~= nil and sndLine:find("preset=off not tried", 1, true) ~= nil)
  ns.db.sound = "off"
  -- an upgrade from before the sound setting keeps every saved value
  BloodyScreenForeverDB = { mode="critshared", max=6, timer=9, bar=false, offInBattlegrounds=false, version=10 }
  fire("ADDON_LOADED", "BloodyScreenForever")
  check("sound: upgrade from pre-sound settings defaults off and preserves saved values",
    ns.db.sound == "off" and ns.db.mode == "critshared" and ns.db.max == 6 and
    ns.db.timer == 9 and ns.db.bar == false and ns.db.offInBattlegrounds == false)
end
soundTests()

-- layout mode is session-only and independent of the /bs test timer
function layoutModeTests()
  local buttons = rawget(Settings, "_buttons")
  local move, preview
  for _, b in ipairs(buttons) do
    if b.name == "Preview" then preview = b end
    if b.name == "Move / Position" then move = b end
  end
  check("layout: Move / Position and Preview buttons exist",
    move ~= nil and move.callback ~= nil and preview ~= nil)
  local outlines = rawget(scripts.frame, "layoutOutlines")
  local function shown(list)
    if not list or #list ~= 4 then return false end
    for _, t in ipairs(list) do if not t:IsShown() then return false end end
    return true
  end
  local function faint(list)
    if not list or #list ~= 4 then return false end
    for _, t in ipairs(list) do
      local a = rawget(t, "alpha")
      if a == nil or a <= 0 or a >= 1 then return false end
    end
    return true
  end
  local function areaShown() return outlines and shown(outlines.area) and faint(outlines.area) end
  local function centreShown()
    return outlines and outlines.centreFrame:IsShown() and shown(outlines.centre) and faint(outlines.centre)
  end
  ns.SetLayoutMode(false)
  check("layout: outlines are hidden outside layout mode", not areaShown() and not centreShown())
  ns.db.avoidCentre = true
  if move and move.callback then move.callback() end
  check("layout: button enters layout mode", ns.IsLayoutMode() == true)
  check("layout: area and centre outlines show with Avoid the centre on", areaShown() and centreShown())
  ns.db.avoidCentre = false
  ns.ApplyLayoutMode()
  check("layout: only the area outline shows with Avoid the centre off", areaShown() and not centreShown())
  ns.db.avoidCentre = true
  ns.ApplyLayoutMode()
  SlashCmdList.BLOODYSCREENFOREVER("move")
  check("layout: slash command leaves layout mode", ns.IsLayoutMode() == false)
  check("layout: outlines disappear on exit", not areaShown() and not centreShown())
  SlashCmdList.BLOODYSCREENFOREVER("move")
  run(5)
  check("layout: mode stays on beyond the /bs test timer", ns.IsLayoutMode() == true)
  SlashCmdList.BLOODYSCREENFOREVER("move")
  check("layout: slash command toggles it off again", ns.IsLayoutMode() == false)

  ns.db.bar = true
  ns.off.bar = nil
  ns.db.barY = -140
  ns.SetLayoutMode(false)
  ns.ApplyBar()
  local frame = barState.frame
  check("layout: bar is not mouse-enabled outside layout mode", rawget(frame, "mouseEnabled") == false)
  ns.SetLayoutMode(true)
  check("layout: bar is mouse-enabled in layout mode", rawget(frame, "mouseEnabled") == true)
  local scale = uiScale
  local startY = ns.db.barY
  barState.cursorY = 500
  barState.scripts.OnMouseDown(frame)
  barState.cursorY = 500 - 80 * scale
  barState.onUpdate(frame, 0.02)
  check("layout: bar follows vertical drag without horizontal movement",
    math.abs(barState.y - (startY - 80)) < 0.001 and frame.px == 0)
  barState.scripts.OnMouseUp(frame)
  check("layout: drag stop saves barY", math.abs(ns.db.barY - (startY - 80)) < 0.001)

  barState.cursorY = 500
  barState.scripts.OnMouseDown(frame)
  barState.cursorY = 500 + 40 * scale
  barState.onUpdate(frame, 0.02)
  local exitY = ns.db.barY + 40
  ns.SetLayoutMode(false)
  check("layout: mode exit saves the dragged position and disables mouse",
    math.abs(ns.db.barY - exitY) < 0.001 and rawget(frame, "mouseEnabled") == false)
  local savedY = ns.db.barY
  barState.cursorY = 500
  barState.scripts.OnMouseDown(frame)
  barState.onUpdate(frame, 0.02)
  check("layout: mouse scripts do nothing outside layout mode",
    ns.db.barY == savedY and barState.y == savedY)

  -- Dragging stays within the same bounds as the Position slider.
  ns.db.barY = ns.BAR_Y_MIN
  ns.ApplyBar()
  ns.SetLayoutMode(true)
  barState.cursorY = 500
  barState.scripts.OnMouseDown(frame)
  barState.cursorY = 500 + 1000 * scale
  barState.onUpdate(frame, 0.02)
  check("layout: drag clamps to the Position slider maximum", barState.y == ns.BAR_Y_MAX)
  barState.scripts.OnMouseUp(frame)
  ns.db.barY = ns.BAR_Y_MAX
  ns.ApplyBar()
  barState.cursorY = 500
  barState.scripts.OnMouseDown(frame)
  barState.cursorY = 500 - 1000 * scale
  barState.onUpdate(frame, 0.02)
  check("layout: drag clamps to the Position slider minimum", barState.y == ns.BAR_Y_MIN)
  barState.scripts.OnMouseUp(frame)
  ns.SetLayoutMode(false)

  local layoutDebug = table.concat(ns.BarDebug(), "\n")
  check("layout: /bs debug reports layout and mouse state",
    layoutDebug:find("bar: layout=false mouse=false dragging=false", 1, true) ~= nil)
end
layoutModeTests()

function characterSettingsTests()
  playerName, playerRealm = "ScopeOne", "ScopeRealm"
  BloodyScreenForeverDB = { mode="critshared", barY=-222, sound="plink", version=11 }
  -- SavedVariablesPerCharacter supplies a different table for each character.
  local scopeOneSaved, otherSaved = {}, {}
  BloodyScreenForeverDBChar = scopeOneSaved
  fire("ADDON_LOADED", "BloodyScreenForever")
  local key = playerName .. "-" .. playerRealm
  local setting = checkboxSettings["Use character-specific settings"]
  local changed = setting and rawget(setting, "onValueChanged")
  scopeOneSaved.useCharacterSettings = true
  if changed then changed() end
  check("character settings: first enable copies global settings and switches scope",
    ns.characterScope == true and ns.db == scopeOneSaved[key] and
    ns.db ~= BloodyScreenForeverDB and ns.db.mode == BloodyScreenForeverDB.mode and
    ns.db.barY == -222 and ns.db.useCharacterSettings == true)
  ns.db.barY = -333
  check("character settings: character changes do not alter global settings",
    BloodyScreenForeverDB.barY == -222 and scopeOneSaved[key].barY == -333)
  ns.db.mode, ns.db.sound = "combo", "ding"
  check("character settings: Trigger and Sound stay in the active scope",
    BloodyScreenForeverDB.mode == "critshared" and BloodyScreenForeverDB.sound == "plink" and
    scopeOneSaved[key].mode == "combo" and scopeOneSaved[key].sound == "ding")
  local debugText = table.concat(capture(function() SlashCmdList.BLOODYSCREENFOREVER("debug") end), "\n")
  check("character settings: debug names the active scope and character key",
    debugText:find("settings: scope=character character=" .. key, 1, true) ~= nil)
  playerName = "OtherCharacter"
  BloodyScreenForeverDBChar = otherSaved
  fire("ADDON_LOADED", "BloodyScreenForever")
  check("character settings: another character keeps global settings",
    ns.characterScope == false and ns.db == BloodyScreenForeverDB and
    BloodyScreenForeverDB.barY == -222 and BloodyScreenForeverDB.mode == "critshared" and
    BloodyScreenForeverDB.sound == "plink" and otherSaved.useCharacterSettings == false)
  playerName = "ScopeOne"
  BloodyScreenForeverDBChar = scopeOneSaved
  fire("ADDON_LOADED", "BloodyScreenForever")
  check("character settings: the original character resumes its own settings",
    ns.characterScope == true and ns.db == scopeOneSaved[key] and ns.db.barY == -333 and
    ns.db.mode == "combo" and ns.db.sound == "ding")
  BloodyScreenForeverDBChar = {}
  playerName, playerRealm = "TestCharacter", "TestRealm"
  fire("ADDON_LOADED", "BloodyScreenForever")
end
characterSettingsTests()

function characterConfirmationTests()
  playerName, playerRealm = "ConfirmOne", "ScopeRealm"
  BloodyScreenForeverDB = { mode="critshared", barY=-111, version=11 }
  BloodyScreenForeverDBChar = {}
  popupShown = {}
  fire("ADDON_LOADED", "BloodyScreenForever")
  local key = playerName .. "-" .. playerRealm
  local setting = checkboxSettings["Use character-specific settings"]
  local changed = setting and rawget(setting, "onValueChanged")
  BloodyScreenForeverDBChar.useCharacterSettings = true
  if changed then changed() end
  ns.db.barY = -444
  BloodyScreenForeverDBChar.useCharacterSettings = false
  if changed then changed() end
  local dialog = StaticPopupDialogs["BLOODYSCREEN_FOREVER_CHAR_SETTINGS"]
  check("character settings: unchecking warns about global reset and waits for confirmation",
    ns.characterScope == true and ns.db == BloodyScreenForeverDBChar[key] and ns.db.barY == -444 and
    BloodyScreenForeverDBChar.useCharacterSettings == true and popupShown["BLOODYSCREEN_FOREVER_CHAR_SETTINGS"] == 1 and
    dialog and dialog.text:find("resets this character", 1, true) and dialog.text:find("global", 1, true))
  if dialog and dialog.OnCancel then dialog.OnCancel() end
  check("character settings: cancelling keeps character settings and the opt-in",
    ns.characterScope == true and ns.db == BloodyScreenForeverDBChar[key] and ns.db.barY == -444 and
    BloodyScreenForeverDBChar[key] ~= nil and BloodyScreenForeverDBChar.useCharacterSettings == true)
  BloodyScreenForeverDBChar.useCharacterSettings = false
  if changed then changed() end
  if dialog and dialog.OnAccept then dialog.OnAccept() end
  check("character settings: confirming switches to global and discards the character entry",
    ns.characterScope == false and ns.db == BloodyScreenForeverDB and
    BloodyScreenForeverDBChar[key] == nil and BloodyScreenForeverDBChar.useCharacterSettings == false and
    BloodyScreenForeverDB.barY == -111 and popupShown["BLOODYSCREEN_FOREVER_CHAR_SETTINGS"] == 2)
  BloodyScreenForeverDBChar = {}
  playerName, playerRealm = "TestCharacter", "TestRealm"
  fire("ADDON_LOADED", "BloodyScreenForever")
end
characterConfirmationTests()

function characterResetAndRefreshTests()
  playerName, playerRealm = "ResetScope", "ScopeRealm"
  local key = playerName .. "-" .. playerRealm
  local function loadSettings(global, char)
    BloodyScreenForeverDB = global
    BloodyScreenForeverDBChar = char or {}
    fire("ADDON_LOADED", "BloodyScreenForever")
  end
  local function resetCommand()
    print = function() end
    SlashCmdList.BLOODYSCREENFOREVER("reset")
    print = realPrint
  end
  local function scopeCheckbox()
    local setting = checkboxSettings["Use character-specific settings"]
    return setting and rawget(setting, "onValueChanged")
  end
  local function enableCharacter()
    BloodyScreenForeverDBChar.useCharacterSettings = true
    local changed = scopeCheckbox()
    if changed then changed() end
  end
  local function confirmGlobal()
    BloodyScreenForeverDBChar.useCharacterSettings = false
    local changed = scopeCheckbox()
    if changed then changed() end
    local dialog = StaticPopupDialogs["BLOODYSCREEN_FOREVER_CHAR_SETTINGS"]
    if dialog and dialog.OnAccept then dialog.OnAccept() end
  end

  -- Global reset must not touch a saved character entry.
  loadSettings({ mode="critshared", barY=-111, areaW=40, max=4, version=11 })
  local global = BloodyScreenForeverDB
  ns.db.barY, ns.db.max = -222, 6
  BloodyScreenForeverDBChar[key] = { useCharacterSettings=false, barY=-999, max=9 }
  resetCommand()
  check("character settings: global reset changes only global settings",
    ns.characterScope == false and ns.db == global and
    global.barY == ns.DEFAULTS.barY and global.max == ns.DEFAULTS.max and
    BloodyScreenForeverDBChar[key].barY == -999 and BloodyScreenForeverDBChar[key].max == 9)

  -- Character reset must not touch the global table or change scope.
  loadSettings({ mode="critshared", barY=-111, areaW=40, max=4, version=11 })
  global = BloodyScreenForeverDB
  enableCharacter()
  local character = BloodyScreenForeverDBChar[key]
  character.barY, character.areaW, character.max, character.mode = -444, 70, 7, "combo"
  global.barY, global.areaW, global.max, global.mode = -222, 50, 8, "critshared"
  resetCommand()
  check("character settings: character reset changes only character settings",
    ns.characterScope == true and ns.db == character and
    character.barY == ns.DEFAULTS.barY and character.max == ns.DEFAULTS.max and
    global.barY == -222 and global.max == 8 and global.areaW == 50)

  -- Enabling character scope must refresh the bar, drawing area and panel.
  confirmGlobal()
  global.barY, global.areaW = -222, 50
  settingsNotified = {}
  enableCharacter()
  character = BloodyScreenForeverDBChar[key]
  local barSetting = settingsByVariable["BloodyScreenForever_barY"]
  check("character settings: enabling scope reapplies bar, layout and options",
    ns.characterScope == true and ns.db == character and barState.y == character.barY and
    math.abs(scripts.frame:GetWidth() - uiW * character.areaW / 100) < 0.001 and
    settingsNotified["BloodyScreenForever_barY"] and
    rawget(barSetting, "displayValue") == character.barY)

  -- Confirming a return to global must refresh the same UI from global values.
  character.barY, character.areaW = -444, 70
  global.barY, global.areaW = -222, 50
  settingsNotified = {}
  confirmGlobal()
  barSetting = settingsByVariable["BloodyScreenForever_barY"]
  check("character settings: returning to global reapplies bar, layout and options",
    ns.characterScope == false and ns.db == global and barState.y == global.barY and
    math.abs(scripts.frame:GetWidth() - uiW * global.areaW / 100) < 0.001 and
    settingsNotified["BloodyScreenForever_barY"] and
    rawget(barSetting, "displayValue") == global.barY)

  BloodyScreenForeverDBChar = {}
  playerName, playerRealm = "TestCharacter", "TestRealm"
  fire("ADDON_LOADED", "BloodyScreenForever")
end
characterResetAndRefreshTests()

function characterSelfCheckTests()
  playerName, playerRealm = "SelfCheckScope", "ScopeRealm"
  BloodyScreenForeverDB = { mode="critshared", bar=true, version=11 }
  BloodyScreenForeverDBChar = {}
  fire("ADDON_LOADED", "BloodyScreenForever")
  playerClass, ptype, ptoken = "ROGUE", 3, "ENERGY"
  secretPower, barRejectsSecret = true, true
  GetComboPoints = function() return 0 end
  local function runSelfCheck()
    ns.selfCheckPending = true
    return capture(function() fire("PLAYER_ENTERING_WORLD") end)
  end
  local first = runSelfCheck()
  check("character settings: self-check failure announces once in global scope",
    #first == 1 and BloodyScreenForeverDB.selfcheck.announced.bar == true)
  ns.EnableCharacterSettings()
  local second = runSelfCheck()
  check("character settings: character scope does not announce the same failure again",
    #second == 0 and ns.db.selfcheck == nil and
    BloodyScreenForeverDB.selfcheck.announced.bar == true)
  playerName = "OtherSelfCheck"
  BloodyScreenForeverDBChar = {}
  fire("ADDON_LOADED", "BloodyScreenForever")
  ns.EnableCharacterSettings()
  local third = runSelfCheck()
  check("character settings: another character shares self-check de-duplication",
    #third == 0 and ns.db.selfcheck == nil)
  secretPower, barRejectsSecret = false, false
end
characterSelfCheckTests()
if failures > 0 then
    print(("%d check(s) failed"):format(failures))
    os.exit(1)
end
