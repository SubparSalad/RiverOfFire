# Continuity notes

Choices the script makes where the story bible or content scope leave room, and
places where the script and the current build disagree. Each one says what the
script does and why. Change the bible or the build, then update this file.

## Decisions the script makes

| # | Topic | What the script does | Why |
| --- | --- | --- | --- |
| C1 | Scripture translation | Characters quote the **KJV**. Lines marked **(WEB)** use the World English Bible. | Both are public domain (bible, Voice rules). KJV is what people who learned scripture by heart in hand-copied books would most plausibly speak. |
| C2 | Halvard and the Decarchy | In the Prelude the Decarchy has nine magnates and an empty tenth chair, offered to Ilsabet. After she vanishes, Halvard takes it. | The bible needs Halvard as Ilsabet's first officer in the Prelude and as one of the Ten later. The empty chair does both and foreshadows Ilsabet's fate. [G] |
| C3 | The Venn family | Ilka's father **Caleb Venn**, a shepherd, died on the high pasture two years before the Opening; her mother **Miriam** died of fever four years before. Tobin is **nine**. Ilka raises him with Amos's help. | The bible says Ilka's mother died "years ago" and Tobin is her younger brother; the ages fit Ilka being six in the Prelude. Only Miriam appears across the chasm. [G] |
| C4 | Ys's origin | On Rhys's route Rhys carries Ys out in the escape pod; on Ilka's route Ilka finds Ys guarding Rhys beside the pod. | The bible says Ys is "pulled from the wreck in a salvaged maintenance frame." Both versions keep that. |
| C5 | Act I order | Crash → swallowing → Ashgate and the Lake → route chapter (Tombs or Wreck) → locusts (five months) → borrowed name → seraphs descend → Wellspring rig and Halvard → the angel. | Bible Act I beats 1-7, with the borrowed name placed before the seraphs as the bible lists it. |
| C6 | Grael's timing | Grael is delivered after Harrowmere is swallowed. Told "go home," he answers that his home went into the ground, and Ilka sends him to Ashgate instead. He joins the party in Sheol (Chapter 22). | The bible's Act III beat says Grael joins in Sheol; the route note says his home is gone when Harrowmere is swallowed. |
| C7 | The seraphs and the five months | The locust torment ends at five months as Revelation 9 says, and the Ten arrive just then to take credit for it. | Keeps the seraphs' "healing" a lie without making scripture's timeline depend on them. [S] Rev 9:5 for the five months, [G] the timing trick. |
| C8 | Act II order | Ebenhold → the oracle-house (Veyla or Tamsin) → Port Cassia (first Mark checkpoint, Sable forges papers) → the gate of Aurelion (Juno or Sable) → Corve → Vend → Amos's denial → the Witnesses → the uprooting → Ilsabet → war in heaven and the Seal → the burning. | The content scope's dungeon order (Port Cassia 6, oracle-house 7, Aurelion 8). Sable has to forge the papers before Juno can arrest him for it at the gate. |
| C9 | Who is swallowed | Every NPC in Harrowmere's chapel in Chapter 04 is one of the 412 and comes back as a rescued captive in Act III. | The bible says every rescued person is a named NPC. |
| C10 | The Babylon path's party | Juno and Hesper join Marked on both routes; Hesper is alive at the Act II turning point on Ilka's route too, because the offer comes before Aurelion burns. Doran is never Marked on this path, and if the LEAD turns on the Shore he is blinded on the road up, with the LEAD as his Ananias. | The bible rebuilds the party with "Juno and Hesper... already Marked, and Doran... unconverted," and keeps the door open until the Mark. [G] |
| C11 | The last captive | Unnamed and given no backstory or reward. | The eleventh-hour choice should be about the LEAD, not about who the captive is. [G] |
| C12 | Tamsin's count | Tamsin counts to seventy-seven, not four hundred and ninety. | Matt 18:22 reads "seventy times seven" in the KJV and "seventy-seven times" in some translations; the side story's name already uses 77. [T] |
| C13 | Teacher Selah and Amos | Selah taught Amos his letters when he was seven and she was forty, so she is 87 in the main game (Amos is 54). | Gives Naioth's teacher a link to the cast without touching the plot, which the bible forbids. [G] |
| C14 | The carved sheep in Act II and Act IV | In S-02, Ilka finds the sheep in Ilsabet's quarters and leaves it there. Ilsabet takes it back before the tower burns and has it in her coat in 29(c). | Lets both "The Carved Sheep" and the Act IV pavilion scene use the same object. [G] |
| C15 | Calder's late wife | Named **Liora**. | The bible says only that she died. "Ruth" was avoided because Ilka quotes the Book of Ruth in F-41. [G] |

## Where the script and the build differ

| # | Build (vertical slice) | Script | Suggested fix |
| --- | --- | --- | --- |
| B1 | Bethabara's elder is **Elder Miriam**. Ilka's mother is also **Miriam**. | The script keeps the build's name and gives Ilka a line about it in Chapter 21 ("You have my mother's name"). | **Done.** The build keeps the name and plays the 21(b) exchange (`scripts/town/town.gd`). |
| B2 | The slice's intro card says the swallowing was "seven days ago" and the seraphs have just come down. | In the full game the Gates are reached at the start of Act III, months after the swallowing. Chapter 21's Bethabara scenes are written for that. | When Act III is built, change the slice's intro cards; the dialogue itself mostly fits as written. |
| B3 | Bram's mother is **Hannah** (red shawl). Ashgate's coin-keeper is **Widow Hanna**. | The script keeps both and makes them different people, one from a farm, one from Ashgate. | Consider renaming one if testers mix them up. |
| B4 | The build had Ilka quote Psalm 23:4 in a modern wording ("Even though I walk..."). | The script quotes Psalm 23 in the KJV throughout ("Yea, though I walk..."). | **Done.** The waystone line in `scripts/field/field.gd` is KJV, with Rhys's 21(j) reply. |
| B5 | The build calls the denarius the currency ("ten denarii"). | The script uses denarii as the Way's currency and "credits" for the Concord's. | None; both are used on purpose. |
| B6 | The build's Bethabara scenes had short exchanges with Elder Miriam, Ezra and Rhys at the waystone. | Chapter 21 keeps every build line and adds lines after them. | **Done** for 21(a), (b), (j) and (l): the added lines play in the build. Lines that need Acts I-II (Joss "We've done it twice", the LEAD's line to Ezra about Aurelion, the conditional blocks) wait for those acts. |
| B7 | The slice starts in Act III, so Pell joins in Bethabara (side quest "Pell's Junk Run": three iron scrap) and Tamsin joins at a hunter's camp in the valley after the Porter ("Tamsin's Trail"). Pell greets Ilka as a neighbour and names Calder as swallowed; Tamsin names Reedwater. | Pell (or Calder) joins in Chapter 04, Tamsin (or Veyla) in Chapter 12. | Keep both side quests for the slice. When Acts I-II are built, they become the slice-only way in, or turn into Fellowship scenes for a member who is already in the party. |
