# TASKS.md — Anansi and the Hollow of the Biloko
> Source of truth for all build tasks. Every Antigravity prompt must reference the row it is closing.
> Status: ✅ Done | 🔄 In Progress | ⬜ Queued | ❌ Blocked

---

## PHASE 1 — Foundation (Test Gym) — ✅ 10/10 Complete

| ID | System | File(s) | Status |
|----|--------|---------|--------|
| P1-01 | Movement FSM | `scripts/characters/anansi_spider.gd` | ✅ Done |
| P1-02 | Variable jump height | `scripts/characters/anansi_spider.gd` | ✅ Done |
| P1-03 | Dash | `scripts/characters/anansi_spider.gd` | ✅ Done |
| P1-04 | Wall crawl | `scripts/characters/anansi_spider.gd` | ✅ Done |
| P1-05 | Silk Bite | `scripts/characters/anansi_spider.gd` | ✅ Done |
| P1-06 | Silk Snare | `scripts/characters/anansi_spider.gd` | ✅ Done |
| P1-07 | Web Sense | `scripts/characters/anansi_spider.gd` | ✅ Done |
| P1-08 | GameState autoload | `scripts/singletons/game_state.gd` | ✅ Done |
| P1-09 | ChoiceLedger autoload | `scripts/singletons/choice_ledger.gd` | ✅ Done |
| P1-10 | Test Gym + TestDummy + HiddenSecret | `scenes/levels/test_gym.tscn` | ✅ Done |

---

## PHASE 2 — Vertical Slice (Fringe of Whispers)
> Total: 9 rooms (8 gameplay rooms + 1 boss room)
> Trap vocabulary: Bell Tripwires, Snare Pits, Fake Paths (see §Trap Objects below)

### Singletons & Systems — ✅ Complete
| ID | System | Status |
|----|--------|--------|
| P2-01 | HUD (CanvasLayer, all 5 elements) | ✅ Done |
| P2-02 | SceneManager autoload (player spawn) | ✅ Done |
| P2-07 | Bell-Stalker enemy FSM | ✅ Done |

### Trap Objects (build before rooms that use them)
| ID | System | File(s) | Status |
|----|--------|---------|--------|
| P2-T1 | Bell Tripwire trap | `scenes/objects/bell_tripwire.tscn` | ✅ Done |
| P2-T2 | Snare Pit trap | `scenes/objects/snare_pit.tscn` | ✅ Done |
| P2-T3 | Fake Path platform | `scenes/objects/fake_path.tscn` | ✅ Done |
| P2-T4 | Tall Grass tile overlay | `scenes/objects/tall_grass.tscn` | ✅ Done |
| P2-T5 | Firefly light pool | `scenes/objects/firefly_pool.tscn` | ✅ Done |

### Rooms
| ID | Room | Key Content | Status |
|----|------|-------------|--------|
| P2-10 | Room 1 — Forest Entry (Tutorial) | Basic traversal, environmental dressing | ✅ Done |
| P2-11 | Room 2 — Tall Grass Patrol | Bell-Stalker + Story Thread #1 | ✅ Done |
| P2-12 | Room 3 — Proverb Shrine | Narrative choice → ChoiceLedger | ✅ Done |
| P2-16 | Room 4 — Grass Ambush | Tall grass concealing 2 Bell-Stalkers + Bell Tripwires | ⬜ Queued |
| P2-17 | Room 5 — Tripwire Corridor | Bell Tripwire gauntlet, firefly safety pools | ✅ Done |
| P2-18 | Room 6 — Firefly Grove | Dark room, firefly pools = safe zones, Snare Pits in dark areas | ✅ Done |
| P2-19 | Room 7 — Snare Pit Gauntlet | Tall grass over Snare Pits, Story Thread #2 reward | ✅ Done |
| P2-20 | Room 8 — Fake Path Puzzle | Fake platforms, Web Sense reveals real ones, Story Thread #3 | ⬜ Queued |
| P2-21 | Room 9 — Tolo's Arena (Boss Room) | Circular clearing, hanging bells, boss gate | ⬜ Queued |

