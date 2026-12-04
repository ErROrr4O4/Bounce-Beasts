# Showcase clips

Phase 2 gate: a 15-second clip that looks good with the sound off. Record one:

```bash
xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --rendering-driver opengl3 \
  --write-movie /tmp/clip.avi --fixed-fps 30 --quit-after 450 res://tools/clip/clip.tscn -- seed=3 wave=0
ffmpeg -i /tmp/clip.avi -vf "scale=720:-2:flags=neighbor" -c:v libx264 -pix_fmt yuv420p -an clip.mp4
```

`wave=4` starts at the boss wave. The bot aims, so clips show real play, not a scripted one.

**Start in the action.** A clip has about a second to hook someone, so don't open on a wave start.
Record longer and cut the best 15 s with `ffmpeg -ss <start> -t 15`. `seed=18 wave=0` has the
x14, x20 and x25 combo shouts between 26 s and 41 s (2026-12-04 build):

```bash
ffmpeg -ss 26 -t 15 -i /tmp/clip.avi -vf "scale=720:-2:flags=neighbor" -c:v libx264 -pix_fmt yuv420p -an clip.mp4
```

**Boss K.O. finish:** `seed=16 wave=0`, record 5400 frames (180 s), cut `-ss 152.5 -t 15`: the Gloom
King creeps to the barricade and dies at the last second (after the 2026-12-04 boss rule and HP tune).
