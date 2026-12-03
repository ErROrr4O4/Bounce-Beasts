# Phase 1 brief: greybox

QUESTION:   Is launching creatures up at marching monsters, bouncing off walls and monsters
            with abilities chaining, fun with zero art? (yes/no)
CORE VERB:  Drag to aim, release to launch a creature, watch it bounce.
THROWAWAY:  No. The run code is kept for Phase 2, so every tuning number lives in
            data/run/, data/floors/ and data/upgrades/ and can be retuned without code.
TIMEBOX:    About 2 weeks of owner time including playtests.
KEEP IF:    Uncoached players launch within ~30 s without explanation, and at least 3 of 5
            friends start another run unprompted ("one more run").
KILL IF:    The bounce only feels good once explained, or players stop after one run and
            don't come back, or it needs art to be fun.
RETUNE IF:  One value is clearly off (launch too slow, enemies too tanky, runs too long):
            change one number in data/, play again## What is in the greybox (rebuilt to the owner's concept art)
- World 1, Sunny Meadow: grass floor. Monsters march down in real time; 5 waves, the last
  with a boss. A monster that crosses the dashed red line costs HP.
- Squad panel on the left: tap a ready creature, drag anywhere to aim (or pull back below
  the launcher), release to launch. It flies straight, bounces off walls and monsters, and
  returns to its slot when it comes back down.
- Every bounce of one launch raises its combo, which multiplies its damage.
- Ember Fox sets monsters on fire; a burning monster that dies spreads the fire.
- Jelly Slime splits into two on its first monster hit.
- Bolt Beetle zaps the nearest monster every time it bounces off a wall.
- Pick 1 of 3 upgrades between waves. Win after the boss wave, lose at 0 HP.

.

## Playtest script (for the owner)
1. Hand the phone over with the game open. Say only "try this". Don't explain controls.
2. Note: seconds until their first launch; did they restart after the run ended; what they
   said out loud; where they got confused.
3. Ask afterwards: "What was the best moment?" and "What was annoying?"
4. Report these per tester, plus the debug numbers shown on the game-over screen.

RESULT:     2026-12-03 keep - owner played the Pages build and said "move on"; friends test still open
