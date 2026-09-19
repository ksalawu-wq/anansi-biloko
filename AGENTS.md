# AGENTS.md — Architecture & Coding Conventions

For any AI coding agent (Antigravity, Cursor, Claude Code, etc.) or human working
on this codebase. Read this before writing code. Design rules live in `GDD.md`,
visual spec in `ART_BIBLE.md`, work items in `TASKS.md` — do not duplicate their
content here, and do not create a fifth doc. If a convention below turns out to
be wrong, edit this file in the same PR that breaks it.

---

## 0. Operating rules for AI agents specifically

1. **Don't invent new resources or systems.** Story Threads, Choice Threads, and
   Spirit are the only three player-facing economies (`GDD.md` §3). If a task
   seems to need a new one, stop and flag it instead of adding it silently.
2. **Don't rename existing identifiers** (ability names, thread IDs, enum
   values) without grepping every usage first — narrative/save data references
   these by string ID in places code search won't always catch (dialogue trees,
   JSON data files).
3. **Check `TASKS.md` before starting work**, and move the task's status in the
   same commit that completes it (Backlog → In Progress → Done). Don't leave it
   for someone else to update.
4. **If a task is ambiguous, don't guess.** Leave a `// TODO(design):` comment
   describing the ambiguity and pick the smallest reasonable placeholder, rather
   than inventing mechanics not in `GDD.md`.
5. **New files go in the layout below** (§3). Don't create ad hoc folders.
6. **Never let Nkolo, or any other UI/dialogue path, purchase a core ability.**
   This specific rule keeps coming up in design review — see `GDD.md` §3 — so
   it's called out here too. Any PR touching the shop/dialogue system should
   include a check against this.

---

## 1. Engine

