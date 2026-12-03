"""Wire stills and pose strips into a creature .tres. Usage: python3 tools/wire_art.py <creature_id> <form 1|2|3>.
Looks for assets/sprites/creatures/<base>.png, <base>_ready.png and <base>_anim_<pose>.png where
base is <id> (form 1) or <id>_form<N>. Idempotent per form."""
import re, sys, os
from PIL import Image
POSES = [("idle", 6.0, True), ("ready", 10.0, True), ("hit", 16.0, False), ("cheer", 8.0, True), ("ability", 12.0, False)]
cid, form = sys.argv[1], int(sys.argv[2])
D = "assets/sprites/creatures/"
base = cid if form == 1 else f"{cid}_form{form}"
p = f"data/creatures/{cid}.tres"
s = open(p).read()
tag = f"f{form}"
def ext(path, rid, kind="Texture2D"):
    global s
    line = f'[ext_resource type="{kind}" path="res://{path}" id="{rid}"]'
    if f'id="{rid}"' in s:
        s = re.sub(r'\[ext_resource[^\n]*id="%s"\]' % re.escape(rid), line, s)
    else:
        idx = s.rindex("[ext_resource")
        end = s.index("\n", idx) + 1
        s = s[:end] + line + "\n" + s[end:]
if 'path="res://systems/pose_anim.gd"' not in s:
    ext("systems/pose_anim.gd", "4_pa", "Script")
pa_id = re.search(r'path="res://systems/pose_anim.gd" id="([^"]+)"', s).group(1)
props = []
if os.path.exists(D + base + ".png"):
    ext(D + base + ".png", f"spr_{tag}"); props.append(f'sprite = ExtResource("spr_{tag}")')
if os.path.exists(D + base + "_ready.png"):
    ext(D + base + "_ready.png", f"rdy_{tag}"); props.append(f'ready_sprite = ExtResource("rdy_{tag}")')
subs, refs = "", []
for pose, fps, loop in POSES:
    f = D + f"{base}_anim_{pose}.png"
    if not os.path.exists(f):
        continue
    n = Image.open(f).width // 48
    ext(f, f"anim_{tag}_{pose}")
    sid = f"Pose_{tag}_{pose}"
    s = re.sub(r'\[sub_resource type="Resource" id="%s"\]\n(?:[^\[\n][^\n]*\n)*\n?' % sid, "", s)
    subs += f'[sub_resource type="Resource" id="{sid}"]\nscript = ExtResource("{pa_id}")\nname = &"{pose}"\nsheet = ExtResource("anim_{tag}_{pose}")\nframes = {n}\nfps = {fps}\nloop = {"true" if loop else "false"}\n\n'
    refs.append(f'SubResource("{sid}")')
if refs:
    props.append(f'anims = Array[ExtResource("{pa_id}")]([{", ".join(refs)}])')
first_sub = s.find("[sub_resource")
at = first_sub if first_sub >= 0 else s.index("[resource]")
s = s[:at] + subs + s[at:]
# target block: form 1 = [resource], form N = [sub_resource id="Form_N"]
header = "[resource]\n" if form == 1 else f'[sub_resource type="Resource" id="Form_{form}"]\n'
h = s.index(header); start = h + len(header)
end = s.find("\n[", start); end = len(s) if end < 0 else end + 1
block = s[start:end]
for key in ("sprite", "ready_sprite", "anims"):
    block = re.sub(r"^%s = [^\n]*\n" % key, "", block, flags=re.M)
block = block.rstrip("\n") + "\n" + "".join(x + "\n" for x in props) + ("\n" if form != 1 else "")
s = s[:start] + block + s[end:]
s = re.sub(r"\n{3,}", "\n\n", s)
open(p, "w").write(s)
print(cid, form, props[:2], len(refs), "poses")
