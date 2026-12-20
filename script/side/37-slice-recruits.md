# 37 · Slice Recruits: Pell's Junk Run and Tamsin's Trail

Slice only · Act III debug-start · Bethabara and the valley around the crater · Recruits Pell and Tamsin · Two inn Fellowship scenes

> **Sources.** [S] Matt 18:3 ("Except ye be converted, and become as little children"; Pell's arc, story bible) · [S] Matt 18:21-22 ("I say not unto thee, Until seven times: but, Until seventy times seven"; Tamsin's line about counting forgiveness alludes to it and does not quote it) · [S] Acts 2:42 (they continued stedfastly in fellowship, and in breaking of bread; the inn scenes) · [S] John 1:28 (Bethabara beyond Jordan; the town's name only) · [G] Pell's Junk Run, Tamsin's Trail, the iron scrap, the jackal pack and its torn-eared leader, Tamsin's camp, Reedwater, Hosea's inn, both Fellowship scenes and every line below

**This file is not part of the full game's story order.** The playable build
(the vertical slice) starts in Act III at Bethabara, Chapter 21, without Acts
I and II. In the full game Pell joins in Chapter 04 (the
[Pell-or-Calder choice](../act1/04-the-ground-opens.md) at Harrowmere) and
Tamsin in Chapter 12 (the
[Veyla-or-Tamsin choice](../act2/12-the-oracle-house.md) at the oracle-house).
The slice has neither chapter, so the owner chose two side quests as the
slice's way in:

| Slice | Full game | Notes |
| --- | --- | --- |
| 37(a) Pell's Junk Run, Bethabara | Chapter 04, Pell saved at Harrowmere | Pell greets Ilka as a neighbour from Harrowmere and names Calder as swallowed, which is true on the Pell route of Chapter 04. |
| 37(b) Tamsin's Trail, the valley, after the Porter | Chapter 12, Tamsin chosen at the oracle-house | Tamsin names Reedwater, the village the oracle-house raid destroyed. |
| 37(c) F-S1, F-S2 at the inn | Fellowship, Chapter 21 inn night (21(h)) | Written for the slice; they fit any later Bethabara night with the recruit in the party. |

Every line below is in the build word for word (`scripts/town/town.gd`,
`_pell_talk`; the inn scenes in `data/fellowship/`; `scripts/world/world_map.gd`,
`_tamsin_talk`). When Acts I-II are built, 37(a) and 37(b) stay as the
debug-start route only, and the inn scenes can play for a member who joined
the full-game way. See [Continuity](../continuity.md), B7.

---

## 37(a) BETHABARA · THE STREET · PELL'S JUNK RUN

*(A girl of twelve sits on an upturned crate in the street, a tin of nails in
her lap and soot to the elbows. PELL ASHGROVE.)*

**PELL:** Ilka! You got out! ...And you're the Concord one. Your drones out in the valley drop the best plate. I need three bits of iron scrap.

**RHYS:** They're not my drones.

**PELL:** They fall apart the same whoever owns them. Three scrap. Then I show you what I make.

[SYSTEM] Quest: Pell's Junk Run. Pell needs 3 Iron Scrap from Concord machines in the valley.

(Post-conversation, fewer than three scrap) **PELL:** Still need iron scrap. You've got {n}. Drones and warders drop it out in the valley.

{With three Iron Scrap}

**PELL:** Three! Good plate, too. Watch.

*(She packs the scrap with nails and powder from a tin, twists a fuse, and grins.)*

**PELL:** That's a bomb. I can make them all day. You're going down the hole after the Harrowmere people, aren't you?

**ILKA:** We are. It's dangerous, Pell.

**PELL:** Half my street's down there. And Calder. So it's dangerous for me if I stay, too.

**RHYS:** ...She's got a point.

[SYSTEM] Pell Ashgrove joins the party.
{End}

---

## 37(b) THE VALLEY · TAMSIN'S CAMP · TAMSIN'S TRAIL

*(After the Porter falls. A lean-to of red cloth in the north woods, a small
fire, and a young woman with a longbow who does not get up. TAMSIN REED.)*

**TAMSIN:** That's close enough. ...You're the ones who opened the gates.

**TAMSIN:** Since then the jackals have been bold. A big dog leads them. It took two of Bethabara's goats last night.

**TAMSIN:** The pack lairs in the scrub east of the stream. I'll track. You'll fight. Fair?

**RHYS:** You don't ask, do you?

**TAMSIN:** I asked. You just haven't answered.

[SYSTEM] Quest: Tamsin's Trail. Hunt the jackal pack's leader in the eastern scrub.

(Post-conversation, before the hunt) **TAMSIN:** East of the stream, in the scrub. The big one has a torn ear. Go.

[BATTLE] The pack leader: a torn-eared jackal and two of its pack, in the scrub east of the stream.

{After the pack leader falls}

**TAMSIN:** Torn ear. That's him. Clean work.

**ILKA:** Come with us. There are four hundred people under that crater, and we could use someone who can find a track in the dark.

**TAMSIN:** ...I lost a village once. Reedwater. I didn't get anyone back.

**TAMSIN:** All right. I'll come. Don't make me count how many times I forgive you.

[SYSTEM] Tamsin Reed joins the party.
{End}

---

## 37(c) BETHABARA · THE INN · FELLOWSHIP

*(These play on a rest at Hosea's inn after the first night's scene, F-22
"Elbows out, again", has played. One scene a night, Pell's first, each once,
only while that recruit is in the party. In the build each is a short
exchange with no choice; the grant is fixed.)*

### F-S1 "Clinkwhistle"

*Pell, Rhys and Ilka · The inn at Bethabara · Slice, after Pell's Junk Run · Values: Wonder · Pell and Rhys Affection +3*

**PARTY SPLIT**

*(That night, Pell can't sit still by the fire.)*

**PELL:** Rhys. Rhys. Do Concord soldiers sleep in their boots? Is that a rule? Who checks?

**RHYS:** Nobody checks. You just learn to.

**PELL:** Ilka, he sleeps in his boots. Like a tin soldier in a box. Wind him up and he marches.

**ILKA:** Leave him be, Pell. Eat your soup.

**PELL:** I'm going to make him a key. For his back. A big brass clinkwhistle key.

**RHYS:** ...Can it be a small one?

**PARTY REGROUP**

[SYSTEM] Fellowship · Pell and Rhys grow closer.

### F-S2 "Back to the wall"

*Tamsin, Rhys and Ilka · The inn at Bethabara · Slice, after Tamsin's Trail · Values: Protection, Self-reliance · Tamsin and Rhys Affection +3*

**PARTY SPLIT**

*(That night, Tamsin sits with her back to the wall, where she can see the door.)*

**RHYS:** You can sit nearer the fire. Nobody here bites.

**TAMSIN:** You wear their coat. I've watched a fox walk like a dog before. It still takes the hens.

**RHYS:** Fair. Watch me, then. See which way I run.

**TAMSIN:** ...I will.

**ILKA:** She watched you all through supper, Rhys. That's how she says thank you.

**TAMSIN:** It isn't. ...Pass the bread.

**PARTY REGROUP**

[SYSTEM] Fellowship · Tamsin and Rhys grow closer.
