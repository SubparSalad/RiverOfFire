extends RefCounted
## The full enemy and boss roster as data (content scope, "Dungeons and
## bosses"; combat spec, "Enemy factions"). Enemies live in data/enemies/
## (EnemyData, whose bestiary fields fill ENEMIES) and bosses in
## data/boss_roster/ (BossProfileData). Act threads place them: an enemy
## fights once an area's formation names it, a boss once its fight is built.
##
## The words below are the vocabulary the files use; the smoke test fails on
## any other word, so a typo shows up in CI and not in a fight.

const Content := preload("res://scripts/data/content.gd")

## Enemy id -> {id, name, family, ai, act, level, rank, unique, habitat,
## weak, resist, inflicts, behaviour, lore, source}.
static var ENEMIES: Dictionary = Content.bestiary()
## Boss id -> BossProfileData.to_dict().
static var BOSSES: Dictionary = Content.boss_roster()

const ACTS := ["prelude", "opening", "I", "II", "III", "IV", "optional"]
const FAMILIES := ["concord", "spirit", "marked", "beast"]
const AIS := ["shooter", "lunger", "brute", "caster"]
const RANKS := ["common", "captain", "elite"]
## Weaknesses and resistances (combat spec, "Enemy factions" and gifts).
const ELEMENTS := ["crushing", "beams", "fire", "psalm_of_rest", "discernment", "light", "mercy", "seal",
	"ranged", "stand_firm", "physical", "gifts", "stun", "torment", "burn"]
## Statuses (combat spec, "Status effects"), plus vigor_drain and knockdown.
const STATUSES := ["stun", "burn", "poison", "torment", "doubt", "forgetting", "silence", "zeal", "vigor_drain", "knockdown"]
## Behaviour tags on top of the base AI, for the act threads to wire up.
##   rally       Marked: +5% ATK to others within 10 m, max +25% (combat spec)
##   captain     buffs allies +20% ATK within 10 m until Broken
##   cover       stays behind cover and fires from range
##   swarm       comes in numbers, flanks
##   hide        goes unseen until close, betrays the party's position
##   vigor_drain hits drain Vigor
##   summon      calls more of its kind
##   heal        mends its allies
##   shield      guards an ally in front of it
##   explode     bursts when it falls
##   flee        runs when its allies fall
##   yield       can yield when beaten down (mercy)
##   grab        an unblockable purple grab
##   burrow      tunnels and comes up under a member
##   charge      a long straight rush
##   steal       takes an item or a skill slot
##   hover       floats out of melee reach between attacks
##   regen       mends itself over time
##   ambush      waits in the scenery
##   dark        stronger out of lamplight (Tartarus)
##   heat        stronger the longer the party stands still (Gehenna)
const BEHAVIOURS := ["rally", "captain", "cover", "swarm", "hide", "vigor_drain", "summon", "heal", "shield",
	"explode", "flee", "yield", "grab", "burrow", "charge", "steal", "hover", "regen", "ambush", "dark", "heat"]
const BOSS_KINDS := ["king", "uprooted", "mid", "raid", "optional", "final", "superboss", "fallen", "unwinnable"]
const WINS := ["defeat", "survive", "escape", "spare", "lose"]
const MOVE_KINDS := ["melee", "sweep", "lunge", "projectile", "beam", "area", "grab", "channel", "summon", "buff",
	"heal", "steal"]

## Stat curve the roster was scaled with (docs/design/tuning.md, "Roster"):
## a number set for the slice's level 12 grows like the party's own stat
## (combat spec, "Growth curves"), so a fight feels the same at any level.
const REF_LEVEL := 12


## Rhys's stat at a level: base + growth x (L - 1) + late x max(0, L - 50)^1.2.
static func party_curve(stat: String, level: int) -> float:
	var c: Dictionary = {"hp": [220.0, 38.0, 4.0], "atk": [24.0, 5.2, 0.6], "def": [18.0, 3.6, 0.4]}[stat]
	return float(c[0]) + float(c[1]) * (level - 1) + float(c[2]) * pow(maxf(0.0, level - 50.0), 1.2)


## How much a level-12 number grows by this level.
static func scale(stat: String, level: int) -> float:
	if stat == "exp":
		return pow(float(level) / REF_LEVEL, 2.3)
	if stat == "money":
		return float(level) / REF_LEVEL
	return party_curve(stat, level) / party_curve(stat, REF_LEVEL)


## Bosses of one act, in order.
static func bosses_in(act: String) -> Array:
	return BOSSES.keys().filter(func(k: String) -> bool: return BOSSES[k]["act"] == act)


## Enemies of one act, in order.
static func enemies_in(act: String) -> Array:
	return ENEMIES.keys().filter(func(k: String) -> bool: return ENEMIES[k]["act"] == act)
