-- Run from the repository root with lua5.1.
local handlers, triggers, timers, sent = {}, {}, {}, {}
function registerNamedEventHandler(_, event, _, callback) handlers[event] = callback end
function deleteAllNamedEventHandlers() handlers = {} end
function tempRegexTrigger(pattern, callback)
  triggers[#triggers + 1] = {pattern = pattern, callback = callback}
  return #triggers
end
function tempPromptTrigger(callback) return tempRegexTrigger("prompt", callback) end
function killTrigger(id) triggers[id] = false end
function tempTimer(_, callback) timers[#timers + 1] = callback; return #timers end
function killTimer(id) timers[id] = false end
function send(command) sent[#sent + 1] = command end

local current = {id = "42", name = "Aran'Kesh, the Fleshrender"}
local refreshes = 0
local b = {
  supportsDynamicAliases = true,
  configuration = {enabled = true, system = "none", ["Silver Dragon"] = {attackStrat = "dragon"}},
  targetList = {current}, attacking = 1,
  attacksystem = {command = function(command) return command end},
  refreshAttackAliases = function() refreshes = refreshes + 1 end,
}
b.setShield = function(present, id)
  assert(id == current.id)
  b.shield = present
end
gmcp = {Char = {Status = {class = "Silver Dragon"}, Defences = {List = {{name = "dragonbreath"}}}},
  Room = {Info = {num = 1}}}
keneanung = {bashing = b}
dofile("DragonAttackStrategy.lua")

local function attack() return b.attacksystem.dragon("attackcommand", current) end
local function receive(pattern, ...)
  for _, trigger in ipairs(triggers) do
    if trigger and trigger.pattern:find(pattern, 1, true) then
      matches = {"", ...}
      trigger.callback()
      return
    end
  end
  error("Missing fixture trigger: " .. pattern)
end

assert(#sent == 0 and attack() == "gut")
assert(b.attacksystem.dragon("razecommand", current) == "razecommand")
handlers["keneanung.bashing.target.changed"]()
handlers["keneanung.bashing.target.changed"]()
assert(#sent == 1 and sent[1] == "consider 42")
receive("resistance against", current.name, "strong", "physical cutting")
assert(attack() == "gut") -- ignore resistance outside a recognized response
receive("looks .+", current.name)
receive("health remaining")
receive("resistance against", current.name, "strong", "physical cutting")
receive("prompt")
assert(attack() == "incantation")

gmcp.Room.Info.num = 2
handlers["gmcp.Room.Info"]()
assert(attack() == "gut")
handlers["keneanung.bashing.target.changed"]()
receive("looks .+", current.name)
receive("health remaining")
receive("prompt") -- ordinary CONSIDER without the artifact
handlers["keneanung.bashing.target.changed"]()
assert(#sent == 2 and attack() == "gut")

local before = refreshes
assert(keneanung.dragonBashing.recordResistance(42, "PHYSICAL CUTTING", true))
assert(attack() == "incantation" and refreshes == before + 1)
assert(keneanung.dragonBashing.recordResistance(42, "physical cutting", false))
assert(attack() == "gut")

b.shield = true
assert(attack() == "blast")
receive("Opening your great maw", "another denizen")
assert(b.shield)
receive("Opening your great maw", current.name)
assert(not b.shield)
gmcp.Char.Defences.Remove = {"dragonbreath"}
handlers["gmcp.Char.Defences.Remove"]()
assert(attack() == "summon lightning" and attack() == "summon lightning")
receive("to your belly")
assert(attack() == "gut")
b.shield = true
assert(attack() == false)
gmcp.Char.Defences.Add = {name = "dragonbreath"}
handlers["gmcp.Char.Defences.Add"]()
assert(attack() == "blast")
print("PASS: optional CONSIDER, room-scoped observations, manual observations, and GMCP Dragon strategy")
