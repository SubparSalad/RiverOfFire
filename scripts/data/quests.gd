extends RefCounted
## The quest log (content scope, "The questline"): Main quests carry the
## story and cannot be skipped; Optional quests carry everything else, and
## companions join through them. Each quest is a list of stages; the log
## shows the current stage as the objective.

const Content := preload("res://scripts/data/content.gd")

## Main and optional quests, from the resource files in res://data/quests/
## (one QuestData per file): id -> {title, kind, stages, desc}.
static var QUESTS: Dictionary = Content.quests()

## Optional entries for Uniques: hidden from the log until the Unique is met.
## From res://data/quests/uniques/: id -> {title, hint}.
static var UNIQUE_QUESTS: Dictionary = Content.unique_quests()