### Boss
| ID | System | Status |
|----|--------|--------|
| P2-22 | Tolo the Bell-Ringer (FSM + mimicry + illusory copies) | 🔄 Code complete, suite unrun |
| P2-23 | Tolo telegraph + charge attack | 🔄 Code complete, suite unrun |

---

## PROMPT LIBRARY

---

### P2-T1 — Bell Tripwire Trap

```
Build a Bell Tripwire trap object for Godot 4.

Context (Art Bible §4.3, GDD §6):
  Biloko set tripwires made of vine and bells across forest paths.
  Touching the wire rings the bells and alerts all Bell-Stalkers
  in the current scene — fits Biloko lore of using sound as a weapon.

Behaviour:
  - A thin horizontal Area2D (width 80px, height 8px) named BellTripwire.
  - Visible as a ColorRect (color #8C6A3F, 80×4px) — bell-bronze color.
  - Two small ColorRect "bell" nodes (8×12px, #8C6A3F) hanging at each end.
  - On body_entered (group "player"):
      1. Emit signal tripwire_triggered.
      2. Find all nodes in group "bell_stalker" in the current scene.
      3. Call alert_from_tripwire(global_position) on each one.
         (Bell-Stalker must implement this method — see P2-T1 Bell-Stalker update below.)
      4. Play a short tween: shake the bell ColorRects ±4px horizontally
         over 0.3s to sell the bell-ring visually.
      5. After triggering, disable the Area2D (one-time trigger).
  - Web Sense (web_sense_activated signal): briefly highlight the
    wire with a #C9962C glow for the sense duration so observant
    players can spot it before touching it.

Bell-Stalker update required:
  Add method alert_from_tripwire(trigger_position: Vector2) to
  scripts/characters/enemies/bell_stalker.gd:
    - Store trigger_position as charge_target.
    - Transition directly to ALERT state then CHARGE.
    - Add Bell-Stalker to group "bell_stalker" in its _ready().

Tasks:
1. Create scenes/objects/bell_tripwire.tscn (root: Area2D).
2. Create scripts/objects/bell_tripwire.gd with behaviour above.
3. Update scripts/characters/enemies/bell_stalker.gd:
   - Add to group "bell_stalker" in _ready().
   - Add alert_from_tripwire(trigger_position: Vector2) method.
4. Write tests/test_bell_tripwire.tscn:
   - Verify tripwire_triggered emits on player contact.
   - Verify Bell-Stalker in scene receives alert and transitions to CHARGE.
   - Verify tripwire only triggers once.
   - Verify Web Sense glow appears.

@export vars: bell_color (#8C6A3F), glow_color (#C9962C)
File: scripts/objects/bell_tripwire.gd
```

---

### P2-T2 — Snare Pit Trap

```
Build a Snare Pit trap object for Godot 4.

Context (GDD, Art Bible §5):
  Biloko dig shallow pits along forest paths and cover them with
  woven grass. Stepping in one tangles Anansi's legs, slowing
  movement temporarily. Fits the "forest implies order and intention"
  note from Art Bible §1.

Behaviour:
  - An Area2D named SnarePit, sized 64×16px (wide, shallow).
  - Visually: a ColorRect (color #4A3A26, 64×8px) — blends with
    the dirt floor. Tall grass TileMap overlay conceals it further.
  - On body_entered (group "player"):
      1. Emit signal snare_pit_triggered.
      2. Set player's run_speed to run_speed * slow_multiplier (default 0.4)
         for slow_duration seconds (default 2.0).
      3. After duration: restore original run_speed.
      4. Play entry tween: player node shakes ±3px for 0.2s.
      5. Pit remains active (can trigger repeatedly — punishes
         backtracking through the same trap).
  - Web Sense: reveal the pit with a #7A2E24 (blood-root red) glow
    for the sense duration — danger color per Art Bible §3.1.

Tasks:
1. Create scenes/objects/snare_pit.tscn (root: Area2D).
2. Create scripts/objects/snare_pit.gd with behaviour above.
3. Write tests/test_snare_pit.tscn:
   - Verify player run_speed reduced on entry.
   - Verify speed restored after slow_duration.
   - Verify pit can trigger multiple times.
   - Verify Web Sense glow is #7A2E24.

@export vars: slow_multiplier (0.4), slow_duration (2.0)
File: scripts/objects/snare_pit.gd
```

