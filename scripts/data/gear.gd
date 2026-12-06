extends RefCounted
## Weapons, armor, charms, ammunition, crafting materials and recipes.
## Content scope, "Gear, ammo and loot". Every entry is tagged [S] scripture,
## [T] tradition or [G] invented by the game.
##
## Slots: a weapon (each character has their own line), the five worn pieces
## of the Armor of God (Eph 6:14-17) [S], and one charm.
## Tiers and their colours are fixed: Common white, Fine green, Masterwork
## blue, Unique gold, Witness pale silver, sorcery relic dark red.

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

## user: a member id, or "" for anyone. Stats are added to the member's own.
## price 0 means it is never sold.
const GEAR := {
	# --- weapons -------------------------------------------------------------
	"phase_blade": {"name": "Phase-Blade", "slot": "weapon", "user": "rhys", "tier": "common", "atk": 0, "price": 0,
		"desc": "Concord issue. Hums when drawn. [G]"},
	"tempered_blade": {"name": "Tempered Phase-Blade", "slot": "weapon", "user": "rhys", "tier": "fine", "atk": 7, "price": 260,
		"desc": "A smith in Bethabara reground the emitter. [G]"},
	"shepherds_staff": {"name": "Shepherd's Staff", "slot": "weapon", "user": "ilka", "tier": "common", "atk": 0, "price": 0,
		"desc": "Staff and sling, after David (1 Sam 17:40). [S]"},
	"olive_staff": {"name": "Olivewood Staff", "slot": "weapon", "user": "ilka", "tier": "fine", "atk": 5, "faith": 4, "price": 240,
		"desc": "Hard, oily, grown on the slopes above Bethabara. [G]"},
	"almond_rod": {"name": "Almond Rod", "slot": "weapon", "user": "ilka", "tier": "masterwork", "atk": 9, "faith": 10, "price": 0,
		"desc": "A rod that once budded overnight, as Aaron's did (Num 17:8). [S] reference, [G] item"},
	"reed_bow": {"name": "Hunter's Bow", "slot": "weapon", "user": "tamsin", "tier": "common", "atk": 0, "price": 0,
		"desc": "Tamsin's own. Rewrapped more times than she can count. [G]"},
	"yew_longbow": {"name": "Yew Longbow", "slot": "weapon", "user": "tamsin", "tier": "fine", "atk": 7, "price": 280,
		"desc": "A heavier draw. Arrows fly further and land harder. [G]"},
	"scrap_satchel": {"name": "Scrap Satchel", "slot": "weapon", "user": "pell", "tier": "common", "atk": 0, "price": 0,
		"desc": "Pell's bag of salvaged casings and fuses. [G]"},
	"rig_satchel": {"name": "Rig-Plate Satchel", "slot": "weapon", "user": "pell", "tier": "fine", "atk": 6, "price": 250,
		"desc": "Bombs packed in drilling-rig plate. Bigger bangs. [G]"},
	# --- the Armor of God slots (Eph 6:14-17) [S]; the pieces are [G] --------------
	"rope_girdle": {"name": "Rope Girdle", "slot": "belt", "tier": "common", "def": 1, "price": 20, "desc": "Plain and honest."},
	"leather_girdle": {"name": "Leather Girdle", "slot": "belt", "tier": "fine", "def": 3, "hp": 20, "price": 120,
		"desc": "Jackal hide, double-stitched."},
	"quilted_jerkin": {"name": "Quilted Jerkin", "slot": "breastplate", "tier": "common", "def": 3, "price": 40, "desc": "Wool between linen."},
	"scale_coat": {"name": "Bronze Scale Coat", "slot": "breastplate", "tier": "fine", "def": 7, "price": 300,
		"desc": "Scale armour like Goliath's, if smaller (1 Sam 17:5). [S] reference"},
	"sandals": {"name": "Sandals", "slot": "shoes", "tier": "common", "def": 1, "price": 15, "desc": "For the road."},
	"pilgrim_boots": {"name": "Pilgrim Boots", "slot": "shoes", "tier": "fine", "def": 2, "speed": 0.3, "price": 140,
		"desc": "Ready feet (Eph 6:15). Faster on the move. [S] reference"},
	"wicker_buckler": {"name": "Wicker Buckler", "slot": "shield", "tier": "common", "def": 2, "price": 30, "desc": "Light. Better than nothing."},
	"oxhide_shield": {"name": "Oxhide Shield", "slot": "shield", "tier": "fine", "def": 5, "faith": 2, "price": 220,
		"desc": "Oiled hide on a frame; it puts out flaming darts (Eph 6:16). [S] reference"},
	"felt_cap": {"name": "Felt Cap", "slot": "helmet", "tier": "common", "def": 1, "price": 15, "desc": "Keeps the sun off."},
	"bronze_helm": {"name": "Bronze Helm", "slot": "helmet", "tier": "fine", "def": 4, "hp": 30, "price": 200, "desc": "Dented, sound."},
	# --- charms ---------------------------------------------------------------------
	"olive_token": {"name": "Olive-Leaf Token", "slot": "charm", "tier": "fine", "hp": 40, "price": 0,
		"desc": "A dove's leaf in wax (Gen 8:11). Max HP +40. [S] reference"},
	"sabbath_stone": {"name": "Sabbath Stone", "slot": "charm", "tier": "unique", "faith": 6, "prayer_gain": 0.25, "price": 0,
		"desc": "Dropped by The One Who Waited. Prayer fills 25% faster. [G]"},
	"pedometer_charm": {"name": "Pedometer Charm", "slot": "charm", "tier": "unique", "encounter_rate": 0.5, "price": 0,
		"desc": "Dropped by Tally. Random encounters come half as often. [G]"},
	"humility_band": {"name": "Humility Band", "slot": "charm", "tier": "unique", "atk": 8, "def": 8, "exp_rate": 0.5, "price": 0,
		"desc": "Dropped by The Grinder. Half EXP; Attack and Defense +8. [G]"},
	"patience_band": {"name": "Band of Patience", "slot": "charm", "tier": "unique", "stand_window": 4, "price": 0,
		"desc": "Dropped by Again. The Stand Firm window is 4 frames longer. [G]"},
}