**Status: not yet locked — do this first.** Candidates: Godot 4 (GDScript or
C#), Unity, or a constrained tool like Dala Studio. Decide based on whether the
tool can support, at production quality, over the full build:

- Wall-crawl physics (arbitrary-surface gravity reorientation)
- Rope/line-swing physics (Web Line)
- 2D glide with air-current influence
- A save system that survives schema changes as content grows

Do not commit to a jam-friendly tool for convenience and re-platform later —
that cost compounds with every biome built on top of it. Once decided, replace
this section with the actual engine, version, and target platforms.

The conventions below assume a Godot-like structure (scenes + scripts +
autoload singletons) but the same principles map to Unity (scenes → prefabs,
autoload → persistent manager GameObjects).

---

## 2. State Management

**Single source of truth:** one `GameState` autoload/singleton holds all
run-time player state. No system keeps its own shadow copy of data that belongs
to GameState — read from it, write to it, don't cache-and-drift.

```
GameState
├── health: {current, max}
├── spirit: {current, max}
├── story_threads_collected: Set<thread_id: string>      # NOT an int counter —
│                                                          # IDs let Hard-mode
│                                                          # loss & UI both work
│                                                          # off the same set
├── choice_threads: {gold: int, shadow: int, silver: int} # separate from
│                                                          # story_threads —
│                                                          # never mix these
├── abilities_unlocked: Set<ability_id: string>
├── bell_charms_equipped: List<charm_id: string>
├── flags: {nkolo_bargain_broken: bool, sankofa_quest_complete: bool, ...}
├── current_biome: string
├── last_checkpoint_id: string
└── difficulty: enum {EASY, MEDIUM, HARD}
```

Rules:
- IDs are stable strings (e.g. `"rootways_thread_03"`), never array indices —
  indices break the moment content gets reordered.
- `choice_threads` is only ever mutated by the dialogue/quest system, from the
  fixed list of tagged decision points in `GDD.md` §5. Nothing else touches it.
- `SaveData` is a serializable subset of `GameState` — define it as its own
  struct/resource, not a raw dump of the singleton, so save-file schema changes
  are a deliberate versioned decision, not an accident of adding a field to
  GameState.
- Every save file has a `save_version: int`. Bump it and write a migration path
  when the schema changes — don't silently break old saves.

---

## 3. File Layout

```
/project-root
├── GDD.md / AGENTS.md / TASKS.md / ART_BIBLE.md      (root — see below)
├── /scenes
│   ├── /player
│   ├── /enemies
│   ├── /bosses
│   ├── /biomes            (one subfolder per biome, matches GDD.md §8 names)
│   └── /ui
├── /scripts
│   ├── /player             (movement, abilities, combat)
│   ├── /enemies
│   ├── /bosses
│   ├── /systems            (GameState, SaveManager, ChoiceLedger,
│   │                        AbilityManager, DialogueSystem)
│   └── /ui
├── /data                   (JSON/Resource files — NOT hardcoded in scripts)
│   ├── abilities.json
│   ├── story_threads.json
│   ├── choice_decisions.json   (the fixed 8–10 decision points, pre-tagged)
│   └── dialogue/
├── /assets
│   ├── /art                (see ART_BIBLE.md §8 for naming/export conventions)
│   └── /audio
└── /tests
```

Keep the four root docs at the repo root, not buried in a `/docs` folder — they
need to be the first thing any agent or contributor sees.

---

## 4. Coding Conventions

- No magic numbers/strings for anything that appears in `GDD.md` (thread colors,
  ability IDs, ending thresholds) — pull from `/data` files or a constants
  module, so a design change is a data edit, not a code edit.
- One system, one responsibility: `ChoiceLedger` computes ending eligibility,
  `SaveManager` only serializes/deserializes, `AbilityManager` only tracks
  unlocks/gating. Don't let the player controller reach into GameState fields it
  doesn't own.
- Comment *why*, not *what*, for anything implementing a rule from `GDD.md` —
  link the section, e.g. `# Nkolo cannot sell abilities — GDD.md §3`.
- Prefer composition over deep inheritance for enemy/boss behavior — bosses
  share a `BossBase` for health/phase-transition plumbing only, not for
  gimmick logic (each boss's gimmick is unique per `GDD.md` §6).

---

## 5. Testing — TDD Lite

Full TDD isn't worth it for feel-based systems; it is worth it for anything with
a correct/incorrect answer. Split:

**Running the suites.** Every automated suite is a scene in `/tests` named
`test_<subject>_scene.tscn`, passed as a **positional** argument. The launch
command lives in the terminal, never inside the runner — there is nothing in a
suite to keep in sync with it:

```
& "C:\Users\ADMIN\Documents\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\ADMIN\Documents\Game\anansi-biloko" "res://tests/test_tolo_scene.tscn"
```

Three ways to get a blank run and mistake it for a pass:

- **`--scene` is not a Godot 4 flag.** The scene to run is a positional argument.
  However Godot handles the unknown flag, the suite does not run and prints no
  test output. Grepping for `--scene` anywhere in this repo should return nothing.
- **Use `..._console.exe`.** The plain `.exe` is GUI-subsystem, so its `print()`
  never reaches the terminal — a fully passing suite looks like an empty screen.
- **`assert()` halts the function, not the process.** A suite that fails partway
  never reaches its `get_tree().quit(0)` and simply hangs. Ctrl+C, then read the
  last line: each suite prints a `✔` per passing step, so the last one printed
  names the step that failed.

One suite per process — each ends by calling `quit(0)`.

**Write automated tests for:**
- `ChoiceLedger` ending resolution — one test per ending in `GDD.md` §5,
  including tie/edge cases (what happens at an exact Gold=Shadow boundary?
  Decide and test it, don't leave it to whatever the comparison operator does).
- `SaveManager` serialize → deserialize round-trip, across at least two
  `save_version`s to confirm migration works.
- `AbilityManager` gating — confirm Nkolo's purchasable item list can never
  contain a core ability ID (this should be an actual test, not just a review
  comment, given how often this rule gets restated).
- Story Thread vs. Choice Thread isolation — a regression test that fails if
  anything ever writes to `choice_threads` from a non-dialogue system.

**Validate by manual playtest instead (don't automate):**
- Movement feel (run/jump/wall-crawl/dash acceleration curves)
- Boss telegraph readability
- Difficulty pacing per `GDD.md` §9
- Audio mix/timing

Log manual playtest findings in `TASKS.md` under the relevant task, not in a
separate QA doc.

---

## 6. Commit Hygiene

- One task from `TASKS.md` per PR/commit where practical.
- PR description references the `TASKS.md` row it closes.
- If a PR changes a convention in this file, the diff to `AGENTS.md` is part of
  the same PR, not a follow-up.
