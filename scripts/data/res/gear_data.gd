extends Resource
## One piece of gear (weapon, Armor of God piece or charm), saved as a resource
## file in res://data/gear/. Content.gear() builds Gear.GEAR from them.

## Key used in saves, equipment and recipes. Must match the file name.
@export var id := ""
@export var name := ""
## One of Gear.SLOTS: weapon, belt, breastplate, shoes, shield, helmet, charm.
@export var slot := "weapon"
## A member id for a personal weapon, or "" for anyone.
@export var user := ""
## One of Gear.TIERS: common, fine, masterwork, unique, witness, relic.
@export var tier := "common"
## 0 means it is never sold.
@export var price := 0
## Stat bonuses added to the wearer: hp, atk, def, faith, speed, and the
## multipliers or extras prayer_gain, encounter_rate, exp_rate, stand_window.
@export var stats: Dictionary = {}
@export_multiline var desc := ""
## The ability (data/abilities/) a wearer learns from it with AP, or "" for none.
@export var teaches := ""
## Sort order in menus (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var d := {"name": name, "slot": slot, "tier": tier, "price": price, "desc": desc}
	if user != "":
		d["user"] = user
	d.merge(stats, true)
	d["teaches"] = teaches
	return d