## What a member starts the game wearing.
const STARTING := {
	"rhys": {"weapon": "phase_blade", "breastplate": "quilted_jerkin", "shoes": "sandals"},
	"ilka": {"weapon": "shepherds_staff", "belt": "rope_girdle", "shoes": "sandals"},
	"tamsin": {"weapon": "reed_bow", "belt": "rope_girdle", "shoes": "sandals", "helmet": "felt_cap"},
	"pell": {"weapon": "scrap_satchel", "shoes": "sandals", "helmet": "felt_cap"},
}

## Ammunition. "infinite" kinds never run out. power multiplies the shot.
## Effects: "burn" (damage over time with a flame), "bleed" (extra Ward
## damage), "blast" (hits everything near the impact).
const AMMO := {
	"river_stone": {"name": "River Stones", "user": "ilka", "infinite": true, "power": 1.0, "ward": 1.0,
		"desc": "Smooth stones from the brook (1 Sam 17:40). [S] reference"},
	"flint_stone": {"name": "Flint Stones", "user": "ilka", "power": 1.25, "ward": 1.3, "price": 2,
		"desc": "Sharp-edged. +25% damage, +30% Ward damage. [G]"},
	"iron_stone": {"name": "Iron Shot", "user": "ilka", "power": 1.45, "ward": 1.6, "price": 4,
		"desc": "Cast iron. +45% damage, +60% Ward damage. [G]"},
	"reed_arrow": {"name": "Reed Arrows", "user": "tamsin", "infinite": true, "power": 1.0, "ward": 1.0,
		"desc": "Fletched river reed. [G]"},
	"barbed_arrow": {"name": "Barbed Arrows", "user": "tamsin", "power": 1.3, "ward": 1.6, "effect": "bleed", "price": 3,
		"desc": "Iron barbs. +30% damage and they tear at a guard. [G]"},
	"fire_arrow": {"name": "Fire Arrows", "user": "tamsin", "power": 1.2, "ward": 1.0, "effect": "burn", "price": 4,
		"desc": "Oil-soaked heads. Sets the target burning for 3 s. [G]"},
	"scrap_bomb": {"name": "Scrap Bombs", "user": "pell", "infinite": true, "power": 1.0, "ward": 1.2, "effect": "blast",
		"desc": "A tin of nails and powder. Hits everything near the burst. [G]"},
	"powder_bomb": {"name": "Powder Kegs", "user": "pell", "power": 1.6, "ward": 2.0, "effect": "blast", "price": 6,
		"desc": "Twice the powder, twice the noise. [G]"},
}

## Crafting materials, dropped by enemies or gathered.
const MATERIALS := {
	"iron_scrap": {"name": "Iron Scrap", "desc": "Plate and wire from Concord machines. [G]"},
	"jackal_hide": {"name": "Jackal Hide", "desc": "Tough, rank-smelling. [G]"},
	"reed_bundle": {"name": "Reed Bundle", "desc": "Straight river reed for shafts. [G]"},
	"flint": {"name": "Flint", "desc": "Knapped flint from the riverbed. [G]"},
	"locust_wing": {"name": "Locust Wing", "desc": "Thin as glass, and it rattles (Rev 9:9). [S] reference"},
	"ash_cloth": {"name": "Ashen Cloth", "desc": "Torn from a Marked robe. It smells of incense. [G]"},
}

## Recipes, by craft (content scope: Smithing, Weaving, Engineering).
## makes: [id, count]. needs: {material or item id: count}.
const RECIPES := {
	"barbed_arrows": {"craft": "Smithing", "makes": ["barbed_arrow", 20], "needs": {"reed_bundle": 1, "iron_scrap": 1}},
	"fire_arrows": {"craft": "Weaving", "makes": ["fire_arrow", 20], "needs": {"reed_bundle": 1, "oil": 1}},
	"flint_stones": {"craft": "Smithing", "makes": ["flint_stone", 20], "needs": {"flint": 2}},
	"iron_shot": {"craft": "Smithing", "makes": ["iron_stone", 20], "needs": {"iron_scrap": 2}},
	"powder_kegs": {"craft": "Engineering", "makes": ["powder_bomb", 10], "needs": {"iron_scrap": 1, "oil": 1}},
	"leather_girdle": {"craft": "Weaving", "makes": ["leather_girdle", 1], "needs": {"jackal_hide": 3}},
	"pilgrim_boots": {"craft": "Weaving", "makes": ["pilgrim_boots", 1], "needs": {"jackal_hide": 2, "iron_scrap": 1}},
	"bronze_helm": {"craft": "Smithing", "makes": ["bronze_helm", 1], "needs": {"iron_scrap": 4, "locust_wing": 1}},
	"almond_rod": {"craft": "Smithing", "makes": ["almond_rod", 1], "needs": {"ash_cloth": 2, "locust_wing": 2, "iron_scrap": 2}},
}


static func name_of(id: String) -> String:
	for table: Dictionary in [GEAR, AMMO, MATERIALS]:
		if table.has(id):
			return String(table[id]["name"])
	return id


static func tier_color(id: String) -> Color:
	if GEAR.has(id):
		return TIERS[GEAR[id]["tier"]]["color"]
	return TIERS["common"]["color"]
