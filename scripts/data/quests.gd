extends RefCounted
## The quest log (content scope, "The questline"): Main quests carry the
## story and cannot be skipped; Optional quests carry everything else, and
## companions join through them. Each quest is a list of stages; the log
## shows the current stage as the objective.

const QUESTS := {
	# --- main -------------------------------------------------------------------
	"expedition": {"title": "The Dry River Expedition", "kind": "main", "stages": [
		"Rest at Hosea's inn in Bethabara before the road.",
		"Cross the valley of the Dry River to the smoking crater.",
		"Go down through the crater to the Gates of Hades.",
	], "desc": "The ground opened under Harrowmere and took 412 people alive (Num 16:31-33) [S]. The trail leads to the crater east of Bethabara. [G]"},
	"the_seal": {"title": "The Seal", "kind": "main", "stages": [
		"Pray at the waystone and open the sealed door.",
		"Hold the gates against the Porter.",
		"Bring the rescued home to Bethabara.",
	], "desc": "The gates of Hades shall not prevail (Matt 16:18) [S]. The Porter and his rig hold them shut on the swallowed. [G]"},
	# --- optional ---------------------------------------------------------------
	"lost_ewe": {"title": "The Lost Ewe", "kind": "optional", "stages": [
		"Find the ewe that strayed from Bram's flock, somewhere along the stream.",
		"Bring the ewe home to Bram.",
	], "desc": "Leave the ninety-nine and go after the one (Luke 15:4-6) [S]. Bram's flock is [G]."},
	"pells_junk_run": {"title": "Pell's Junk Run", "kind": "optional", "stages": [
		"Pell needs 3 Iron Scrap from Concord machines in the valley.",
		"Bring the scrap to Pell in Bethabara.",
	], "desc": "Pell Ashgrove builds bombs out of Concord wreckage. She wants parts, and she wants to come along. [G] Recruits Pell."},
	"tamsins_trail": {"title": "Tamsin's Trail", "kind": "optional", "stages": [
		"A huntress has made camp in the north woods. Find her.",
		"Hunt the jackal pack's leader in the eastern scrub.",
		"Return to Tamsin's camp.",
	], "desc": "Tamsin Reed tracks what has been taking Bethabara's goats since the gates were opened. [G] Recruits Tamsin."},
}

## Optional entries for Uniques: hidden from the log until the Unique is met.
const UNIQUE_QUESTS := {
	"u_waited": {"title": "The One Who Waited", "hint": "Something waits in the valley for those who are still."},
	"u_tally": {"title": "Tally", "hint": "Something counts every step taken outside the walls."},
	"u_again": {"title": "Again", "hint": "Something notices when you try the same fight over and over."},
	"u_grinder": {"title": "The Grinder", "hint": "Something is watching you fight the same easy fights."},
}
