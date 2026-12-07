-- Load via kconfig bashing -> Add new file. Requires Bashing v1.10 or later.
keneanung = keneanung or {}
if keneanung.dragonBashing then keneanung.dragonBashing.dispose() end

local group = "keneanung.dragonBashing"
local plugin = {}
keneanung.dragonBashing = plugin

local weapons = {
  black = "acid", blue = "ice", gold = "psi",
  green = "venom", red = "dragonfire", silver = "lightning",
}
local bashing, strategy
local breathReady, summonTimer, scanTimer, scan
local roomId
local attempts, resistances, triggers = {}, {}, {}
local function listen(pattern, callback)
  local id = tempRegexTrigger(pattern, callback)
  triggers[#triggers + 1] = id
end
local function on(event, callback)
  registerNamedEventHandler(group, event, event, callback)
end
local function dragonClass()
  local status = gmcp and gmcp.Char and gmcp.Char.Status
  return tostring(status and status.class or ""):lower():match("^(%a+) dragon$")
end
local function target()
  return bashing and bashing.targetList[bashing.attacking]
end
local function selected()
  local status = gmcp and gmcp.Char and gmcp.Char.Status
  local config = bashing and status and bashing.configuration[status.class]
  return config and config.attackStrat == "dragon" and dragonClass()
end
local function refresh()
  if selected() and target() then bashing.refreshAttackAliases() end
end
local function normalized(name)
  return tostring(name or ""):lower():match("^%s*(.-)%s*$")
end
local function clearScan()
  if scanTimer then killTimer(scanTimer) end
  scanTimer, scan = nil, nil
end
local function currentRoom()
  local info = gmcp and gmcp.Room and gmcp.Room.Info
  return info and info.num and tostring(info.num)
end
local function syncRoom()
  local id = currentRoom()
  if id == roomId then return end
  clearScan()
  roomId, attempts, resistances = id, {}, {}
end

-- By ID, for the current room visit. A nil value removes an observation.
function plugin.recordResistance(id, damageType, resistant)
  syncRoom()
  id = tostring(id or "")
  if not roomId or not id:match("^%d+$") or normalized(damageType) ~= "physical cutting" then
    return false
  end
  if resistant ~= nil and type(resistant) ~= "boolean" then return false end
  if resistances[id] ~= resistant then
    resistances[id] = resistant
    local current = target()
    if current and tostring(current.id) == id then refresh() end
  end
  return true
end

local function considerTarget()
  syncRoom()
  local current = target()
  if not roomId or not selected() or not current or not bashing.configuration.enabled then return end
  local id = tostring(current.id)
  if not id:match("^%d+$") or attempts[id] or resistances[id] ~= nil then return end
  clearScan()
  attempts[id] = true
  scan = {id = id, name = normalized(current.name)}
  scanTimer = tempTimer(5, clearScan)
  send("consider " .. id, false)
end

local prompt = tempPromptTrigger(function()
  if not scan then return end
  if scan.health then clearScan() else scan.header = nil end
end)

listen([[^(.+) (looks .+|is .+|does not look .+|appears .+|seems .+|has an air .+|does not even register .+|almost glows .+)\.$]], function()
  if scan and not scan.health and normalized(matches[2]) == scan.name then scan.header = true end
end)
listen([[^(?:He|She|It|They) ha(?:s|ve) [0-9]+% health remaining\.$]], function()
  if scan and scan.header then scan.health = true end
end)
listen([[(?i)^(.+) has (?:a|an) (.+) resistance against (.+) damage\.$]], function()
  local current = target()
  if scan and scan.health and current and tostring(current.id) == scan.id
    and normalized(matches[2]) == scan.name then
    plugin.recordResistance(scan.id, matches[4], true)
  end
end)

local function clearSummon()
  if summonTimer then killTimer(summonTimer) end
  summonTimer = nil
end
local function setBreath(ready)
  local changed = breathReady ~= ready
  breathReady = ready
  if ready then clearSummon() end
  if changed then refresh() end
end
local function defenceList()
  local defs = gmcp and gmcp.Char and gmcp.Char.Defences
  if not defs or type(defs.List) ~= "table" then return end
  for _, defence in pairs(defs.List) do
    if defence.name == "dragonbreath" then setBreath(true); return end
  end
  setBreath(false)
end
local function summonStarted()
  if not selected() or breathReady or summonTimer then return end
  summonTimer = tempTimer(8, function()
    summonTimer = nil
    refresh()
  end)
  refresh()
end
listen([[^You .+ as you summon (?:acid|ice|psi|venom|dragonfire|lightning) to your belly\.$]], summonStarted)
listen([[^You are already summoning forth your breath, wyrm\.$]], summonStarted)
listen([[^Opening your great maw, you unleash an overpowering blast of .+? (?:at|into|towards?) (.+?)(?:, whose .+)?\.$]], function()
  local current = target()
  local name = normalized(matches[2])
  if not selected() or not current or not bashing.shield or normalized(current.name) ~= name then return end
  for _, item in ipairs(bashing.room or bashing.targetList) do
    if tostring(item.id) ~= tostring(current.id) and normalized(item.name) == name then return end
  end
  local ire = gmcp and gmcp.IRE and gmcp.IRE.Target
  if ire and ire.Info and ire.Info.id and tostring(ire.Info.id) ~= tostring(current.id) then return end
  bashing.setShield(false, current.id)
end)

local function install()
  local b = keneanung.bashing
  if not b or not b.attacksystem or not b.supportsDynamicAliases or not b.setShield then return end
  bashing = b
  strategy = function(command, current)
    local weapon = weapons[dragonClass()]
    if command ~= "attackcommand" or not weapon then
      return b.attacksystem.command(command, current)
    end
    if not current then return false end
    if breathReady == false and not summonTimer then return "summon " .. weapon end
    if b.shield then return breathReady == true and "blast" or false end
    local resistant = currentRoom() == roomId and resistances[tostring(current.id)]
    return resistant and "incantation" or "gut"
  end
  b.attacksystem.dragon = strategy
  defenceList()
end

on("keneanung.bashing.loaded", install)
on("keneanung.bashing.target.changed", considerTarget)
on("gmcp.Room.Info", syncRoom)
on("gmcp.Char.Defences.List", defenceList)
on("gmcp.Char.Defences.Add", function()
  local add = gmcp.Char.Defences.Add
  if add and add.name == "dragonbreath" then setBreath(true) end
end)
on("gmcp.Char.Defences.Remove", function()
  for _, name in pairs(gmcp.Char.Defences.Remove or {}) do
    if name == "dragonbreath" then setBreath(false); return end
  end
end)
on("gmcp.Char.Name", function()
  clearScan()
  clearSummon()
  roomId, attempts, resistances, breathReady = nil, {}, {}, nil
end)

function plugin.dispose()
  clearScan()
  clearSummon()
  for _, id in ipairs(triggers) do killTrigger(id) end
  killTrigger(prompt)
  deleteAllNamedEventHandlers(group)
  if bashing and bashing.attacksystem.dragon == strategy then bashing.attacksystem.dragon = nil end
end

install()