---

### P2-T3 — Fake Path Platform

```
Build a Fake Path platform for Godot 4.

Context (Art Bible §6 Illusion shader spec):
  Fake paths are Biloko-laid platforms of woven bark that look
  solid but crumble under weight. A sharp-eyed player can spot
  them by their slight flicker and cooler tint (Art Bible §6:
  illusion surfaces have lower opacity and cooler tint as a
  consistent "tell"). Web Sense makes them fully transparent,
  confirming they are fake.

Behaviour:
  - A StaticBody2D named FakePath with a CollisionShape2D
    (RectangleShape2D, 96×16px) and a ColorRect visual
    (color #4A3A26 but modulate Color(0.8, 0.85, 1.0, 0.75) —
    cooler, slightly transparent — the Art Bible "tell").
  - Idle: a subtle flicker tween cycling modulate.a between
    0.75 and 0.65 every 1.2s (slow, easy to miss but visible
    on close inspection).
  - On player landing (detect via body_entered on a thin
    Area2D child just above the surface):
      1. Start a crumble_timer (default 0.6s, @export).
      2. Play crumble tween: shake ColorRect ±2px, modulate.a
         drops to 0.4.
      3. On timer timeout: disable CollisionShape2D so player
         falls through. Emit signal path_crumbled.
      4. After 3.0s (respawn_delay, @export): re-enable
         collision and reset visual. Platform resets.
  - Web Sense: set modulate.a to 0.0 for sense duration —
    fully disappears, confirming it is fake.

Tasks:
1. Create scenes/objects/fake_path.tscn (root: StaticBody2D).
2. Create scripts/objects/fake_path.gd with behaviour above.
3. Write tests/test_fake_path.tscn:
   - Verify idle flicker tween is running.
   - Verify collision disables after crumble_timer.
   - Verify platform resets after respawn_delay.
   - Verify Web Sense sets modulate.a to 0.0.

@export vars: crumble_timer (0.6), respawn_delay (3.0)
File: scripts/objects/fake_path.gd
```

---

### P2-T4 — Tall Grass

```
Build a Tall Grass overlay object for Godot 4.

Context (Art Bible §3.2, §5.1):
  Fringe of Whispers dominant colors: #4A3A26 (base earth mid),
  #2E4A32 (deep forest green). Tall grass is a visual layer only —
  it conceals enemies and pits beneath it but has no collision.
  It sways gently via a looping tween.

Behaviour:
  - A Node2D named TallGrass containing several ColorRect
    "blade" children (4–6px wide, 32–48px tall, color #2E4A32)
    arranged in a cluster (total width ~64px).
  - Each blade sways independently: a looping Tween rotates
    each blade ±8 degrees with a slightly different period
    (0.8s to 1.4s) to avoid uniformity.
  - No collision. Purely visual — enemies and pits placed
    beneath/behind it are hidden by draw order (z_index = 1).
  - On Web Sense (connect to player web_sense_activated):
    briefly tint blades to #C9962C for sense duration —
    signals "something is hidden here."

Tasks:
1. Create scenes/objects/tall_grass.tscn (root: Node2D).
2. Create scripts/objects/tall_grass.gd with sway behaviour.
3. The scene should be easily tileable — designer places multiple
   instances side by side to cover a corridor.

@export vars: blade_count (5), sway_degrees (8.0),
              sway_period_min (0.8), sway_period_max (1.4)
File: scripts/objects/tall_grass.gd
```

