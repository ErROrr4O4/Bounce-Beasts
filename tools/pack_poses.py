#!/usr/bin/env python3
"""Download PixelLab animate_image jobs and pack each into a horizontal 48 px frame strip.

    python3 tools/pack_poses.py assets/sprites/creatures/ember_fox_form2 \\
        idle:<job_id>:loop ready:<job_id>:loop hit:<job_id>:once ...

Writes <prefix>_anim_<pose>.png. PixelLab returns the input frame first, then the generated
ones. Loops were made with the last frame pinned to the first, so that duplicate end frame is
dropped. Prints the frame count of each strip for the creature's .tres (PoseAnim.frames).
Needs Pillow. The download URLs need no API key.
"""
import io
import sys
import urllib.error
import urllib.request

from PIL import Image

URL = "https://api.pixellab.ai/mcp/images/{job}/download?index={i}"


def frames(job):
    out = []
    while True:
        try:
            with urllib.request.urlopen(URL.format(job=job, i=len(out)), timeout=60) as r:
                out.append(Image.open(io.BytesIO(r.read())).convert("RGBA"))
        except urllib.error.HTTPError:
            return out


def main(prefix, specs):
    for spec in specs:
        pose, job, mode = spec.split(":")
        imgs = frames(job)
        if not imgs:
            sys.exit(f"{pose}: no frames for job {job}")
        if mode == "loop" and len(imgs) > 2:
            imgs = imgs[:-1]
        w, h = imgs[0].size
        strip = Image.new("RGBA", (w * len(imgs), h), (0, 0, 0, 0))
        for i, im in enumerate(imgs):
            strip.alpha_composite(im, (i * w, 0))
        path = f"{prefix}_anim_{pose}.png"
        strip.save(path)
        print(f"{pose}: {len(imgs)} frames -> {path}")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2:])
