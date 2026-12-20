extends Resource
## One of Widow Hanna's rewards for Lost Coins (story bible, "The four hidden
## sets": rewards at 5, 10, 20, 30 and 40 coins, a feast at 50; content
## scope, side quest "The Widow's Mite"), saved as a resource file in
## res://data/coin_rewards/. Content.coin_rewards() builds
## Collectibles.REWARDS from them. Hanna travels with the refugees to
## Ashgate, which comes later: until she does, GameState.hanna_rewards_due()
## lists what she owes and the Book of Deeds names the next reward.
##
## The widow and her lost piece of silver, Luke 15:8-10, and the widow's two
## mites, Luke 21:2, are [S]; Widow Hanna and what she gives are [G].

## Reward id ("hanna_05"). Must match the file name.
@export var id := ""
## Lost Coins found before Hanna gives it.
@export var coins := 5
## What the Book of Deeds calls it.
@export var name := ""
## An item, gear, ammo or material id she hands over (GameState.add_item),
## and how many. "" for none.
@export var item := ""
@export var count := 1
## A scene it opens instead of (or as well as) an item: the secret Fellowship
## scene "rejoice_with_me" at 50 coins. "" for none.
@export var scene := ""
## File order (lower first): the order she gives them in.
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var out := {}
	for p: Dictionary in get_property_list():
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and p["name"] not in ["id", "order", "source"]:
			out[p["name"]] = get(p["name"])
	return out