---

### P2-T5 — Firefly Light Pool

```
Build a Firefly Light Pool object for Godot 4.

Context (Art Bible §3.2, §3.3):
  Fringe of Whispers accent: warm gold #C9962C (fireflies).
  Light = information — firefly pools mark safe zones.
  Never purely decorative: they correlate with something
  the player can act on (safe ground, no traps beneath).

Behaviour:
  - A Node2D named FireflyPool containing:
      - A PointLight2D (color #C9962C, energy 0.8,
        texture_scale 2.0) — the warm gold pool.
      - 3–5 small ColorRect "firefly" nodes (4×4px, #C9962C)
        that orbit the center in slow elliptical paths via
        looping Tweens (each with different period/radius).
  - The light gently pulses: energy tweens between 0.6 and
    1.0 over 2.0s in a loop (Art Bible §3.3 pulse period ~2–3s).
  - Gameplay rule: no traps (Snare Pits, Bell Tripwires,
    Fake Paths) may be placed within 96px of a FireflyPool
    center. This is a design constraint, not enforced in code —
    note it as a comment in the script.

Tasks:
1. Create scenes/objects/firefly_pool.tscn (root: Node2D).
2. Create scripts/objects/firefly_pool.gd with pulse and
   firefly orbit behaviour.

@export vars: light_color (#C9962C), pulse_min (0.6),
              pulse_max (1.0), pulse_period (2.0), firefly_count (4)
File: scripts/objects/firefly_pool.gd
```

---

### P2-12 — Room 3 (Proverb Shrine & First Narrative Choice)

```
Build Room 3 of the Fringe of Whispers in Godot 4.

Context (GDD §8):
  Purpose: first narrative choice. Player reads a Proverb Shrine
  and picks a response that logs a thread to ChoiceLedger and
  grants a small permanent buff via GameState.
  No enemies. Calm pacing after Room 2's encounter.
  Environmental identity: forest clearing, worn dirt path,
  2–3 FireflyPool instances for warm gold ambient light.

Verified autoload APIs:
  ChoiceLedger.add_choice(thread_type: String)
    valid types: "gold", "shadow", "silver"
  GameState.max_health — increase by 1 for gold buff
  GameState.max_spirit — increase by 10.0 for silver buff
  GameState.spirit_regen_rate — increase by 1.0 for shadow buff

Proverb Shrine behaviour:
  Area2D named ProphetShrine with a CollisionShape2D and Label:
  Text: "The spider who owns the story owns the world."
  On player entry: show CanvasLayer popup with proverb and buttons:
    [Claim it proudly]  → add_choice("gold")  + max_health += 1
    [Take it quietly]   → add_choice("shadow") + spirit_regen_rate += 1.0
    [Share it wisely]   → add_choice("silver") + max_spirit += 10.0
  On button press: hide popup, emit shrine_used, disable Area2D.
  After shrine_used: ExitTrigger activates with #C9962C PointLight2D.

Tasks:
1. Create scenes/levels/fringe_of_whispers/fringe_room_03.tscn
2. TileMap: medium clearing, flat ground, worn path visual.
3. Place 3 FireflyPool instances (scenes/objects/firefly_pool.tscn).
4. Instance ProphetShrine (scenes/objects/prophet_shrine.tscn —
   create if not exists).
5. Create scripts/objects/prophet_shrine.gd.
6. PlayerSpawn Marker2D at left edge.
7. ExitTrigger at right edge → fringe_room_04.tscn. Inactive
   until shrine_used fires.
8. Write tests/test_fringe_room_03_scene.tscn verifying all
   three choice branches, buff application, and exit activation.

@export on prophet_shrine.gd: gold_health_bonus (1),
  silver_spirit_bonus (10.0), shadow_regen_bonus (1.0)
```

