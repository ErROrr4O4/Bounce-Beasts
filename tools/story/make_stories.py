"""Writes data/story/*.tres from the scripts below (docs/design/onboarding.md 3.2).
A panel's art is assets/story/<story>_<n>.png when that file exists, else a greybox.
Edit the text here and run: python3 tools/story/make_stories.py"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WIDE_TOP = (0, 0, 1, 0.34)
LEFT_TALL = (0, 0.36, 0.48, 0.64)
RIGHT_TALL = (0.52, 0.36, 0.48, 0.64)
# Each panel: (frame, caption, speaker, speech, tail) ; a None entry starts a new page.
STORIES = {
    "intro": ("The Gloom", [
        (WIDE_TOP, "Sunny Meadow. Every beast here bounces, plays and naps in the sun.", "", "", (0.5, 0.6)),
        (LEFT_TALL, "Until the Gloom crept out of the old dark tower.", "", "", (0.5, 0.6)),
        (RIGHT_TALL, "", "", "Gloooom!", (0.35, 0.8)),
        None,
        ((0, 0, 0.48, 0.5), "One little guardian was still asleep...", "", "", (0.5, 0.6)),
        ((0.52, 0, 0.48, 0.5), "", "ember_fox", "Hey! Those are OUR flowers!", (0.3, 0.82)),
        ((0, 0.52, 1, 0.48), "Emberkit ran to the meadow's edge, tail blazing.", "ember_fox", "Let's bounce them back!", (0.55, 0.62)),
    ]),
    "trapped": ("Trapped!", [
        (WIDE_TOP, "At Meadow Edge, someone is in trouble.", "", "", (0.5, 0.6)),
        (LEFT_TALL, "", "jelly_slime", "Too many! Somebody help!", (0.5, 0.42)),
        (RIGHT_TALL, "", "ember_fox", "Hang on, I'm coming!", (0.6, 0.45)),
    ]),
    "brood": ("The Brood", [
        ((0, 0, 1, 0.4), "Deep in Brood Hollow, the Broodmother hatches Gloom after Gloom.", "", "", (0.5, 0.6)),
        ((0, 0.42, 0.48, 0.58), "", "bolt_beetle", "Bzzt... I can't hold her back alone!", (0.5, 0.8)),
        ((0.52, 0.42, 0.48, 0.58), "", "jelly_slime", "You're not alone anymore!", (0.65, 0.7)),
    ]),
}


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


for sid, (title, panels) in STORIES.items():
    ext, subs, refs = [], [], []
    new_page, n = True, 0
    for p in panels:
        if p is None:
            new_page = True
            continue
        n += 1
        frame, caption, speaker, speech, tail = p
        lines = [f'[sub_resource type="Resource" id="p{n}"]', 'script = ExtResource("1_sp")']
        if new_page and n > 1:
            lines.append("new_page = true")
        new_page = False
        art = ROOT / f"assets/story/{sid}_{n}.png"
        if art.exists():
            ext.append(f'[ext_resource type="Texture2D" path="res://assets/story/{sid}_{n}.png" id="a{n}"]')
            lines.append(f'art = ExtResource("a{n}")')
        lines.append("frame = Rect2(%s, %s, %s, %s)" % frame)
        if caption:
            lines.append(f"caption = {q(caption)}")
        if speaker:
            lines.append(f'speaker = &"{speaker}"')
        if speech:
            lines.append(f"speech = {q(speech)}")
        lines.append("tail = Vector2(%s, %s)" % tail)
        subs.append("\n".join(lines))
        refs.append(f'SubResource("p{n}")')
    out = [f'[gd_resource type="Resource" script_class="StoryData" format=3]', "",
           '[ext_resource type="Script" path="res://systems/story_data.gd" id="1_sd"]',
           '[ext_resource type="Script" path="res://systems/story_panel.gd" id="1_sp"]'] + ext + [""]
    out += [s + "\n" for s in subs]
    out += ["[resource]", 'script = ExtResource("1_sd")', f'id = &"{sid}"', f"title = {q(title)}",
            "panels = Array[ExtResource(\"1_sp\")]([" + ", ".join(refs) + "])", ""]
    (ROOT / f"data/story/{sid}.tres").write_text("\n".join(out))
    print("wrote", sid, n, "panels")
