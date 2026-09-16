# Anansi and the Hollow of the Biloko — GDD / Concept Doc

Design source of truth. Rules, mechanics, story, and pillars live here.
Architecture and coding conventions live in `AGENTS.md`. Work items live in
`TASKS.md`. Full visual spec lives in `ART_BIBLE.md`. Do not create new design
docs — append to one of these four instead.

---

## 1. Pitch & Pillars

**Pitch:** A 2D Metroidvania where Anansi, the Akan spider trickster, ventures into
Biloko (Mongo/Nkundo-inspired) forest territory to obtain the Story Seed. Web-based
traversal, ability-gated exploration, and a choice-driven narrative.

| Pillar | Description |
|---|---|
| Fluid Traversal | Crawl, swing, glide, dash — fast and expressive. |
| Trickster Combat | Silk, traps, and evasion — not brute force. |
| Interconnected World | One map, ability-gated, full of shortcuts and secrets. |
| Adaptive Narrative | Choices shape the ending via the Choice Ledger. |
| Cultural Inspiration | Two African traditions, drawn on with care — not "generic African folklore." Frame publicly as *inspired by*, not *authentic retelling*: the Akan/Mongo pairing is an original fusion with no folkloric precedent. Get a cultural reader for the Biloko depiction before ship — they're the antagonist faction and currently thinner than Anansi. |

---

## 2. Story

Anansi hears whispers of the Story Seed, a primordial object that grows any tale
into reality, guarded by the Biloko in the Hollow of Stories. He enters believing
he can outwit them; the deeper he goes, the more the forest itself turns out to be
a story being rewritten by his own choices. He meets Old Aso (mentor), Nkolo
(merchant), the Python of the River (fast travel), and Mami Wata (prophecy) along
the way, and learns the Biloko are guardians of a legacy, not simple monsters.

At the climax the Biloko surround Anansi without attacking: *"You came for a
story, spider. But the Seed does not grant what is stolen. It only grows what you
truly are. Show us your web."* Anansi weaves a web from his Choice Threads; the
balance determines the ending.

**Themes:** the power of stories to shape identity; trickster ethics (when does
cunning become cruelty?); consequence (every choice leaves a thread); two
cultures in dialogue.

---

## 3. Core Resources (read this before touching any economy system)

Two separate, non-interchangeable resources. Do not merge them, rename them, or
let one silently convert into the other.

| Resource | What it is | Earned from | Spent on |
|---|---|---|---|
| **Story Threads** | 12 total, exploration collectibles/currency | Exploration, hidden areas | Traded to Nkolo for Bell Charms / Spirit upgrades. 3 collected unlocks Story Echo. |
| **Choice Threads** (Gold/Shadow/Silver) | Narrative-only resource | Dialogue and quest decisions ONLY (~8–10 fixed major decision points, each pre-tagged Gold/Shadow/Silver in the writing pass) | Determines the ending at the climax (Section 5). Never lost on death, at any difficulty. |
| **Spirit** | Ability resource | Passive regen over time; full refill at checkpoints | Spent by Web Sense |

Core traversal/combat abilities (Web Line, Silk Binding, Glide, Shapeshift,
Sankofa Recall) are earned **only** from bosses and hidden shrines — never
purchasable. Nkolo sells Bell Charms and Spirit-capacity upgrades only. This is a
hard rule: letting abilities be bought breaks the ability-gate design.

---

## 4. Anansi (Player Character)

Akan/Ashanti spider trickster. Cunning, curious, boastful, resourceful; learns
over the game that even a trickster faces consequences.

**Spider Form (default):** small black spider, gold-banded legs, white Sankofa
adinkra symbol on the abdomen (glows during Web Sense — this is the player's
learned "secret nearby" tell), large expressive eyes, fast/low-profile.

**Humanoid Form:** tall, slender, kente cloth over one shoulder, elongated
spider-like fingers, faint iridescent joints. Used for NPC dialogue, carrying
objects, narrow doors. Vestigial eye-facets near the temples bridge the two forms
visually. Full second playable form — budget real rigging/animation time, it's
used throughout, not just a late reveal.

### Core Abilities
| Ability | Input | Notes |
|---|---|---|
| Run | ←/→ | Slight acceleration |
| Jump | Space | Hold to extend |
| Wall Crawl | Hold vs. wall | Signature move |
| Wall Jump | Jump while crawling | Speed burst |
| Dash | Shift | Base move, no phasing |
| Web Sense | E | Reveals secrets/invisible enemies. Costs Spirit. |

### Metroidvania Abilities
| Ability | Unlock | Function |
|---|---|---|
| Web Line | Defeat Tolo | Swing/grapple |
| Silk Binding | Rootways shrine | Trap enemies / platform |
| Gossamer Glide | Canopy high perch | Air glide |
| Shapeshift | Termite Spires, first Hollow | Unlocks humanoid form |
| Story Echo | 3 Story Threads collected | Decoy for enemies/switches |
| Trickster's Step | Nkolo hidden quest | **Upgrades Dash** to phase through thin walls/attacks (not a separate move — see Section 3 rule above) |
| Web Bridge | Mami Wata's pool | Temp platforms — must not be the only route through required content, since Mami Wata is optional |
| Sankofa Recall | Late story event | Rewind position 3s |