---

### P2-16 — Room 4 (Grass Ambush)

```
Build Room 4 of the Fringe of Whispers in Godot 4.

Context:
  Purpose: teach the player that tall grass conceals threats.
  Two Bell-Stalkers hidden behind TallGrass clusters.
  Two Bell Tripwires across the main path — triggering one
  alerts both Bell-Stalkers simultaneously.
  FireflyPool at the entrance marks the safe starting zone.
  The lesson: use Web Sense to scout before walking into grass.

Layout:
  Wide corridor with two elevated ledges on the upper path
  (accessible via jump). Main lower path has tall grass sections.
  Upper path bypasses the Bell-Stalkers entirely — rewards
  players who explore vertically.

Tasks:
1. Create scenes/levels/fringe_of_whispers/fringe_room_04.tscn
2. TileMap: wide corridor, lower path + upper ledge path.
3. Place 3–4 TallGrass instances (scenes/objects/tall_grass.tscn)
   across the lower path mid-section.
4. Place 2 Bell-Stalker instances behind the tall grass clusters.
5. Place 2 BellTripwire instances (scenes/objects/bell_tripwire.tscn)
   across the lower path — one before each grass cluster.
6. Place 1 FireflyPool at the room entrance (safe zone marker).
7. PlayerSpawn at left edge.
8. ExitTrigger at right edge → fringe_room_05.tscn.
9. Write tests/test_fringe_room_04_scene.tscn:
   - Verify both Bell-Stalkers are in group "bell_stalker".
   - Verify tripwire triggers alert both stalkers.
   - Verify upper ledge path has no traps.

```

---

### P2-17 — Room 5 (Tripwire Corridor)

```
Build Room 5 of the Fringe of Whispers in Godot 4.

Context:
  Purpose: dedicated trap room — player navigates a corridor
  of Bell Tripwires with Bell-Stalkers already in ALERT state
  patrolling the room. Firefly pools mark safe gaps between wires.
  The lesson: firefly pools = safe ground, move between them.

Layout:
  Long horizontal corridor. 5 BellTripwire instances spaced
  across it with 80–100px gaps. FireflyPool instances placed
  in each gap between wires (safe zones). One Bell-Stalker
  at the far end already in ALERT (patrol_speed reduced to 0,
  facing the player entrance — a sentry variant).
  One hidden Story Thread alcove accessible only by wall-crawling
  up a vertical section near the room's midpoint.

Tasks:
1. Create scenes/levels/fringe_of_whispers/fringe_room_05.tscn
2. TileMap: long corridor, one vertical shaft midway for wall-crawl.
3. 5 BellTripwire instances across corridor.
4. FireflyPool in each gap between tripwires (4 pools total).
5. 1 Bell-Stalker at far end with patrol_speed set to 0 (sentry).
6. Vertical shaft mid-room with Story Thread #2 at top
   (Area2D named StoryThread_02, calls GameState.collect_story_thread()).
7. PlayerSpawn at left edge.
8. ExitTrigger at right edge → fringe_room_06.tscn.
9. Write tests/test_fringe_room_05_scene.tscn:
   - Verify 5 tripwires present.
   - Verify StoryThread_02 calls collect_story_thread().
   - Verify sentry Bell-Stalker has patrol_speed 0.
```

---

### P2-18 — Room 6 (Firefly Grove — Dark Room)

