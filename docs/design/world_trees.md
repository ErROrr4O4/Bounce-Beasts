# World trees and the Horn tree

Status: **ideas, decided structure** (owner, 2026-12-06). The structure and rules below are
decided; the node ideas per world are a starting list. Each world's full node list is written
when that world is built (the Fire list is in `docs/design/fire_chapter_prototype.md` §4).

## 1. Rules

- **World order:** Fire → Earth → Water → Air → Shadow → Final. Each element echoes the ones
  freed before it (Earth echoes Fire, so it comes second).
- **Each new world resets the upgrade tree and Valor.** Everything is bought again, including
  Auto-Launch, Hunter's Eye, the skill unlock and every other keystone.
- **No planning in battle.** Upgrades act on their own during an attempt; the player's only
  battle input is aiming launches. Choices happen in the tree between attempts.
- Worlds get harder, so each tree **adds new upgrades more interesting than the last world's**
  (bigger keystones, more interactions), not just bigger numbers.

## 2. Shape of a world tree

| Part | Size | What it holds |
|---|---|---|
| Core ring | about 15 | Back every world: damage, Heart HP, Valor, Auto-Launch, Hunter's Eye, skill unlock |
| Element branch | 15-25 | The world's new mechanic, with its keystones |
| Echo branch | 5-15 | This element mixed with the elements of worlds already freed |
| Arena nodes and challenges | 5-10 | Nodes that use the world's arena twist; challenge goals |

Sizes grow by world: Fire 45, Earth ~55, Water ~60, Air ~65, Shadow ~75, Final ~80
(about 380 in all).

## 3. Ideas per world

### 1. Fire (Emberhorn): the basics
- Burn, Wildfire, the Ember Heart and its ward, the first keystones.
- Arena twist: lava walls heat up after bounces; a hot beast burns harder.

### 2. Earth (Terrahorn): weight and stone
- **Boulder Body:** Terrahorn smashes through monsters and breaks rock armour (shielded
  monsters are Earth's twist).
- **Rockslide:** wall bounces shake rocks loose that fall on monsters below.
- **Tremor:** landing on the ward sends a quake along the defence line, stunning monsters.
- **Crystal Growth:** crystals grow by themselves where Terrahorn bounces; hitting one again
  shatters it for damage and Valor.
- ★ **Avalanche:** every 10th bounce brings a rockslide across the whole arena.
- Echo with Fire: **Magma**: burning monsters hit by rock leave magma pools; lava walls drip
  magma.

### 3. Water (Ripplehorn): splitting and currents
- Ripplehorn splits into droplets on its first hit; nodes add droplets and make them bounce.
- **Riptide:** currents cross the arena and bend shots; nodes let the beast ride them faster.
- **Undertow:** pulls monsters into clumps.
- ★ **Tidal Wave:** every 30 s a wave sweeps the arena.
- **Bubble Shield** for the Tide Pearl.
- Monsters get **Wet** (it matters again in Air).
- Echo with Fire: **Steam**: water on a burning monster makes steam that blinds the monsters
  around it. Echo with Earth: **Mud**: wet monsters in rubble are slowed; crystals become
  **Geodes** that burst into shards.

### 4. Air (Galehorn): wind and lightning
- ★ **Static Charge:** each wall bounce charges Galehorn; the charge discharges as **chain
  lightning** on the next hit.
- **Storm Clouds** drift across the arena; flying through one charges Galehorn fully.
- **Tailwind:** gusts speed shots up.
- ★ **Thunderhead:** a storm over the arena strikes the most-charged monster.
- Echo with Water: **Wet monsters conduct lightning**, so chains jump further. Echo with Earth:
  **crystals become lightning rods** that strike too. Echo with Fire: **wind fans the flames**,
  burn spreads further.

### 5. Shadow (all four heroes)
- Each hero gets a shadow branch: **Shadow Fire** (black flames that never go out),
  **Obsidian** (Terrahorn's crystals grow as spikes), **Shadow Tide** (dark water drags monsters
  back), **Dark Storm** (lightning that strikes twice).
- **Relay:** the heroes take turns launching; nodes let a hero hand its momentum to the next.
- **Elemental Combos:** magma, steam, mud and storm together.
- Twist: **Corruption**: shadow powers are stronger but corrupt the Heart. Nodes decide how
  far to push it.
- When the chapter boss falls, Hexhorn is **cleansed back into Gloomhorn**, and Gloomhorn
  reveals the truth: the Light corrupted the Shadow.

### 6. Final (the combined beast)
- **Fusion:** fuse two elements into one power (Fire + Air = Firestorm, Earth + Water =
  Quicksand, ...).
- Against **Searhorn:** each wave it corrupts one of your nodes, switching it off; the
  **Purify** branch protects nodes and cleanses them.
- **Gloomhorn's Aid** (about 10 nodes, owner 2026-12-06): the freed shadow beast helps.
  - **Shadow Partner:** Gloomhorn launches by itself next to the combined beast every few
    launches.
  - **Shade Cloak:** shadow shields nodes from Searhorn's corruption (works with Purify).
  - ★ **Eclipse:** Gloomhorn covers the Light for a few seconds; Searhorn and its monsters are
    weaker and its corruption pauses.
  - **Light Eater:** Gloomhorn absorbs corrupted light from monsters it hits and turns it into
    skill charge.
  - **Echoes:** its shadow joins your elements on your side (shadow + fire = black flames).

## 4. The Horn tree (global, never resets)

Horns come from chapter bosses (and some challenges). The Horn tree does two jobs.

**1. Each world goes faster than the last** (never free; Auto-Launch and the keystones are
still bought again):
- **War Chest:** start each new world with X Valor.
- **Old Instincts:** core ring nodes cost less.
- **Quick Study:** +Valor for the first attempts in a new world.
- **Veteran:** challenge goals done in earlier worlds pay a Valor bonus at the next world's start.

**2. Special and secret upgrades only the Horn tree has:**
- **Golden Monsters:** rare golden monsters appear and pay a lot of Valor.
- **Second Heart:** a small extra Heart bar under the main one.
- **Hidden Ancestor (secret):** hidden until you beat a chapter boss without the Heart taking
  damage; reveals a rare ancestor form for the current hero.
- **Gloomhorn Sightings (secret):** a shadowy horned silhouette sometimes watches a battle;
  hitting it reveals a node that foreshadows the story.
- **Aurelhorn's Gift (secret):** a "blessing" from the Light that helps a lot; after the
  reveal it turns out to have fed Searhorn (story twist, no lasting harm to the player).

Size: about 25-30 nodes, designed with world 2.
