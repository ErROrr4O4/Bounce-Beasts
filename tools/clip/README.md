# Showcase clips

Phase 2 gate: a 15-second clip that looks good with the sound off. Record one:

```bash
xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --rendering-driver opengl3 \
  --write-movie /tmp/clip.avi --fixed-fps 30 --quit-after 450 res://tools/clip/clip.tscn -- seed=3 wave=0
ffmpeg -i /tmp/clip.avi -vf "scale=720:-2:flags=neighbor" -c:v libx264 -pix_fmt yuv420p -an clip.mp4
```

`wave=4` starts at the boss wave. The bot aims, so clips show real play, not a scripted one.