```
Build Room 6 of the Fringe of Whispers in Godot 4.

Context:
  Purpose: introduce darkness as a mechanic — the room is nearly
  pitch black except for FireflyPool safe zones. Snare Pits are
  hidden in the dark areas. The lesson: only move toward the light.
  This directly prepares the player for Web Sense being the only
  way to see Tolo's real form two rooms later.

Layout:
  Medium room. Ambient light set very low (CanvasModulate color
  #0D0A08 — near black). 5 FireflyPool instances create warm gold
  islands of safety. 3 Snare Pits hidden in dark floor areas
  between the pools. One Bell-Stalker patrols only within a
  FireflyPool radius (add patrol boundary at pool edge) —
  the light attracts it too, subverting the "light = safe" rule
  slightly to keep the player alert.

CanvasModulate setup:
  Add a CanvasModulate node to the room root with color #0D0A08.
  FireflyPool PointLight2D nodes will punch through this naturally.

Tasks:
1. Create scenes/levels/fringe_of_whispers/fringe_room_06.tscn
2. TileMap: medium room, flat with some platform variation.
3. CanvasModulate node (color #0D0A08) as child of root.
4. 5 FireflyPool instances as islands across the room.
5. 3 SnarePit instances in dark floor areas between pools.
6. 1 Bell-Stalker with patrol boundary restricted to one
   FireflyPool radius (PatrolStart/PatrolEnd Markers within
   80px of a pool center).
7. PlayerSpawn at left edge near a FireflyPool.
8. ExitTrigger at right edge → fringe_room_07.tscn,
   placed within a FireflyPool safe zone.
9. Write tests/test_fringe_room_06_scene.tscn:
   - Verify CanvasModulate is #0D0A08.
   - Verify 5 FireflyPools present.
   - Verify 3 SnarePits present.
   - Verify Bell-Stalker patrol stays within boundary.
```

---

### P2-19 — Room 7 (Snare Pit Gauntlet)

```
Build Room 7 of the Fringe of Whispers in Godot 4.

Context:
  Purpose: combine all introduced threats — tall grass, Snare Pits,
  and Bell-Stalkers in one gauntlet room. Story Thread #3 reward
  at the end for players who navigate it cleanly.
  The lesson: Web Sense reveals all hidden threats simultaneously —
  players who have been using it are rewarded here.

Layout:
  Wide room with tall grass across most of the floor. 4 Snare Pits
  hidden under grass clusters. 2 Bell-Stalkers patrolling.
  1 Bell Tripwire near the exit. Story Thread #3 behind a wall-crawl
  section on the far right. FireflyPool near entrance as a safe
  respite before the gauntlet begins.

Tasks:
1. Create scenes/levels/fringe_of_whispers/fringe_room_07.tscn
2. TileMap: wide room, mostly flat with one vertical wall section.
3. 5–6 TallGrass instances across floor.
4. 4 SnarePit instances hidden under grass (position beneath
   TallGrass nodes).
5. 2 Bell-Stalker instances patrolling.
6. 1 BellTripwire near the exit.
7. 1 FireflyPool at entrance.
8. Wall-crawl section on far right leading to Story Thread #3
   (Area2D named StoryThread_03, calls GameState.collect_story_thread()).
9. PlayerSpawn at left edge.
10. ExitTrigger at right edge → fringe_room_08.tscn.
11. Write tests/test_fringe_room_07_scene.tscn:
    - Verify 4 SnaresPits are present and hidden under TallGrass.
    - Verify StoryThread_03 calls collect_story_thread().
    - Verify BellTripwire near exit alerts both Bell-Stalkers.
```

> **Fix (2026-09-17) — room was not completable.**
> The TileMap had been converted to the TileMapLayer form the rest of the
> Fringe rooms do not use: the cells sat in a child `Layer0` node, on 4×
> coordinates (floor at row 72, pillar at column 208), while the node the room's
> own test reads — `TileMap` — held no layer data at all. The room's layout now
> lives on the `TileMap` node as `layer_0/tile_data`, rebuilt from
> `gen_room07.py`'s cell set (396 cells: ceiling row 0, side columns 0 and 63,
> four-row floor 18–21, pillar columns 52–53 rows 6–17, ledge columns 54–62 rows
> 6–7), matching every sibling room.
>
> Tasks 2/8's pillar spans floor to ceiling, which seals the ground route at
> x=1664 — so the Story Thread and the exit above it were reachable only by
> wall-crawling. Three `BridgePlatform` StaticBody2D steps (80×16, #4A3A26, at x =
> 1280 / 1408 / 1536) now climb from the floor surface (y=576) to the ledge
> (y=192) in 96px rises, well inside the ~138px jump, so the room completes
> left-to-right on foot. The wall-crawl remains as a shortcut, not the only route.

