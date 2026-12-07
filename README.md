# BashingPlugins
A repository of different plugins for my bashing script. Most of these plugins were written on request or as a proof of concept
without putting too much time into testing.

As a result the plugins may be buggy, break in future versions or become obsolete as their functionality goes into the core
system.

If you need help with any of them, you can contact me, but depending on my time I may or may not be able to help you.

**THERE IS NO WARANTY THAT THE THINGS HERE DON'T BREAK ANYTHING.**

Plugins ending with the `.lua` ending are plugins tha should be added via `add file` in the `kconfig bashing`. XML files are
Mudlet plugins.

BashingPartyAnnounce.xml
------------------------

- announces the ID of the target to the party when switching targets.
- uses the events the basher emits.
- toggle on/off with `pt announce`
- call a single target with `ptarg`
 
ManuallyAddPossibleTarget.lua
-----------------------------

- allows the the user to add a possible target to the priority list without killing it first
- useful when hunting in a party in an area that has no prios yet
- use the alias `kconfig bashing addTarget [name|id]` where id is the ID of type of denizen you want to add to the list, or name is the name of the type of denizen you want to add to the list. There must be at least one of what you want to add to the list in your room.
 
NoSystem.lua
------------

- add support for pure server side queueing to the basher
- import the plugin into the basher, set `kconfig bashing system none` and restart mudlet
 
prependAttackQueue.lua
----------------------

- allows the user to specify a queue of commands to be run before the next attack on svo systems
- add new commands to that queue with the function `keneanung.bashing.addFirst(what)`

Autobasher.xml
----------------------

- automatically hits targets as soon as `keneanung.bashing.targetList` gets populated with new targets (like upon walking or as monster enters the room). It does **NOT** automatically walks and bash around without the user's input.
- toggle it on/off by using `kb auto` or `kconfig bashing auto`.

## DragonAttackStrategy.lua

This standalone Dragon strategy requires Bashing v1.10 or later and GMCP.
Download [DragonAttackStrategy.lua](DragonAttackStrategy.lua), add it through
`kconfig bashing` using **Add new file**, and reload your Mudlet profile. In
Dragon form, select it with `kconfig bashing attackstrat dragon`. Turn off
**Automatic razing** for that Dragon class if you want the strategy to handle
shields with Blast through the normal attack slot.

The strategy maintains dragonbreath, selects Blast against a shield when breath
is ready, and chooses between Gut and Incantation on unshielded targets.
It returns commands through Bashing's strategy API and requires no QeMistry
adapter. Each queue integration controls when it asks for the next command.

On first selecting a denizen during a room visit, the plugin sends one free
`consider <id>` alongside normal bashing. If your artifact reveals physical
cutting resistance, the plugin switches to Incantation. If the response gives
no resistance information, it continues with Gut and does not repeat Consider
for that ID. Observations are in memory for the current room visit.

Other Lua scripts can provide an observation for a denizen in the current room.

```lua
keneanung.dragonBashing.recordResistance(denizenId, "physical cutting", true)
```

Pass `false` for known non-resistance or `nil` to remove the observation. Updating
the observation for the selected target refreshes the pending damage alias.
A different local strategy registered as `dragon` should be disabled before
loading this example.

Run `lua5.1 tests/dragon-attack-strategy.lua` to exercise the plugin without a game connection.