### Combat
| Attack | Input | Notes |
|---|---|---|
| Silk Bite | X | Fast, low damage |
| Web Ball | X (humanoid) | Staggers |
| Silk Snare | Hold X | 3s trap |
| Web Lash | X after dash | Spin attack |
| Trickster's Gambit | Full meter + R | Fills via evasion/environment play, not damage dealt |

---

## 5. The Choice Ledger & Endings

8–10 fixed major decision points, each tagged Gold (Truth) / Shadow (Lie) /
Silver (Cunning) at write time — not an emergent tally the player can't predict.

| Ending | Requirement | Description |
|---|---|---|
| The Web of All Stories | Balanced (Gold+Silver > Shadow) | Anansi becomes Keeper of Woven Tales |
| The Spider Who Cried Wolf | Shadow-heavy | Anansi consumes the story; infinite tales, no one to tell them to |
| The Honest Fool | Gold-heavy, no Cunning | Returns the story; becomes an ordinary spider |
| The Biloko's Tale | Broke Nkolo's bargain (below) | Anansi becomes a cautionary tale |
| The Trickster's Oath | Balanced + Sankofa hidden quest | Lasting alliance with the Biloko |

**Nkolo's bargain (defines "The Biloko's Tale" trigger):** early on, Nkolo trades
Anansi a rare upgrade in exchange for a promise to leave one named Story Thread
untouched in the Rootways. Taking it anyway locks this ending regardless of
overall Ledger balance.

---

## 6. Enemies

**The Biloko** — root/bark forest spirits, glowing yellow eyes, bronze bells.
Give them at least one scene of real motivation (they lose stories when
strangers steal them) — they're guardians, not an obstacle course.

| Enemy | Behavior | Location |
|---|---|---|
| Bell-Stalker | Patrols, charges on sound | Fringe of Whispers |
| Root-Crawler | Climbs, drops on player | Rootways |
| Leaf-Mimic | Disguised, ambushes | Canopy of Lies |
| Termite Drone | Flies, spits acid | Termite Spires |
| Illusion-Thief | Fakes Story Threads | Canopy of Lies (Hard only) |
| Hollow Walker | Slow, front-invulnerable | Hollow of Stories |

| Boss | Arena | Gimmick |
|---|---|---|
| Tolo the Bell-Ringer | Bell clearing | Mimics player; Web Sense finds the real one |
| Mama Mbamba | Root chamber | Ceiling slams; Silk Binding to climb |
| Koko the Liar | Fading treetop platforms | Story Echo reveals truth |
| The Hollow King | Vertical spire | Waves of Hollow Walkers; crown is the weak point |
| The Story Seed | Central web | Puzzle boss — weave using earned Choice Threads |

---

## 7. NPCs

| NPC | Role |
|---|---|
| Old Aso | Mentor; translucent spider-spirit |
| Nkolo | Merchant — Bell Charms/Spirit upgrades only, never abilities |
| Python of the River | Fast travel via riddles |
| Mami Wata | Prophecy, optional pools |

---

## 8. World

| Biome | Guardian | Ability Gate |
|---|---|---|
| Fringe of Whispers | Tolo | None |
| The Rootways | Mama Mbamba | Silk Binding |
| The Canopy of Lies | Koko | Web Line, Glide |
| The Termite Spires | Hollow King | Wall Crawl, Glide |
| The Hollow of Stories | The Story Seed | All abilities |

Fast travel: Python of the River, riddle-gated. Collectibles: Story Threads,
Proverb Shrines (permanent small buffs), Bell Charms (equippable), Memory Webs
(lore).

---

## 9. Difficulty

| Parameter | Easy | Medium | Hard |
|---|---|---|---|
| Enemy damage | 1 mask | 1 mask ⚠ | 2 masks |
| Enemy speed/count | Slow/fewer | Normal | Fast/more+elites |
| Health pickups | Frequent | Normal | Rare |
| Spirit regen | Fast | Normal | Slow |
| Death penalty | None | Lose Spirit | Lose **Story Threads** since last save (never Choice Threads) |
| Map markers | Shown | Shown | Hidden |
| Boss patterns | Simplified | Normal | Extra phases |

⚠ Easy and Medium currently deal identical damage — only speed/count/pickups
differ. Confirm intentional, or give Medium 1.5–2 masks / Easy a damage-reduction
buff.

---

## 10. UI Behavior

**Start:** title, difficulty select, web-across-forest background.
**HUD:** health masks (top-left), Spirit bar (below health), Story Thread count
(top-center, "X/12"), Gambit meter (bottom-center), Web Sense cooldown
(bottom-left), optional minimap (top-right, unlocks on map fragment).
**Win:** "Anansi weaves the story," message varies by ending. **Loss:** "The
Biloko caught the spider."

*(Visual spec for all of the above — palettes, silhouettes, materials,
typography — lives in `ART_BIBLE.md`.)*

---

## 11. Audio Direction

| Area | Mood | Instruments |
|---|---|---|
| Fringe of Whispers | Curious, eerie | Kora, light percussion |
| Rootways | Tense, rhythmic | Deep drums, echoing chimes |
| Canopy of Lies | Airy, disorienting | Wind instruments, soft bells |
| Termite Spires | Percussive, driving | Talking drums |
| Hollow of Stories | Reverent, mysterious | Layered vocals, slow kora |
| Boss Fights | Urgent, chaotic | Fast drums, clashing metals |

Key SFX: web-line "thwip"+shimmer, Biloko bell (volume = proximity), Story
Thread chime, Web Sense hum, trap snap, death whisper-fade.