---

### P2-20 — Room 8 (Fake Path Puzzle)

```
Build Room 8 of the Fringe of Whispers in Godot 4.

Context:
  Purpose: final pre-boss puzzle room — introduces Fake Paths.
  Multiple platforms cross a deep pit. Some are real, some fake.
  Web Sense makes fake ones disappear, revealing the safe route.
  This directly teaches the mechanic needed to identify the real
  Tolo in the boss fight one room later.
  Calm, no enemies — deliberate contrast before the boss.

Layout:
  Vertical pit room. Left wall has PlayerSpawn. A series of
  10 platforms cross the pit — 6 real (StaticBody2D, solid color
  #4A3A26), 4 fake (FakePath scenes with cooler tint tell).
  Far right platform leads to the exit. No enemies.
  One FireflyPool on the starting ledge and one at the exit
  ledge — bookend safe zones.

Tasks:
1. Create scenes/levels/fringe_of_whispers/fringe_room_08.tscn
2. TileMap: left starting ledge, right exit ledge, deep pit center.
3. 6 real platform StaticBody2D nodes (ColorRect #4A3A26, 80×16px).
4. 4 FakePath instances (scenes/objects/fake_path.tscn) mixed in.
5. 2 FireflyPool instances (entrance and exit ledges).
6. PlayerSpawn on left ledge.
7. ExitTrigger on right ledge → fringe_room_09.tscn.
8. Write tests/test_fringe_room_08_scene.tscn:
    - Verify 4 FakePath instances present.
    - Verify FakePath collision disables after crumble_timer.
    - Verify Web Sense sets FakePath modulate.a to 0.0.
    - Verify real platforms never disable collision.
```

---

### P2-21 — Room 9 (Tolo's Arena — Boss Room)

```
Build Room 9 of the Fringe of Whispers in Godot 4.

Context (GDD §8):
  Circular clearing with hanging bell props around the perimeter.
  Boss gate seals left entrance when Tolo spawns.
  On Tolo's death: gate opens, exit appears.

Layout:
  Wide circular/oval clearing. 6–8 HangingBell StaticBody2D nodes
  around perimeter (placeholder ColorRect 20×40px, color #8C6A3F).
  No traps — clean arena for the boss fight.
  One FireflyPool at the entrance (removed/dimmed when boss spawns
  — the safety cue disappears, signaling danger).

Tasks:
1. Create scenes/levels/fringe_of_whispers/fringe_room_09.tscn
2. TileMap: oval clearing, solid boundary walls.
3. 6–8 HangingBell_1 through HangingBell_8 StaticBody2D nodes.
4. BossGate StaticBody2D at left entrance, starts disabled.
5. EntranceTrigger Area2D at left edge:
   On player entry:
     - Enable BossGate collision.
     - Dim FireflyPool (tween energy to 0.0 over 1.0s).
     - Instance scenes/characters/enemies/tolo.tscn at BossSpawn
       (guard with ResourceLoader.exists() check).
     - Connect tolo_defeated signal → open gate + show ExitTrigger.
6. BossSpawn Marker2D at arena center.
7. PlayerSpawn just inside left entrance.
8. 1 FireflyPool at entrance (dimmed on boss spawn).
9. ExitTrigger at right edge → scenes/levels/placeholder_end.tscn
   (create if not exists: Node2D + Label "Vertical Slice Complete.").
10. Write tests/test_fringe_room_09_scene.tscn:
    - Verify BossGate enables on player entry.
    - Verify FireflyPool dims on boss spawn.
    - Verify ExitTrigger appears after tolo_defeated.
    - Verify 6+ HangingBell nodes present.
```

