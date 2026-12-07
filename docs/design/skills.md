# Home bounce and charged skills

Status: **building** (owner, 2026-12-05). Owner's choices: small passive + big skill, the
charge keeps between launches and waves, the fence counts as a wall, code-made skill effects
now (with the beasts' existing ability poses), PixelLab skill art later.

## 1. Home bounce (Rebound) and the ward

- **Off at the start (owner, 2026-12-07):** the beast flies straight home after a shot. The
  tree's **Rebound** node adds bounces back up (each level +1), and **Ember Ward** puts the arc
  over the Heart; they are separate nodes (`fire_chapter_prototype.md`, Launch and Heart).
- With bounces left, a beast coming back down bounces off the ward arc (when it is up) or off a
  flat line just above the launcher, and flies up again; with none left it goes home.
- The fence bounce is a wall bounce: wall abilities (Sparkbug's zap, Hootlet's flash,
  Zipwing's tailwind), the combo count and wall upgrades all trigger on it.
- Split droplets and bubbles bounce off it too. Sleigh followers retrace their leader's path.
- Data: `RunConfig.home_bounces` (0) + modifier `bounces`; `RunConfig.ward_on` (false) +
  modifier `ward`. A recalled beast (shot timeout) flies straight home.

## 2. Charged skills

- Each beast has a skill meter on its team slot. Every monster hit by the beast itself (not
  its droplets, bubbles or quills) adds 1. `CreatureData.skill_charge` hits fill it.
- The meter keeps its charge between launches and between waves (one battle).
- Full: the beast glows in flight and on its slot. Its **next monster hit fires the skill**:
  a short hit-stop, the beast's ability pose big over the hit (its `ability` animation),
  the skill's name shouted, then the effect. The meter empties.
- Each beast keeps its current ability as the passive (on every hit, as now). The skill is a
  big version of the same idea. Passives stay at today's strength in this first build;
  stage and beast balance comes from the bot afterwards.
- Data on `CreatureData`: `skill` (id), `skill_name`, `skill_text`, `skill_charge`,
  `skill_params` (keys per skill: see each `data/creatures/*.tres`; damage is a multiple of the
  beast's base hit). Feel numbers (hit-stop, pose time, scale) in `RunConfig` "Skills".
  Charge per slot lives in `RunState.charge`.

| Beast | Passive (today) | Skill | Effect |
|---|---|---|---|
| Emberkit | Burn | **Flare Burst** | Explosion: damages and sets fire to every monster nearby |
| Dewdrop | Splits on first hit | **Tidal Splash** | Splash damage around it and a fan of extra droplets |
| Sparkbug | Wall bounces zap | **Thunder Chain** | Lightning jumps through several monsters, damaging and stunning them |
| Budhop | Bubble every few hits | **Bubble Storm** | Blows several bubbles at once |
| Cometail | First hit opens a vortex | **Black Hole** | A big, long vortex that also damages |
| Glimbun | Hits power up the next launch | **Jackpot** | The next beast launched hits for +150 % damage |
| Hootlet | Wall bounces dazzle | **Sunburst** | The whole arena is dazzled and takes damage |
| Pebblepup | Knockback | **Quake Stomp** | A shockwave knocks back and damages every monster nearby |
| Shadepip | Pierces the first monster | **Shadow Rush** | Pierces everything for a while, weakening each monster |
| Thornhog | Quills on a bounce count | **Thorn Nova** | A big ring of quills |
| Zipwing | Damage per wall bounce | **Jet Stream** | Faster and much stronger for the rest of the launch |
| Twinkledeer (limited) | Light string | **Light Show** | Strings every monster nearby and flashes the string at once |

Bosses take skill damage but control (stun, knockback, pull) follows the control limit.

## 3. Balance

- After the build: bot check per beast (each starter squad still wins), then
  `tools/retune/retune.py` for all stages. Early stages get a gentler target than 50 %
  (owner 2026-12-05: 1-1 was too hard): 1-1 about 85 %, 1-2 75 %, 1-3 65 %, 1-4 55 %.

## 4. Later

- PixelLab skill art per beast and form (a skill pose and a skill effect sprite), about 1-5
  generations each.
