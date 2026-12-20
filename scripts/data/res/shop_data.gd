extends Resource
## One shop's stock, saved as a resource file in res://data/shops/.

@export var id := ""
## Title over the stall ("Lydia's Stall").
@export var title := ""
## Item ids from res://data/items/, or material ids from res://data/materials/
## that carry a price, in display order.
@export var stock: PackedStringArray = PackedStringArray()
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"
