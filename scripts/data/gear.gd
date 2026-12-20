extends RefCounted
## Weapons, armor, charms, ammunition, crafting materials and recipes.
## Content scope, "Gear, ammo and loot". Every entry is tagged [S] scripture,
## [T] tradition or [G] invented by the game.
##
## Slots: a weapon (each character has their own line), the five worn pieces
## of the Armor of God (Eph 6:14-17) [S], and one charm.
## Tiers and their colours are fixed: Common white, Fine green, Masterwork
## blue, Unique gold, Witness pale silver, sorcery relic dark red.

const Content := preload("res://scripts/data/content.gd")

const SLOTS := ["weapon", "belt", "breastplate", "shoes", "shield", "helmet", "charm"]
const SLOT_NAMES := {
	"weapon": "Weapon (Sword of the Spirit)", "belt": "Belt of Truth", "breastplate": "Breastplate of Righteousness",
	"shoes": "Shoes of Readiness", "shield": "Shield of Faith", "helmet": "Helmet of Salvation", "charm": "Charm",
}

const TIERS := {
	"common": {"name": "Common", "color": Color(0.92, 0.9, 0.86)},
	"fine": {"name": "Fine", "color": Color(0.5, 0.85, 0.45)},
	"masterwork": {"name": "Masterwork", "color": Color(0.45, 0.68, 1.0)},
	"unique": {"name": "Unique", "color": Color(1.0, 0.8, 0.3)},
	"witness": {"name": "Witness", "color": Color(0.85, 0.88, 0.95)},
	"relic": {"name": "Sorcery relic", "color": Color(0.7, 0.12, 0.12)},
}

## Gear: id -> {name, slot, user?, tier, price, desc, stat bonuses}, from the
## resource files in res://data/gear/ (one GearData per file). user is a member
## id, or absent for anyone. price 0 means it is never sold.
static var GEAR: Dictionary = Content.gear()

## What a member starts the game wearing.
const STARTING := {
	"rhys": {"weapon": "phase_blade", "breastplate": "quilted_jerkin", "shoes": "sandals"},
	"ilka": {"weapon": "shepherds_staff", "belt": "rope_girdle", "shoes": "sandals"},
	"tamsin": {"weapon": "reed_bow", "belt": "rope_girdle", "shoes": "sandals", "helmet": "felt_cap"},
	"pell": {"weapon": "scrap_satchel", "shoes": "sandals", "helmet": "felt_cap"},
}

## Ammunition, from res://data/ammo/ (AmmoData). "infinite" kinds never run
## out. power multiplies the shot. Effects: "burn" (damage over time with a
## flame), "bleed" (extra Ward damage), "blast" (hits everything near the impact).
static var AMMO: Dictionary = Content.ammo()

## Crafting materials, dropped by enemies or gathered, from res://data/materials/.
static var MATERIALS: Dictionary = Content.materials()

## Recipes, by craft (content scope: Smithing, Weaving, Engineering), from
## res://data/recipes/. makes: [id, count]. needs: {material or item id: count}.
static var RECIPES: Dictionary = Content.recipes()


static func name_of(id: String) -> String:
	for table: Dictionary in [GEAR, AMMO, MATERIALS]:
		if table.has(id):
			return String(table[id]["name"])
	return id


static func tier_color(id: String) -> Color:
	if GEAR.has(id):
		return TIERS[GEAR[id]["tier"]]["color"]
	return TIERS["common"]["color"]