---

### P2-22 — Tolo the Bell-Ringer (Boss FSM)

```
Build Tolo the Bell-Ringer boss for Godot 4.

Context (GDD §6, Art Bible §4.4):
  Tolo mimics Anansi's movement state with a 0.4s delay.
  Spawns 2 illusory copies at ±80–120px horizontal offset.
  Copies: 60% opacity, Color(0.49, 0.62, 0.69, 0.6) cool tint.
  Web Sense reveals real Tolo (#C9962C outline) and hides copies.
  Only real Tolo takes damage. Copies emit bell_ring_hit on hit.
  Defeat: real Tolo health 0 → emit tolo_defeated → queue_free all.

Verified player signals (AnansiSpider):
  web_sense_activated(duration: float)
  state_changed(old_state: State, new_state: State)
  AnansiSpider.State: IDLE, RUN, JUMP, WALL_CRAWL, DASH
  Player group: "player"

Tolo FSM (enum): IDLE, MIMIC, STAGGERED, DEFEATED

Tasks:
1. Create scenes/characters/enemies/tolo.tscn
   Root: CharacterBody2D, children: AnimatedSprite2D,
   CollisionShape2D (CapsuleShape2D), Area2D HurtBox.
2. Create scripts/characters/enemies/tolo.gd with FSM above.
3. Create scenes/characters/enemies/tolo_copy.tscn:
   Node2D, Sprite2D (ColorRect #4A3A26, 40×60px),
   modulate Color(0.49, 0.62, 0.69, 0.6).
   Script tolo_copy.gd: on_hit() returns 0, emits bell_ring_hit.
4. _ready(): find player, connect web_sense_activated +
   state_changed. Spawn 2 copies at ±offset from self.
5. On web_sense_activated(duration): outline real Tolo #C9962C,
   set copies modulate.a 0.0. Restore after duration.
6. On state_changed: queue mimic after 0.4s delay.
7. on_hit(damage): reduce health, queue_free if <= 0,
   emit tolo_defeated.
8. apply_snare(duration): transition to STAGGERED for duration.
9. Write tests/test_tolo_scene.tscn — verify all above.

@export: max_health (8), mimic_delay (0.4),
         copy_offset_min (80.0), copy_offset_max (120.0)
```

---

### P2-23 — Tolo Telegraph & Charge Attack

```
Add telegraph and charge attack to Tolo the Bell-Ringer.

Context (GDD §6):
  When Anansi DASHES, Tolo cannot mimic — he charges directly.
  Telegraph: 0.5s freeze with bell-shake and #7A2E24 warning glow.
  Copies also telegraph — player must use Web Sense to know
  which charge to dodge.

New FSM states: TELEGRAPH, CHARGE (add to existing enum)

Tasks:
1. Add TELEGRAPH and CHARGE to tolo.gd FSM enum.
2. On player state_changed to DASH:
   - Store Anansi's global_position as charge_target.
   - Interrupt MIMIC → transition to TELEGRAPH (0.5s).
   - After 0.5s → CHARGE.
3. TELEGRAPH visual: Tween PointLight2D child
   (color #7A2E24, energy 0 → 1.5 over 0.5s).
   Apply same tween to all copies.
4. CHARGE: move at charge_speed toward charge_target.
   On is_on_wall(): return to MIMIC.
5. On body_entered (player group) during CHARGE:
   GameState.take_damage(1), return to MIMIC.
6. Update tests/test_tolo_scene.tscn:
   - Verify TELEGRAPH triggers on player DASH.
   - Verify CHARGE targets correct position.
   - Verify wall bounce returns to MIMIC.
   - Verify player takes 1 damage on charge contact.

@export additions: charge_speed (300.0), telegraph_duration (0.5)
```
