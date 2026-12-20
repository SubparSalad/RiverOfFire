extends Resource
## One kind of fish in the fishing pool [G] (content scope, Fishing), saved as
## a resource file in res://data/fish/. Fishing.FISH is built from them: a
## bite at a spot draws from the fish of that water whose level the party's
## Fishing reaches, by weight.

## Fish id ("musht"). Must match the file name.
@export var id := ""
## The material the catch puts in the pack (data/materials/).
@export var material := ""
## The waters it bites in: "lake" (the Lake's jetty and shore), "stream" (the
## Dry River's stream, in the acts it has water).
@export var waters := PackedStringArray()
## Share of the bites it takes among the fish that can bite.
@export var weight := 10
## The party's Fishing level it needs (0: anyone with a line). Bait counts as
## one level more.
@export var level := 0
## Menu order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {"material": material, "waters": Array(waters), "weight": weight, "level": level}
