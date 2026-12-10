# Research: the "5 game dev repos heating up" X post

Source post: Shoumya Vishwakarma (@Shoumya23), Dec 10 2026 —
"5 game dev GitHub repos heating up this week!" It links five repos.
All facts below were read from the GitHub API and the repos' own files
during this task (Dec 10 2026).

## The five repos

| # | Repo | Lang | Stars | License | What it is |
|---|------|------|-------|---------|------------|
| 1 | [HKUDS/Game-Anything](https://github.com/HKUDS/Game-Anything) | JavaScript | 5,405 | MIT | "Play Games. Learn Anything." Turn any topic into a browser game whose *rules encode the knowledge*. Site: agx.cool |
| 2 | [xbox/cli](https://github.com/xbox/cli) | C# | 784 | MIT | Build, release and operate Xbox games from a terminal / scripts / AI agents (Partner Center, PlayFab). |
| 3 | [NotHGM/save-garage](https://github.com/NotHGM/save-garage) | Python | 409 | GPL-3.0 | Browser/desktop save editor for GTA VI story mode (PS5 Data Transfer, no jailbreak). |
| 4 | [JaySpiffy/GameAssetStudio](https://github.com/JaySpiffy/GameAssetStudio) | Python | 262 | Other | Local 2D asset studio: sprites, autotiles, normal-map lighting, Godot 4 live-sync, 126 MCP tools. |
| 5 | [nexu-io/opengame](https://github.com/nexu-io/opengame) | TypeScript | 6,541 | Apache-2.0 | "Super Game Agent" — ship games with AI across Unity/Unreal + 20 coding agents; publish mini-games and playable ads. |

## The one worth learning from: Game-Anything

It is the closest to what **ghost-pack-maker** already does (make game
assets and small games by code), and its idea is genuinely new:
**learn-by-play** — the thing you want to learn is built into the *rules*
of a game, not into a quiz. Its loop is Learn → Build → Play → Reflect →
Improve.

### How their code is structured (read from `games/sorter/`)

Each game is a small self-contained folder:

- `game/rules.js` — **pure rules**, no DOM. The whole simulation.
- `game/ga-kernel.js` — a tiny kernel that wraps the rules into a public
  API. Key idea: **the RNG lives inside the state**, so
  `reset` / `snapshot` / `restore` are exact and reproducible for free.
- `game/main.js` — the view / drawing / input (the big file, ~62 KB).
- `ga.json` — the "environment contract": difficulties, seed **splits**
  (`train` 100000–199999, `heldout` 400000–499999, `showcase`), the
  observation, the legal-action mask, reward and a rules-based verifier.
- `env-card.md` — a human-readable card of the rules and every setting.
- `design/knowledge.json` — each rule mapped to its real-world source.
- `agents/informed.mjs` vs `agents/ablated.mjs` — a smart policy vs the
  same policy fed common misconceptions, to *measure* what learning buys.

The kernel exposes: `reset(seed|options)`, `state()`, `status()`,
`legalActions()`, `step(action)`, `progress()`, `snapshot()`,
`restore(snap)`. The same rules run for **browser play and headless
training** — one simulation, two front-ends.

Example game "Big-O Warehouse": a robot sorts crates, pays one battery
charge per key comparison, so the player *feels* why merge sort beats
bubble sort. The knowledge is the cost model, not a flashcard.

## What we take, and what we do NOT

**Take (ideas, MIT-safe):**
- Rules as pure functions, separate from drawing.
- Seeded RNG kept inside the state → deterministic and testable.
- A tiny reset/step/status/score API.
- The learn-by-play framing: encode a real lesson in the rules.

**Do NOT:** copy their code, assets, names, characters or games. Our
game is original and teaches a lesson native to *this* repo.

## Our own game: "Pack Master"

ghost-pack-maker already trims sprites and packs a texture atlas. So our
learn-by-play game teaches **exactly that**:

- You fit sprite rectangles into one fixed atlas.
- Each sprite ships with transparent padding ("the fat"). **Trim** removes
  it; **rotate** helps shapes fit; you must place every sprite with no
  overlap inside the atlas.
- The lesson built into the rules: transparent padding wastes texture
  memory, and tight packing means one atlas instead of many (fewer draw
  calls). Score = how little of what you store is wasted padding.

This mirrors their pure-rules + seeded-state architecture, but every
line, name and asset here is our own.
