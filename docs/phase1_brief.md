# Phase 1 brief: greybox

QUESTION:   Is aiming and launching creatures through a peg board, with on-hit abilities
            chaining off each other, fun with zero art? (yes/no)
CORE VERB:  Drag to aim, release to launch a creature, watch it bounce.
THROWAWAY:  No. The run code is kept for Phase 2, so every tuning number lives in
            data/run/, data/floors/ and data/upgrades/ and can be retuned without code.
TIMEBOX:    About 2 weeks of owner time including playtests.
KEEP IF:    Uncoached players launch within ~30 s without explanation, and at least 3 of 5
            friends start another run unprompted ("one more run").
KILL IF:    The bounce only feels good once explained, or players stop after one run and
            don't come back, or it needs art to be fun.
RETUNE IF:  One value is clearly off (launch too slow, enemies too tanky, runs too long):
            change one number in data/, play again.

## What is in the greybox
- 3 creatures (Ember Fox, Jelly Slime, Bolt Beetle) launched in rotation.
- Ember Fox ignites the pegs it touches; a burning peg explodes when hit again.
- Jelly Slime splits into two on its first enemy hit.
- Bolt Beetle zaps the nearest enemy every time it hits a peg.
- Every peg hit in a shot raises the combo, which multiplies damage.
- Surviving enemies hit back after each shot. 3 floors, the last one a boss. Pick 1 of 3
  upgrades between floors. Win after floor 3, lose at 0 HP.

## Playtest script (for the owner)
1. Hand the phone over with the game open. Say only "try this". Don't explain controls.
2. Note: seconds until their first launch; did they restart after the run ended; what they
   said out loud; where they got confused.
3. Ask afterwards: "What was the best moment?" and "What was annoying?"
4. Report these per tester, plus the debug numbers shown on the game-over screen.

RESULT:     <date> keep | kill | retune - evidence
