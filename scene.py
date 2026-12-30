"""שליח על קטנוע בשוק מקורה (בהשראת מחנה יהודה) - סצנת Blender מלאה בקובץ אחד.

התקנה:   pip install bpy scikit-image        (Python 3.13)
דוגמאות: python scene.py --stage 1 --frames 6,36,66
         python scene.py --shot skin --sss mid
         python scene.py --stage 1 --video            (רק אחרי אישור)
"""
import argparse, math, os, random, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, "assets")        # הכול יורד לכאן אוטומטית בהרצה הראשונה
os.environ["BLENDER_USER_RESOURCES"] = os.path.join(ASSETS, "blender")
import bpy
import numpy as np
from mathutils import Matrix, Vector

# ------------------------------------------------------------------ הגדרות
# 1 קוביות | 2 אבן עם Displacement | 3 רוכב אנושי | 4 עור SSS
# 5 תאורת GI | 6 קהל | 7 שיער ופרווה    (כל שלב כולל את הקודמים)
STAGE = 1
SSS_LEVEL = "low"    # low / mid / high

FPS, SECONDS = 24, 3
N_FRAMES = FPS * SECONDS
RES = (1080, 1920)
SPEED = 4.0          # מטר לשנייה
SEED = 7
FUR_COUNT = 160000   # שערות בפרוות החתול

# weight = כמה מהאור נכנס מתחת לעור, scale = עומק החדירה במטרים
SSS = {"low": (0.30, 0.004), "mid": (0.65, 0.008), "high": (1.00, 0.015)}

rnd = random.Random(SEED)
FEATURES = {"stone": 2, "human": 3, "skin": 4, "gi": 5, "crowd": 6, "hair": 7}
FORCE = {}           # דריסה ידנית: --with / --without


def on(name):
    return FORCE.get(name, STAGE >= FEATURES[name])


# ------------------------------------------------------------------ כלי עזר
def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c) + (1,)


_mats = {}
def mat(hexcol, rough=.65, emit=0, metal=0):
    key = (hexcol, rough, emit, metal)
    if key not in _mats:
        m = bpy.data.materials.new("flat_" + hexcol)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = srgb(hexcol)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = metal
        if emit:
            b.inputs["Emission Color"].default_value = srgb(hexcol)
            b.inputs["Emission Strength"].default_value = emit
        _mats[key] = m
    return _mats[key]


def link(name, data, parent=None):
    o = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(o)
    o.parent = parent
    return o


def empty(name, loc=(0, 0, 0), parent=None):
    o = link(name, None, parent)
    o.location = loc
    return o


CUBE_V = np.array([(x, y, z) for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)])
CUBE_F = np.array([(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])


def box(name, loc, size, m, parent=None, rot=(0, 0, 0)):
    me = bpy.data.meshes.new(name)
    me.from_pydata((CUBE_V * size).tolist(), [], CUBE_F.tolist())
    me.materials.append(m)
    o = link(name, me, parent)
    o.location, o.rotation_euler = loc, rot
    return o


def limb(name, a, b, w, m, parent):
    """קובייה מוארכת בין שתי נקודות."""
    a, b = Vector(a), Vector(b)
    o = box(name, (a + b) / 2, (w, w, (b - a).length + w * .5), m, parent)
    o.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    return o


def wheel(name, loc, r, w, parent):
    piv = empty(name, loc, parent)
    for rad, wid, col in ((r, w, "1d1d20"), (r * .6, w + .01, "c9c9c9")):
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=rad, depth=wid)
        o = bpy.context.object
        o.data.materials.append(mat(col))
        o.parent, o.rotation_euler = piv, (0, math.pi / 2, 0)
    box(name + "_spoke", (0, 0, 0), (w + .02, r * 1.1, .04), mat("55585e"), piv)
    return piv


class Batch:
    """מאחד אלפי קוביות סטטיות לאובייקט אחד לכל צבע."""
    def __init__(self):
        self.d = {}

    def add(self, loc, size, m, rot=None):
        v = CUBE_V * size
        if rot:
            v = v @ np.array(Matrix.Rotation(rot[0], 3, rot[1])).T
        self.d.setdefault(m.name, (m, []))[1].append(v + np.array(loc))

    def build(self, name):
        for m, vs in self.d.values():
            f = np.concatenate([CUBE_F + 8 * i for i in range(len(vs))])
            me = bpy.data.meshes.new(name)
            me.from_pydata(np.concatenate(vs).tolist(), [], f.tolist())
            me.materials.append(m)
            link(name, me)


# ------------------------------------------------------------------ השוק
SUN_DIR = (-.10, 1.0, -.74)      # אחר הצהריים: שמש נמוכה, כ-36 מעלות, מאחורי המצלמה
WALL_X, WALL_H, Y0, Y1 = 3.45, 4.4, -9.0, 44.0
FRUIT = ["d8342b", "f08a1d", "f3c623", "6fa83a", "8a3b6f", "b8261f", "e9d9a0", "4f7f2f", "c96f2b"]
AWN = ["c8402f", "2f7d6b", "e0a030", "3a6ea5", "a8432e", "4e8a4a"]


def fetch(url, path):
    if not os.path.exists(path):
        import urllib.request
        os.makedirs(os.path.dirname(path), exist_ok=True)
        print("downloading", url, flush=True)
        q = urllib.request.Request(url, headers={"User-Agent": "scene-script"})
        with urllib.request.urlopen(q) as r, open(path + ".part", "wb") as f:
            while c := r.read(1 << 20):
                f.write(c)
        os.replace(path + ".part", path)
    return path


def stone_material(asset, axes, tile, depth, tint, cavity, offset=0.0):
    """טקסטורת CC0 מ-Poly Haven. axes = צירי העולם שעליהם נפרסת, tile = מטרים לחזרה,
    depth = עומק התבליט במטרים. מפת הגובה מזיזה את המשטח עצמו."""
    base = "https://dl.polyhaven.org/file/ph-assets/Textures"
    m = bpy.data.materials.new(asset); m.use_nodes = True
    m.displacement_method = "DISPLACEMENT"
    N, L = m.node_tree.nodes, m.node_tree.links
    b, out = N["Principled BSDF"], N["Material Output"]
    tc, sep, com = (N.new("ShaderNode" + t) for t in ("TexCoord", "SeparateXYZ", "CombineXYZ"))
    mp = N.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (1 / tile,) * 3
    mp.inputs["Location"].default_value = (offset, 0, 0)
    L.new(tc.outputs["Object"], sep.inputs[0])
    for i, a in enumerate(axes):
        L.new(sep.outputs[a], com.inputs[i])
    L.new(com.outputs[0], mp.inputs[0])

    def tex(kind, ext):
        im = bpy.data.images.load(fetch(f"{base}/{ext}/2k/{asset}/{asset}_{kind}_2k.{ext}",
                                        os.path.join(ASSETS, "textures", f"{asset}_{kind}_2k.{ext}")))
        im.colorspace_settings.name = "sRGB" if kind == "diff" else "Non-Color"
        t = N.new("ShaderNodeTexImage"); t.image = im
        if kind == "disp":
            t.interpolation = "Cubic"
        L.new(mp.outputs[0], t.inputs[0])
        return t.outputs[0]

    no = N.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = .8     # שובר את החזרתיות
    L.new(tc.outputs["Object"], no.inputs[0])
    va = N.new("ShaderNodeMapRange"); va.inputs[3].default_value, va.inputs[4].default_value = .82, 1.18
    L.new(no.outputs[0], va.inputs[0])
    sc = N.new("ShaderNodeVectorMath"); sc.operation = "SCALE"; sc.inputs[0].default_value = tint
    L.new(va.outputs[0], sc.inputs["Scale"])
    mul = N.new("ShaderNodeVectorMath"); mul.operation = "MULTIPLY"
    L.new(tex("diff", "jpg"), mul.inputs[0]); L.new(sc.outputs[0], mul.inputs[1])
    h = tex("disp", "png")
    cv = N.new("ShaderNodeMapRange")          # לכלוך שנאסף במישקים
    cv.inputs[1].default_value, cv.inputs[2].default_value, cv.inputs[3].default_value = *cavity, .30
    L.new(h, cv.inputs[0])
    dk = N.new("ShaderNodeVectorMath"); dk.operation = "SCALE"
    L.new(mul.outputs[0], dk.inputs[0]); L.new(cv.outputs[0], dk.inputs["Scale"])
    L.new(dk.outputs[0], b.inputs["Base Color"]); L.new(tex("rough", "jpg"), b.inputs["Roughness"])
    d = N.new("ShaderNodeDisplacement")
    d.inputs["Midlevel"].default_value, d.inputs["Scale"].default_value = .6, depth
    L.new(h, d.inputs["Height"]); L.new(d.outputs[0], out.inputs["Displacement"])
    return m


def stone_plane(name, corners, m, cells):
    """משטח שמתחלק מחדש לפי גודל הפיקסל (Adaptive Subdivision), כך שהתבליט הוא גאומטריה."""
    c = np.array(corners, float)
    u, v = cells
    P = [c[0] + (c[1] - c[0]) * i / u + (c[3] - c[0]) * j / v for j in range(v + 1) for i in range(u + 1)]
    F = [(j * (u + 1) + i, j * (u + 1) + i + 1, (j + 1) * (u + 1) + i + 1, (j + 1) * (u + 1) + i) for j in range(v) for i in range(u)]
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in P], [], F)
    me.materials.append(m)
    o = link(name, me)
    md = o.modifiers.new("dice", "SUBSURF")
    md.subdivision_type = "SIMPLE"
    if hasattr(md, "use_adaptive_subdivision"):
        md.use_adaptive_subdivision = True
    else:
        o.cycles.use_adaptive_subdivision = True
    return o


WALL_TEX = ("white_sandstone_blocks_02", (1, 2), 2.85, .075, (1.62, 1.50, 1.28), (.05, .55))    # 2.85 מ' = נדבך של כ-25 ס"מ
FLOOR_TEX = ("stone_pavers", (0, 1), 2.0, .055, (2.5, 2.35, 2.05), (.19, .33))                    # אריחים של כ-50 ס"מ


def build_stone():
    stone_plane("floor", [(-WALL_X, Y0, 0), (WALL_X, Y0, 0), (WALL_X, Y1, 0), (-WALL_X, Y1, 0)], stone_material(*FLOOR_TEX), (5, 50))
    for s in (-1, 1):
        c = [(s * WALL_X, Y0, 0), (s * WALL_X, Y1, 0), (s * WALL_X, Y1, WALL_H), (s * WALL_X, Y0, WALL_H)]
        stone_plane("wall", c if s < 0 else [c[1], c[0], c[3], c[2]], stone_material(*WALL_TEX, offset=.37 * s), (50, 4))


def build_market():
    b = Batch()
    if on("stone"):
        build_stone()
    else:
        box("floor", (0, (Y0 + Y1) / 2, -.05), (WALL_X * 2, Y1 - Y0, .1), mat("c2b497"))
    for s in (-1, 1):
        box("wall", (s * (WALL_X + (.2 if on("stone") else .1)), (Y0 + Y1) / 2, WALL_H / 2), (.2, Y1 - Y0, WALL_H), mat("e2d3b0"))
        # גג אטום בצדדים, פתח אור באמצע
        b.add((s * 2.27, (Y0 + Y1) / 2, WALL_H + .33), (2.80, Y1 - Y0, .05), mat("dcdcd6"), (s * .26, "Y"))
    y = Y0
    while y < Y1:
        b.add((0, y, WALL_H), (WALL_X * 2, .1, .12), mat("4a6b62"))
        b.add((0, y, WALL_H + .62), (2.2, .08, .08), mat("4a6b62"))
        b.add((0, y, WALL_H + .3), (.07, .07, .6), mat("4a6b62"))
        y += 2.0
    if on("gi"):                  # פתחי אור נפרדים במקום חריץ רציף
        for k in range(int((Y1 - Y0) / 4) + 1):
            b.add((0, Y0 + 4 * k + 1, WALL_H + .69), (2.3, 2.0, .04), mat("dcdcd6"))
    # סוף הסמטה: בניין מואר
    b.add((0, Y1 + 5, 3), (12, .5, 6), mat("e8dcc0"))
    b.add((0, Y1 + 4.7, 1.3), (1.6, .2, 2.6), mat("3f6f8f"))

    wood, crate, dark = mat("8a6038"), mat("b98b56"), mat("5b4632")
    for s in (-1, 1):
        y, i = Y0 + (.3 if s > 0 else 1.5), 0
        while y < Y1 - 2.5:
            L, awn = 2.3, mat(AWN[(i * 2 + (s > 0)) % len(AWN)])
            cy = y + L / 2
            b.add((s * 2.2, cy, .32), (.95, L, .64), wood)
            for row in range(3):
                x, z = s * (1.88 + row * .32), .70 + row * .15
                for k in range(4):
                    ky = y + .3 + k * .565
                    b.add((x, ky, z), (.31, .53, .12), crate)
                    fm = mat(rnd.choice(FRUIT))
                    for fx in range(3):
                        for fy in range(5):
                            q = rnd.uniform(.075, .095)
                            b.add((x + (fx - 1) * .095, ky + (fy - 2) * .099, z + .07 + rnd.uniform(0, .035)),
                                  (q, q, q), fm, (rnd.uniform(0, 1.5), "Z"))
            for e in (y + .05, y + L - .05):
                b.add((s * 1.72, e, 1.15), (.05, .05, 2.3), dark)
            n = 8
            for k in range(n):       # סוכך בפסים
                b.add((s * 2.12, y + (k + .5) * L / n, 2.42), (1.25, L / n, .04),
                      awn if k % 2 else mat("f2ead8"), (s * .22, "Y"))
                b.add((s * 1.51, y + (k + .5) * L / n, 2.2), (.03, L / n, .16), awn if k % 2 else mat("f2ead8"))
            b.add((s * (WALL_X - .10), cy, 3.05), (.08, 1.5, .42), mat(AWN[(i + 3) % len(AWN)]))      # שלט
            b.add((s * 1.75, cy, 2.02), (.13, .13, .13), mat("ffd9a0", emit=4))                # נורה
            if i % 2:                 # ארגזים במרווח שבין הדוכנים
                b.add((s * 2.45, y + L + .4, .2), (.45, .5, .4), crate)
                b.add((s * 2.48, y + L + .42, .55), (.4, .42, .3), mat("6f8f4a"))
            y += L + .95
            i += 1
    b.build("market")


# ------------------------------------------------------------------ קטנוע, רוכב, חתול
RED, CREAM, BLACK, CHROME = "c5302a", "f1e6cf", "232326", "b9bcc0"
SKIN, JACKET, PANTS = "c98d68", "27466f", "3a3d45"
HEAD = Vector((0, -.02, 1.60))


def build_scooter(rig):
    r, c, k, g = mat(RED, .35), mat(CREAM, .4), mat(BLACK), mat(CHROME, .3, metal=1)
    w = [wheel("wheel_f", (0, .78, .22), .22, .11, rig), wheel("wheel_r", (0, -.55, .22), .22, .12, rig)]
    P = lambda n, l, s, m, rot=(0, 0, 0): box(n, l, s, m, rig, rot)
    P("floorboard", (0, .26, .30), (.32, .56, .07), k)
    P("shield", (0, .56, .64), (.44, .06, .66), r, (.18, 0, 0))
    P("fork", (0, .70, .50), (.10, .09, .55), g, (.2, 0, 0))
    P("fender_f", (0, .78, .46), (.17, .40, .05), r)
    P("headset", (0, .53, 1.0), (.26, .18, .15), r)
    P("headlight", (0, .63, 1.0), (.14, .03, .1), mat("fff3d0", emit=2))
    P("bar", (0, .48, 1.05), (.36 if on("human") else .64, .03, .03), k)
    P("body", (0, -.24, .54), (.31, .74, .32), r)
    P("body_stripe", (0, -.24, .58), (.32, .60, .05), c)
    P("seat", (0, -.14, .74), (.29, .60, .09), k)
    P("fender_r", (0, -.68, .45), (.18, .24, .05), r)
    P("exhaust", (.20, -.50, .24), (.09, .46, .10), g)
    P("plate", (0, -.80, .50), (.20, .015, .11), mat("f2c21a"))
    P("tail", (0, -.625, .64), (.24, .03, .07), mat("ff2a1a", emit=2.5))
    P("rack", (0, -.62, .80), (.36, .44, .03), g)
    for s in (-1, 1):
        P("indicator", (s * .165, -.625, .64), (.05, .03, .06), mat("ff9a20", emit=1))
        P("mirror_arm", (s * .175, .50, 1.14), (.015, .015, .17), k)
        P("mirror", (s * .215, .50, 1.25), (.13, .02, .08), g)
    # ארגז המשלוחים
    t = mat("2aa7a0", .5)
    P("cargo", (0, -.62, 1.01), (.46, .44, .40), t)
    P("cargo_lid", (0, -.62, 1.225), (.48, .46, .04), mat("1d7d78", .5))
    P("cargo_badge", (0, -.843, 1.03), (.26, .012, .16), mat("f6efe0"))
    P("cargo_dot", (0, -.852, 1.03), (.09, .012, .09), mat("e8812a"))
    return w


def build_rider(rig):
    j, p, k, sk = mat(JACKET), mat(PANTS), mat(BLACK), mat(SKIN)
    root = empty("rider", parent=rig)
    P = lambda n, l, s, m, rot=(0, 0, 0): box(n, l, s, m, root, rot)
    P("hips", (0, -.13, .87), (.34, .25, .19), p)
    P("torso", (0, -.09, 1.17), (.42, .23, .46), j, (-.10, 0, 0))
    P("reflect", (0, -.09, 1.12), (.43, .24, .045), mat("e4e8d0"), (-.10, 0, 0))
    for s in (-1, 1):
        sh, el, ha = (s * .25, -.06, 1.33), (s * .33, .12, 1.10), (s * .26, .43, 1.07)
        limb("arm_up", sh, el, .115, j, root)
        limb("arm_lo", el, (s * .275, .36, 1.075), .095, j, root)
        kn = (s * .13, .33, .84)
        limb("thigh", (s * .10, -.08, .85), kn, .15, p, root)
        limb("shin", kn, (s * .13, .27, .43), .12, p, root)
        P("shoe", (s * .13, .32, .375), (.11, .27, .09), mat("e9e4da"))
        P("hand", ha[:1] + (.47, 1.055), (.09, .10, .085), sk)
    head = empty("head", HEAD, root)
    H = lambda n, l, s, m: box(n, l, s, m, head)
    H("neck", (0, -.01, -.15), (.11, .11, .12), sk)
    H("face", (0, .01, -.01), (.18, .19, .23), sk)
    H("nose", (0, .115, -.02), (.035, .04, .05), sk)
    H("helmet", (0, -.015, .095), (.235, .26, .14), mat("f4f1ea", .3))
    H("helmet_back", (0, -.105, .01), (.215, .07, .12), mat("f4f1ea", .3))
    H("helmet_stripe", (0, -.015, .1), (.05, .268, .145), mat(RED, .35))
    H("visor", (0, .135, .065), (.2, .06, .02), k)
    for s in (-1, 1):
        H("ear", (s * .098, 0, -.02), (.02, .045, .06), sk)
        H("eye", (s * .045, .106, .015), (.028, .01, .028), k)
    return root, head


def build_cat(rig):
    o, d, w, k = mat("e07b28"), mat("b4551a"), mat("f7e7cf"), mat("1c1512")
    cat = empty("cat", (.04, -.63, 1.245), rig)
    cat.rotation_euler.z = math.radians(-40)
    P = lambda n, l, s, m, par=cat, rot=(0, 0, 0): box(n, l, s, m, par, rot)
    P("haunch", (0, -.05, .075), (.20, .20, .15), o)
    P("body", (0, -.005, .17), (.155, .15, .22), o, rot=(.18, 0, 0))
    P("chest", (0, .062, .16), (.09, .05, .16), w)
    for i, z in enumerate((.12, .18, .24)):
        P("stripe", (0, -.015 + i * .006, z), (.163, .165, .022), d, rot=(.18, 0, 0))
    for s in (-1, 1):
        P("leg", (s * .045, .085, .07), (.045, .05, .14), o)
        P("paw", (s * .045, .10, .016), (.05, .07, .032), w)
        P("hind", (s * .095, .02, .03), (.05, .14, .06), o)
    head = empty("cat_head", (0, .035, .315), cat)
    H = lambda n, l, s, m, rot=(0, 0, 0): P(n, l, s, m, head, rot)
    H("skull", (0, .01, 0), (.15, .125, .125), o)
    H("muzzle", (0, .08, -.025), (.075, .035, .05), w)
    H("cnose", (0, .10, -.01), (.022, .012, .014), mat("e58c8c"))
    for z in (-1, 0, 1):
        H("mark", (z * .032, .012, .06), (.014, .125, .012), d)
    for s in (-1, 1):
        H("cear", (s * .05, 0, .08), (.045, .03, .055), o, (0, s * .2, 0))
        H("cear_in", (s * .05, .016, .078), (.026, .004, .034), mat("e8a08a"), (0, s * .2, 0))
        H("ceye", (s * .037, .074, .015), (.034, .006, .034), mat("9ccc3c", .2))
        H("pupil", (s * .037, .078, .015), (.012, .006, .03), k)
    tail, par = [], cat
    pos = (0, -.14, .04)
    for i in range(5):
        t = empty(f"tail{i}", pos, par)
        P("tailseg", (0, -.045, 0), (.05, .10, .05), (d if i % 2 else o) if i < 4 else w, t)
        tail.append(t)
        par, pos = t, (0, -.085, 0)
    return cat, head, tail


def smooth(a, b, x):
    t = min(1, max(0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def animate(rig, wheels, rider, rhead, cat, chead, tail, cam, target):
    for f in range(1, N_FRAMES + 1):
        t = (f - 1) / FPS
        y = SPEED * t
        rig.location = (.10 * math.sin(t * 1.9), y, .010 * math.sin(t * 17) + .006 * math.sin(t * 29))
        rig.rotation_euler = (.006 * math.sin(t * 13), .035 * math.sin(t * 1.9 + .9), -.045 * math.cos(t * 1.9))
        for w in wheels:
            w.rotation_euler.x = -y / .22
        if rhead is None:
            pose_rider(rider, t, f)
        else:
            rider.location.z = .006 * math.sin(t * 17 - .8)
            rhead.rotation_euler = (.03 * math.sin(t * 5), 0, .22 * math.sin(t * 1.6))
        cat.rotation_euler.y = -.05 * math.sin(t * 1.9 + .5)
        # החתול מביט קדימה, ואז מסתובב אל המצלמה
        look = smooth(.7, 1.3, t)
        yaw = math.radians(20 - 105 * look)
        if tail is None:             # חתול עם שלד
            pb = chead.pose.bones
            for n, k in (("neck1", .22), ("neck2", .33), ("chead", .45)):
                pb[n].rotation_euler = (.04 * math.sin(t * 6) * k, yaw * k, 0)
                pb[n].keyframe_insert("rotation_euler", frame=f)
            for i in range(2, 6):
                pb[f"tail{i}"].rotation_euler = (0, 0, (.02, .08, .12, .16)[i - 2] * math.sin(t * 4.5 - i * .8))
                pb[f"tail{i}"].keyframe_insert("rotation_euler", frame=f)
        else:
            chead.rotation_euler = (.05 * math.sin(t * 6), .10 * look, yaw)
            for i, s in enumerate(tail):
                s.rotation_euler = ((.75, .55, .1, -.25, -.45)[i], 0, .22 * math.sin(t * 5 - i * .7))
        u = t / SECONDS
        cam.location = (.88 - .30 * u + .012 * math.sin(t * 7), y - 3.05 + .35 * u, 2.02 - .12 * u + .008 * math.sin(t * 11))
        target.location = (.20, y - .25, 1.16)
        for o in (rig, cam, target, *([rider] if rhead else [])):
            o.keyframe_insert("location", frame=f)
        for o in (rig, cat, *wheels, *([rhead] if rhead else []), *([chead, *tail] if tail else [])):
            o.keyframe_insert("rotation_euler", frame=f)


# ------------------------------------------------------------------ שלב 2: עור
# הפנים והידיים נבנים מפונקציות מרחק (SDF) בסנטימטרים והופכים לרשת עם OpenVDB.
class SDF:
    def __init__(self, lo, hi, h):
        self.lo, self.h = np.array(lo, np.float32), h
        ax = [np.arange(a, b, h, dtype=np.float32) for a, b in zip(lo, hi)]
        self.p = np.meshgrid(*ax, indexing="ij", sparse=True)
        self.d = np.full([len(a) for a in ax], 1e3, np.float32)

    def ell(self, c, r, R=None):
        q = [self.p[i] - c[i] for i in range(3)]
        if R is not None:
            q = [sum(float(R[j][i]) * q[j] for j in range(3)) for i in range(3)]
        k0 = np.sqrt(sum((q[i] / r[i]) ** 2 for i in range(3)))
        k1 = np.sqrt(sum((q[i] / r[i] ** 2) ** 2 for i in range(3))) + 1e-6
        return k0 * (k0 - 1) / k1

    def cap(self, a, b, r1, r2=None):
        r2 = r1 if r2 is None else r2
        a, b = np.array(a, float), np.array(b, float)
        ab = b - a
        q = [self.p[i] - a[i] for i in range(3)]
        t = np.clip(sum(q[i] * ab[i] for i in range(3)) / max(ab @ ab, 1e-9), 0, 1)
        return np.sqrt(sum((q[i] - ab[i] * t) ** 2 for i in range(3))) - (r1 + (r2 - r1) * t)

    def add(self, d, k=.5):
        h = np.maximum(k - np.abs(self.d - d), 0) / k
        self.d = (np.minimum(self.d, d) - h * h * k * .25).astype(np.float32)

    def sub(self, d, k=.3):
        h = np.maximum(k - np.abs(self.d + d), 0) / k
        self.d = (np.maximum(self.d, -d) + h * h * k * .25).astype(np.float32)

    def mesh(self, name, parent):
        from skimage.measure import marching_cubes
        v, q, _, _ = marching_cubes(self.d, 0.0, spacing=(self.h,) * 3)
        v = v + self.lo
        me = bpy.data.meshes.new(name)
        me.from_pydata((v * .01).tolist(), [], q.tolist())
        me.validate()
        me.shade_smooth()
        o = link(name, me, parent)
        md = o.modifiers.new("smooth", "SMOOTH")
        md.factor, md.iterations = .5, 3
        return o, v


def blob(v, c, r):
    return np.exp(-(((v - np.array(c)) / np.array(r)) ** 2).sum(1))


def paint(o, name, vals):
    a = o.data.attributes.new(name, "FLOAT", "POINT")
    a.data.foreach_set("value", np.clip(vals, 0, 1).astype(np.float32))


def skin_material(name, image):
    """עור: טקסטורת MakeHuman + אודם, ברק, נקבוביות ופיזור תת-עורי. המסכות נצבעות ב-paint_skin."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    b = N["Principled BSDF"]

    def attr(n, out="Fac"):
        x = N.new("ShaderNodeAttribute"); x.attribute_name = n
        return x.outputs[out]
    pos = attr("rest_position", "Vector")            # הרעש דבוק לעור גם כשהראש זז

    def noise(scale, detail=3):
        x = N.new("ShaderNodeTexNoise")
        x.inputs["Scale"].default_value, x.inputs["Detail"].default_value = scale, detail
        L.new(pos, x.inputs["Vector"])
        return x.outputs[0]

    def math_(op, a, c):
        x = N.new("ShaderNodeMath"); x.operation = op
        for i, q in enumerate((a, c)):
            if isinstance(q, (int, float)):
                x.inputs[i].default_value = q
            else:
                L.new(q, x.inputs[i])
        return x.outputs[0]

    def mix(fac, a, col, mode="MIX"):
        x = N.new("ShaderNodeMix"); x.data_type, x.blend_type = "RGBA", mode
        L.new(fac, x.inputs[0]); L.new(a, x.inputs[6]); x.inputs[7].default_value = srgb(col)
        return x.outputs[2]

    t = N.new("ShaderNodeTexImage"); t.image = image
    c = mix(math_("MULTIPLY", noise(60), .8), t.outputs[0], "f0d8c4", "MULTIPLY")         # כתמיות עדינה
    c = mix(math_("MULTIPLY", attr("red"), math_("ADD", noise(150), .10)), c, "c4604c")    # לחיים, אף, אוזניים, קצות אצבעות
    L.new(c, b.inputs["Base Color"])
    ro = math_("SUBTRACT", math_("ADD", .46, math_("MULTIPLY", noise(400), .14)), math_("MULTIPLY", attr("oil"), .17))
    L.new(ro, b.inputs["Roughness"])
    b.inputs["Specular IOR Level"].default_value = .42
    vo = N.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 800
    L.new(pos, vo.inputs["Vector"])
    pore = math_("MINIMUM", math_("MULTIPLY", vo.outputs["Distance"], 2.2), 1)
    h = math_("ADD", math_("MULTIPLY", pore, .6), math_("MULTIPLY", noise(420, 4), .7))
    bp = N.new("ShaderNodeBump")
    bp.inputs["Strength"].default_value, bp.inputs["Distance"].default_value = .32, .00035
    L.new(h, bp.inputs["Height"]); L.new(bp.outputs[0], b.inputs["Normal"])
    w, q = SSS[SSS_LEVEL]                              # האדום חודר הכי עמוק
    b.subsurface_method = "RANDOM_WALK"
    L.new(math_("MULTIPLY", math_("SUBTRACT", 1, attr("lip")), w), b.inputs["Subsurface Weight"])
    b.inputs["Subsurface Radius"].default_value = (1.0, .32, .16)
    b.inputs["Subsurface Scale"].default_value = q
    return m


def paint_skin(P):
    v = rest_coords(P.body) * 100
    R = P.poser.rest
    e = R["eye.L"].translation * 100
    c = v[(np.abs(v[:, 0]) < .8) & (v[:, 2] < e.z - 1) & (v[:, 2] > e.z - 6) & group_mask(P.body, "body")]
    P.nose = nose = c[c[:, 1].argmin()]
    lips = v[group_mask(P.body, "lips")]
    P.mouth = lips.mean(0)
    m = np.abs(v) * (1, 0, 0) + v * (0, 1, 1)
    ears = group_mask(P.body, "ears").astype(float)
    P.ear = v[(ears > 0) & (v[:, 0] > 0)]
    red = .60 * blob(m, (e.x + 1.4, nose[1] + 4.2, e.z - 4.0), (2.0, 3.0, 1.7)) + .75 * blob(m, nose + (0, .4, 0), (1.4, 1.5, 1.2)) + .50 * ears
    red += .25 * blob(m, (0, P.mouth[1] + 1, P.mouth[2] - 3), (2, 2, 1.4))
    for i in range(1, 6):
        for sd in "LR":
            red += .55 * blob(v, np.array(P.arm.data.bones[f"finger{i}-3.{sd}"].tail_local) * 100, (1.4, 1.4, 1.4))
    paint(P.body, "red", red + .05)
    paint(P.body, "oil", blob(m, (0, nose[1] + 3, e.z + 4.8), (3.6, 4, 2.0)) + .7 * blob(m, nose + (0, .5, .8), (.9, 1.5, 1.8)))
    paint(P.body, "lip", 1.2 * blob(m, P.mouth + (0, 1.2, 0), (2.8, 2.2, 1.0)))      # בלי זליגת אור מחלל הפה
    P.body.add_rest_position_attribute = True
    im = next(n.image for n in P.body.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
    P.body.data.materials[0] = skin_material("skin", im)


def wet_eyes(P):
    """קרנית לחה: שכבת ברק חלקה, ופס דמעה דק לאורך העפעף התחתון."""
    b = next(n for n in P.parts["eyes"].data.materials[0].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value, b.inputs["Specular IOR Level"].default_value = .10, .6
    b.inputs["Coat Weight"].default_value, b.inputs["Coat Roughness"].default_value = 1.0, .012


def tubes(name, strands, r, m, parent):
    """קווים עבים (כבלים, רצועות). נקודות ורדיוס בסנטימטרים."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions, cu.bevel_depth, cu.bevel_resolution = "3D", r * .01, 2
    for pts in strands:
        sp = cu.splines.new("POLY")
        sp.points.add(len(pts) - 1)
        for q, p in zip(sp.points, pts):
            q.co = (*(np.array(p) * .01), 1)
    cu.materials.append(m)
    return link(name, cu, parent)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ שלב 3: אנשים (MPFB / MakeHuman)
PACKS = ["makehuman_system_assets/makehuman_system_assets_cc0", "shirts01/shirts01_cc0", "hair01/hair01_cc0",      # CC0
         "shirts02/shirts02_ccby", "pants02/pants02_ccby", "shoes02/shoes02_ccby"]                                 # CC-BY, ראו CREDITS.md
MH = os.path.join(ASSETS, "makehuman")
_mpfb = {}


def mpfb():
    if _mpfb:
        return _mpfb
    src = os.path.join(ASSETS, "mpfb2")
    if not os.path.isdir(src):
        subprocess.run(["git", "clone", "--depth", "1", "https://github.com/makehumancommunity/mpfb2", src], check=True)
    ext = os.path.join(ASSETS, "blender", "extensions", "user_default", "mpfb")
    if not os.path.exists(ext):
        os.makedirs(os.path.dirname(ext), exist_ok=True)
        os.symlink(os.path.join(src, "src", "mpfb"), ext)
    if not os.path.isdir(MH):
        import zipfile
        for k in PACKS:
            z = fetch(f"https://files.makehumancommunity.org/asset_packs/{k}.zip", os.path.join(ASSETS, "zips", os.path.basename(k) + ".zip"))
            zipfile.ZipFile(z).extractall(MH)
    bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
    from importlib import import_module
    for n in ("HumanService", "TargetService"):
        _mpfb[n] = getattr(import_module("bl_ext.user_default.mpfb.services." + n.lower()), n)
    return _mpfb


class Person:
    pass


def make_person(name, macro, race, skin, clothes=(), hair=None, brows="eyebrow001", lashes="eyelashes02", eyes="brown",
                targets=(), subdiv=1, rig="default"):
    """בונה דמות של MakeHuman עם שלד ובגדים. targets = [(שם, עוצמה)] לשינויי פנים."""
    HS, TS = mpfb()["HumanService"], mpfb()["TargetService"]
    m = dict(TS.get_default_macro_info_dict(), **macro)
    m["race"] = dict(zip(("asian", "caucasian", "african"), race))
    P = Person()
    P.body = HS.create_human(macro_detail_dict=m)
    P.body.name = name
    root = os.path.join(ASSETS, "mpfb2", "src", "mpfb", "data", "targets")
    for t, w in targets:
        TS.load_target(P.body, os.path.join(root, t + ".target.gz"), weight=w)
    P.arm = HS.add_builtin_rig(P.body, rig)
    P.parts = {}
    add = lambda kind, n, typ: HS.add_mhclo_asset(os.path.join(MH, kind, n, n + ".mhclo"), P.body, asset_type=typ,
                                                  material_type="GAMEENGINE", subdiv_levels=0)
    HS.set_character_skin(skin_file(skin), P.body, skin_type="GAMEENGINE")
    P.parts["eyes"] = add("eyes", "high-poly" if subdiv > 1 else "low-poly", "Eyes")
    if eyes:
        for n in P.parts["eyes"].data.materials[0].node_tree.nodes:
            if n.type == "TEX_IMAGE" and n.image and "eye" in n.image.filepath:
                n.image = bpy.data.images.load(os.path.join(MH, "eyes", "materials", eyes + "_eye.png"), check_existing=True)
    if brows:
        P.parts["brows"] = add("eyebrows", brows, "Eyebrows")
    if lashes:
        P.parts["lashes"] = add("eyelashes", lashes, "Eyelashes")
    if hair:
        P.parts["hair"] = add("hair", hair, "Hair")
    P.clothes = [add("clothes", c, "Clothes") for c in clothes]
    for o in (P.body, *P.parts.values(), *P.clothes):
        o.data.shade_smooth()
        if subdiv:
            md = o.modifiers.new("subdiv", "SUBSURF")
            md.levels = md.render_levels = subdiv if o in (P.body, P.parts["eyes"]) else 1
    P.poser = Poser(P.arm)
    return P


def skin_file(n):
    return os.path.join(MH, "skins", n, n + ".mhmat")


def turn(axis, ang):
    return Matrix.Rotation(ang, 4, axis)


class Poser:
    """תנוחה במרחב השלד: מיקום, כיוון ו-IK לשתי עצמות, ואז כתיבה ל-keyframes."""
    def __init__(self, arm):
        self.arm = arm
        self.rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
        self.par = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
        self.order = [b.name for b in arm.data.bones]
        self.set = {}
        for b in arm.pose.bones:
            b.rotation_mode = "QUATERNION"

    def pose(self, n):
        if n in self.set:
            return self.set[n]
        p = self.par[n]
        return self.rest[n] if p is None else self.pose(p) @ self.rest[p].inverted() @ self.rest[n]

    def at(self, n):
        return self.pose(n).translation.copy()

    def rot(self, n, axis, ang):
        m, h = self.pose(n), self.at(n)
        self.set[n] = Matrix.Translation(h) @ Matrix.Rotation(ang, 4, axis) @ Matrix.Translation(-h) @ m

    def aim(self, n, tip, target):
        h = self.at(n)
        q = (self.at(tip) - h).rotation_difference(Vector(target) - h)
        self.set[n] = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ self.pose(n)

    def ik(self, up, lo, end, target, pole):
        H, T = self.at(up), Vector(target)
        l1 = (self.rest[lo].translation - self.rest[up].translation).length
        l2 = (self.rest[end].translation - self.rest[lo].translation).length
        d = min((T - H).length, (l1 + l2) * .9995)
        u = (T - H).normalized()
        a = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
        pl = Vector(pole); pl = (pl - u * pl.dot(u)).normalized()
        self.aim(up, lo, H + u * a + pl * math.sqrt(max(l1 * l1 - a * a, 0)))
        self.aim(lo, end, T)

    def orient(self, n, R, at=None):
        """כיוון מוחלט: R מסובב את תנוחת המוצא."""
        h = self.at(n) if at is None else Vector(at)
        self.set[n] = Matrix.Translation(h) @ (R.to_4x4() @ self.rest[n].to_3x3().to_4x4())

    def write(self, f=None):
        for n in self.order:
            if n in self.set:
                p = self.par[n]
                base = self.rest[n] if p is None else self.pose(p) @ self.rest[p].inverted() @ self.rest[n]
                loc, q, _ = (base.inverted() @ self.set[n]).decompose()
                b = self.arm.pose.bones[n]
                if f is not None and q.dot(b.rotation_quaternion) < 0:
                    q.negate()
                b.rotation_quaternion = q
                if p is None:
                    b.location = loc
                if f is not None:
                    b.keyframe_insert("rotation_quaternion", frame=f)
                    if p is None:
                        b.keyframe_insert("location", frame=f)


def frame3(f, l):
    f = Vector(f).normalized(); l = Vector(l); l = (l - f * l.dot(f)).normalized()
    return Matrix((f, l, f.cross(l))).transposed()


def to_arm(x, y, z):
    """MakeHuman מביט ל-Y שלילי, הסצנה נוסעת ל-Y חיובי."""
    return Vector((-x, -y, z))


GRIP = (-.020, .032)         # מפרק האצבע ביחס למרכז הידית
BAR = (.27, .48, 1.052)       # מרכז הידית על הכידון


def pose_rider(P, t, f=None):
    q = P.poser
    q.set, P.reach = {}, 0
    life = 0 if P.doll else 1
    bob = .005 * math.sin(t * 17 - .8) * life
    sway = .03 * math.sin(t * 1.9 + .4) * life
    hip = (q.rest["upperleg01.L"].translation + q.rest["upperleg01.R"].translation) / 2
    q.set["root"] = Matrix.Translation(to_arm(0, -.17, .905 + bob) - hip) @ q.rest["root"]
    X, Y, Z = (Vector(v) for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1)))
    if P.doll:
        q.rot("spine05", X, .10)
    else:            # גב מעוגל מעט, אגן מוטה לאחור
        q.rot("root", X, -.16)
        for n, a in (("spine05", .10), ("spine04", .12), ("spine03", .11), ("spine02", .09), ("spine01", .07)):
            q.rot(n, X, a); q.rot(n, Y, -sway * .3)
    # ראש ומבט: העיניים מקדימות את הראש
    look = lambda x: (.34 * smooth(.35, .60, x) - .34 * smooth(.95, 1.2, x) - .38 * smooth(1.55, 1.85, x) + .38 * smooth(2.35, 2.65, x)) * life
    hy = look(t - .10)
    for n, k in (("neck01", .2), ("neck02", .25), ("head", .55)):
        q.rot(n, Z, hy * k)
        q.rot(n, X, (-.30 + .02 * math.sin(t * 5.1)) * k if life else -.10 * k)
        q.rot(n, Y, (.05 + .03 * math.sin(t * 2.3)) * k * life)
    ey = (look(t) - hy) * 1.0 + look(t) * .35 + .015 * math.sin(t * 9) * life
    bl = 0
    for c in (.42, 1.52, 2.62):          # מצמוצים: סגירה מהירה, פתיחה איטית יותר
        bl = max(bl, smooth(c - .085, c, t) * (1 - smooth(c + .03, c + .17, t)))
    P.blink = bl = bl * life
    for s in "LR":
        q.rot("eye." + s, Z, ey)
        q.rot(P.lid_up + s, X, P.lid * bl + (.05 if life else 0)); q.rot(P.lid_lo + s, X, -.12 * bl)
    if life:
        q.rot("jaw", X, .012 + .008 * math.sin(t * 2))
    for sd, g in (("L", 1), ("R", -1)):     # L נמצא ב-X חיובי של השלד
        q.ik("upperleg01." + sd, "lowerleg01." + sd, "foot." + sd, (g * .135, -(.285 + .02 * g), .438), (g * .25, -1, .6))
        q.orient("foot." + sd, Matrix.Rotation(g * .10, 3, "Z"))
        if life:
            q.rot("clavicle." + sd, Z, -g * .10); q.rot("clavicle." + sd, X, .05)
        w0, k3, k2, k5 = (q.rest[n + sd].translation for n in ("wrist.", "finger3-1.", "finger2-1.", "finger5-1."))
        fd = Vector((-g * .10, -1, .12)).normalized()
        knuckle = Vector((g * BAR[0], -BAR[1] + GRIP[0], BAR[2] + GRIP[1]))
        wrist = knuckle - fd * (k3 - w0).length
        q.ik("upperarm01." + sd, "lowerarm01." + sd, "wrist." + sd, wrist, (g * .75, .35, -.9))
        q.orient("wrist." + sd, frame3(fd, (-g, 0, 0)) @ frame3(k3 - w0, k2 - k5).transposed())
        P.reach = max(P.reach, (q.at("wrist." + sd) - wrist).length)
        for i in range(2, 6):
            for j, a in enumerate((.70, 1.25, .85)):
                q.rot(f"finger{i}-{j + 1}.{sd}", X, a + (.04 * (i - 3.5) * life if j == 0 else 0))
        # האגודל עובר מתחת לידית
        q.rot("finger1-1." + sd, X, .95)
        th = q.at("finger1-1." + sd)
        q.aim("finger1-1." + sd, "finger1-2." + sd, th + Vector((-g * .45, -.55, -.75)))
        q.aim("finger1-2." + sd, "finger1-3." + sd, q.at("finger1-2." + sd) + Vector((-g * .10, -1, -.25)))
    if P.hand_up:                 # לתקריב העור: יד מורמת ליד הקסדה, האור עובר בין האצבעות
        e, sd, g = q.at("eye.L"), "L", 1
        for n in q.order:
            if n.startswith("finger") and n.endswith(sd):
                q.set.pop(n, None)
        k3, w0, k2, k5 = (q.rest[n + sd].translation for n in ("finger3-1.", "wrist.", "finger2-1.", "finger5-1."))
        q.ik("upperarm01." + sd, "lowerarm01." + sd, "wrist." + sd, (.142, -.015, e.z - .115), (1, .1, -.8))
        q.orient("wrist." + sd, frame3((-.10, -.05, 1), (-.35, 1, 0)) @ frame3(k3 - w0, k2 - k5).transposed())
        ax = q.pose("wrist." + sd).to_3x3() @ q.rest["wrist." + sd].to_3x3().inverted() @ (k2 - k5).normalized()
        for i in range(2, 6):
            for j in range(3):
                q.rot(f"finger{i}-{j + 1}.{sd}", ax, -(.16, .22, .16)[j] * (1 + .12 * (i - 2)))
    q.write(f)


def rest_coords(o):
    """קואורדינטות במצב מנוחה כולל Shape Keys, בלי שלד ומסכות."""
    k = o.data.shape_keys
    n = len(o.data.vertices)
    if not k:
        v = np.empty(n * 3, np.float32); o.data.vertices.foreach_get("co", v); return v.reshape(-1, 3)
    b = np.empty(n * 3, np.float32); k.key_blocks[0].data.foreach_get("co", b)
    out = b.copy()
    for kb in k.key_blocks[1:]:
        if kb.value:
            c = np.empty(n * 3, np.float32); kb.data.foreach_get("co", c); out += (c - b) * kb.value
    return out.reshape(-1, 3)


def group_mask(o, name):
    g = o.vertex_groups[name].index
    return np.array([any(e.group == g and e.weight > .3 for e in v.groups) for v in o.data.vertices])


def bind(o, P, bone):
    """הצמדה קשיחה לעצם אחת."""
    o.parent = P.arm
    o.vertex_groups.new(name=bone).add(range(len(o.data.vertices)), 1, "REPLACE")
    o.modifiers.new("arm", "ARMATURE").object = P.arm


def build_helmet(P):
    """קסדה פתוחה, במידות הגולגולת של הדמות."""
    v = rest_coords(P.body)
    e = P.poser.rest["eye.L"].translation
    hd = v[group_mask(P.body, "body")]
    hd = hd[hd[:, 2] > e.z + .035] * 100
    c = (hd.min(0) + hd.max(0)) / 2
    rx, ry = (hd.max(0) - hd.min(0))[:2] / 2
    top, brow = hd[:, 2].max(), e.z * 100 + 4.6
    s = SDF((-rx - 5, -ry - 5, brow - 10), (rx + 5, ry + 8, top + 5), .2)
    x, y, z = s.p                                    # כאן Y חיובי = קדימה
    cz = brow - 1.0
    H = top - cz
    dome = lambda t: s.ell((0, 0, cz), (rx + t, ry + t, H + t))
    low = np.maximum(brow + .23 * (y - ry), cz - 6.0) - z          # גבוה במצח, נמוך בעורף
    cyl = np.sqrt((x / (rx + 2.3)) ** 2 + (y / (ry + 2.3)) ** 2) * (rx + 2.3) - (rx + 2.3)
    outer = np.where(z > cz, dome(2.3), cyl)
    cyi = np.sqrt((x / (rx + .55)) ** 2 + (y / (ry + .55)) ** 2) * (rx + .55) - (rx + .55)
    inner = np.where(z > cz, dome(.55), cyi)
    ear = v[group_mask(P.body, "ears")] * 100
    ec, er = (ear.min(0) + ear.max(0)) / 2, (ear.max(0) - ear.min(0)) / 2
    earcut = s.ell((0, -(ec[1] - c[1]), ec[2] - .8), (40, er[1] + 1.3, er[2] + 2.0))
    shell = np.maximum(np.maximum(np.maximum(outer, low), -inner), -earcut)
    s.add(shell, .35)
    o, _ = s.mesh("helmet", None)
    fl = np.array((-1, -1, 1)) * .01
    off = np.array((c[0], c[1], 0)) * .01
    def place(ob):
        w = np.empty(len(ob.data.vertices) * 3, np.float32); ob.data.vertices.foreach_get("co", w)
        ob.data.vertices.foreach_set("co", (w.reshape(-1, 3) * (-1, -1, 1) + off).astype(np.float32).ravel()); ob.data.update()
        bind(ob, P, "head")
    o.data.materials.append(mat("ece7dc", .22)); place(o)
    # מצחייה, פס, ורצועת סנטר
    s = SDF((-rx - 5, 0, brow - 6), (rx + 5, ry + 9, top + 5), .2)
    x, y, z = s.p
    vis = np.maximum(np.maximum(s.ell((0, 1.5, brow + 1.4), (rx + 2.7, ry + 5.6, 2.3)), -s.ell((0, 1.0, brow - .1), (rx + 3.0, ry + 6.2, 2.9))), ry * .55 - y)
    s.add(np.maximum(vis, -np.where(z > cz, s.ell((0, 0, cz), (rx + 2.0, ry + 2.0, H + 2.0)), -1e3)), .1)
    o, _ = s.mesh("visor", None); o.data.materials.append(mat(BLACK, .3)); place(o)
    s = SDF((-2.2, -ry - 5, cz - 7), (2.2, ry + 5, top + 5), .2)
    x, y, z = s.p
    st = np.maximum(np.maximum(np.abs(np.where(z > cz, s.ell((0, 0, cz), (rx + 2.3, ry + 2.3, H + 2.3)),
         np.sqrt((x / (rx + 2.3)) ** 2 + (y / (ry + 2.3)) ** 2) * (rx + 2.3) - (rx + 2.3))) - .10, np.abs(x) - 1.5), np.maximum(brow + .23 * (y - ry), cz - 6.0) + .15 - z)
    s.add(st, .05)
    o, _ = s.mesh("helmet_stripe", None); o.data.materials.append(mat(RED, .25)); place(o)
    from mathutils.bvhtree import BVHTree
    f = [tuple(p.vertices) for p in P.body.data.polygons]
    gm = group_mask(P.body, "body")
    tree = BVHTree.FromPolygons([tuple(q) for q in v], [q for q in f if all(gm[i] for i in q)])
    jawz = P.poser.rest["jaw"].translation.z
    pts = []
    for a in np.linspace(-1, 1, 41):
        th = a * math.pi / 2                       # לולאה מצד לצד מתחת לסנטר
        o0 = Vector((math.sin(th) * .20, c[1] * .01 + .004 - .030 * math.cos(th), e.z + .012 - .20 * math.cos(th)))
        o0 = Vector((math.sin(th) * .20, c[1] * .01 - .012 - .036 * math.cos(th) ** 2, e.z + .015 - .22 * math.cos(th)))
        tgt = Vector((0, c[1] * .01 - .02 - .026 * math.cos(th) ** 2, e.z - .035))
        h = tree.ray_cast(o0, (tgt - o0).normalized())
        pts.append((h[0] + (o0 - tgt).normalized() * .0025) * 100)
    k = np.array(pts)
    for _ in range(3):
        k[1:-1] = (k[:-2] + k[1:-1] * 2 + k[2:]) / 4
    k = np.vstack([k[:1] + (0, 0, 5.5), k, k[-1:] + (0, 0, 5.5)])       # הרצועה נכנסת לתוך הקסדה
    cu = tubes("strap_c", [k], .38, mat(BLACK), None)
    me = bpy.data.meshes.new_from_object(cu.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(cu)
    o = link("strap", me); bind(o, P, "head")
    if "hair" in P.parts:        # שיער שמתחת לקסדה נדחס פנימה, כדי שלא יבצבץ
        ho = P.parts["hair"]
        w = rest_coords(ho) * 100
        q = (w - (c[0], c[1], cz)) * (-1, -1, 1)
        rim = np.maximum(brow + .23 * (q[:, 1] - ry), cz - 6.0) - cz
        up = np.maximum(q[:, 2], 0)
        k = np.sqrt((q[:, 0] / (rx + .35)) ** 2 + (q[:, 1] / (ry + .35)) ** 2 + (up / (H + .35)) ** 2)
        f = np.where((q[:, 2] > rim - .6) & (k > 1), 1 / k, 1)[:, None]
        q = np.c_[q[:, :2] * f, np.where(q[:, 2:] > 0, q[:, 2:] * f, q[:, 2:])]
        ho.data.vertices.foreach_set("co", ((q * (-1, -1, 1) + (c[0], c[1], cz)) * .01).astype(np.float32).ravel()); ho.data.update()


def poly_atlas(o):
    """תא UV נפרד לכל פאה בגוף הדמות. מחזיר UV לכל קודקוד של כל משולש."""
    me = o.data
    n = len(me.polygons)
    g = math.ceil(math.sqrt(n))
    tot, st = np.empty(n, np.int32), np.empty(n, np.int32)
    me.polygons.foreach_get("loop_total", tot); me.polygons.foreach_get("loop_start", st)
    uv = np.zeros((len(me.loops), 2))
    cor = np.array([(.1, .1), (.9, .1), (.9, .9), (.1, .9)])
    i = np.arange(n)
    for k in range(4):
        ok = tot > k
        uv[st[ok] + k] = (np.stack([i % g, i // g], 1)[ok] + cor[k]) / g
    l = me.uv_layers.new(name="hair_uv", do_init=False)
    l.data.foreach_set("uv", uv.astype(np.float32).ravel())
    me.calc_loop_triangles()
    lt = np.empty(len(me.loop_triangles) * 3, np.int32); me.loop_triangles.foreach_get("loops", lt)
    vt = np.empty(len(me.loop_triangles) * 3, np.int32); me.loop_triangles.foreach_get("vertices", vt)
    for md in o.modifiers:
        if md.type == "SUBSURF":
            md.uv_smooth = "NONE"
    return uv[lt.reshape(-1, 3)], vt.reshape(-1, 3)


def rider_hair(P):
    """זקן, שפם, גבות, ריסים ושיער עורף. כל שערה מתחילה בעור ונעה איתו."""
    from mathutils.bvhtree import BVHTree
    rg = np.random.default_rng(SEED + 1)
    o = P.body
    tuv, tri = poly_atlas(o)
    v = rest_coords(o) * 100                                # הצורה הסופית: לפיה מחליטים איפה גדל שיער
    n0 = len(v)
    base = np.empty(n0 * 3, np.float32); o.data.shape_keys.key_blocks[0].data.foreach_get("co", base)
    base = base.reshape(-1, 3) * 100                         # צורת הבסיס: אליה מוצמדות השערות
    gm = group_mask(o, "body")
    R = P.poser.rest
    eye = np.array(R["eye.L"].translation) * 100
    keep = gm[tri].all(1) & (v[tri].mean(1)[:, 2] > eye[2] - 17)
    tri, tuv = tri[keep], tuv[keep]
    A = v[tri]
    cr = np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0])
    ar = np.linalg.norm(cr, axis=1)
    vn = np.zeros_like(v)
    for k in range(3):
        np.add.at(vn, tri[:, k], cr)
    vn = unit(vn)

    def scatter(dens, n):
        """n שורשים, בדחייה לפי פונקציית צפיפות."""
        out = []
        got = 0
        while got < n:
            m = 300000
            f = rg.choice(len(tri), m, p=ar / ar.sum())
            q1, q2 = np.sqrt(rg.random(m)), rg.random(m)
            bc = np.stack([1 - q1, q1 * (1 - q2), q1 * q2], 1)[:, :, None]
            I = lambda a: (a * bc).sum(1)
            pt = I(v[tri[f]])
            nr = unit(I(vn[tri[f]]))
            ok = rg.random(m) < dens(pt, nr)
            out.append([x[ok] for x in (pt, I(base[tri[f]]), nr, I(tuv[f]))])
            got += ok.sum()
        return [np.concatenate(x)[:n] for x in zip(*out)]

    def grow(name, roots, d, L, lift, bend, rad, col, var=.18, k=6, jit=.14):
        p0, b0, nr, uv = roots
        n = len(p0)
        d = d - (d * nr).sum(1, keepdims=True) * nr
        d = unit(unit(d) + rg.normal(0, jit, (n, 3)))
        t = np.linspace(0, 1, k)[None, :, None]
        pts = b0[:, None] + (L * rg.uniform(.7, 1.25, n))[:, None, None] * (nr[:, None] * lift * (t - bend * t ** 2) + d[:, None] * t ** 1.2)
        c = np.array(col) * rg.uniform(1 - var, 1 + var * 1.6, (n, 1)) * (1 + rg.normal(0, .05, (n, 3)))
        return hair_curves(name, o, "hair_uv", pts * .01, uv, rad * .01, c, hair_material(name, .30))

    M, N = P.mouth, P.nose
    ear = v[group_mask(o, "ears")]
    ear_y = ear[:, 1].min()                                   # קצה קדמי של האוזן
    fr = v[gm & (np.abs(v[:, 0]) < .8) & (v[:, 1] < M[1] + 2.2) & (v[:, 2] < M[2] - 2) & (v[:, 2] > M[2] - 7)]
    chin = fr[:, 2].min()
    lip = v[group_mask(o, "lips")]
    lx, lt_, lb = np.abs(lip[:, 0]).max(), lip[:, 2].max(), lip[:, 2].min()

    def beard(p, nr):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        up = M[2] + .1 + .17 * np.maximum(x - 1.8, 0) ** 2
        top = smoothstep(up + .5, up - 1.1, z)
        back = smoothstep(ear_y + .5, ear_y - .7, y)
        neck = smoothstep(chin - 1.2, chin + .5, z + .30 * (y - M[1] - 2))
        lipd = np.sqrt((x / (lx + .30)) ** 2 + (np.where(z > M[2], (z - M[2]) / (lt_ - M[2] + .22), (z - M[2]) / (M[2] - lb + .22))) ** 2)
        off = smoothstep(1.0, 1.18, lipd)
        below = 1 - .55 * np.exp(-((x - 1.5) / .55) ** 2 - ((z - lb + .55) / .5) ** 2)
        d = top * back * neck * off * below
        mz = (N[2] + lt_) / 2 - .25
        mus = np.exp(-((z - mz + .06 * x * x) / .62) ** 4) * smoothstep(lx + .9, lx - .3, x) * (1 - .55 * np.exp(-(x / .22) ** 2)) * (y < N[1] + 3.6) * off * 1.6
        inside = (nr[:, 1] < .35) | (z < chin + 1)
        return np.maximum(d, mus) * inside * .9
    rt = scatter(beard, 21000)
    p0 = rt[0]
    x, z, sg = np.abs(p0[:, 0]), p0[:, 2], np.sign(p0[:, 0])
    ms = np.exp(-((z - (N[2] + lt_) / 2 + .2) / .9) ** 2) * (x < lx + .6)
    ch = np.exp(-(x / 2.2) ** 2) * (z < M[2] - 1)
    d = np.stack([sg * (.18 + .75 * ms) * (1 - ch * .6), .35 * smoothstep(3, 6, x) * -1 - .55 * ch, -1 + .25 * ms], 1)
    edge = beard(p0, rt[2])
    grow("beard", rt, d, (.16 + .34 * np.clip(edge / .8, 0, 1)) * (1 + .35 * ch), .62, .35, .0056, srgb("1c0f09")[:3], .3)

    # גבות: לאורך הגבה של MakeHuman
    from mathutils.kdtree import KDTree
    bw = rest_coords(P.parts["brows"]) * 100
    ins = {g: bw[np.sign(bw[:, 0]) == g] for g in (-1, 1)}
    fit = {g: (np.polyfit(np.abs(q[:, 0]), q[:, 2], 2), np.abs(q[:, 0]).min(), np.abs(q[:, 0]).max()) for g, q in ins.items()}

    def brow_u(p):
        g = np.where(p[:, 0] > 0, 1, -1)
        u, off_ = np.zeros(len(p)), np.zeros(len(p))
        for k, (c, a, b) in fit.items():
            w = g == k
            u[w] = (np.abs(p[w, 0]) - a) / (b - a)
            off_[w] = p[w, 2] - np.polyval(c, np.abs(p[w, 0]))
        return u, off_

    def brow(p, nr):
        u, dz = brow_u(p)
        wd = .40 * (1 - .62 * np.clip(u, 0, 1) ** 1.5)
        return np.exp(-(dz / wd) ** 4) * smoothstep(-.02, .14, u) * smoothstep(1.0, .75, u) * (p[:, 1] < eye[1]) * .95
    rt = scatter(brow, 1500)
    u, dz = brow_u(rt[0]); g = np.sign(rt[0][:, 0])
    d = np.stack([g * (.35 + .75 * u), .25 * u, .95 * (1 - u) ** 1.6 - .35 * u - dz * .9 * u], 1)
    grow("eyebrows", rt, d, .55 + .30 * np.sin(np.clip(u, 0, 1) * math.pi), .30, .8, .0056, srgb("140b07")[:3], .2, jit=.10)

    # ריסים: משורש הריסים של MakeHuman, מוצמדים למשולש הקרוב בעפעף
    tree = BVHTree.FromPolygons([tuple(q) for q in v], [tuple(int(i) for i in t) for t in tri])
    lv = rest_coords(P.parts["lashes"]) * 100
    pts, uvs = [], []
    for g in (-1, 1):
        c = np.array((g * eye[0], eye[1], eye[2]))
        L = lv[np.sign(lv[:, 0]) == g]
        for sgn, cnt, ln in ((1, 95, .80), (-1, 55, .42)):
            q = L[(np.sign(L[:, 2] - c[2] + .10) == sgn)]
            dist = np.array([tree.find_nearest(Vector(a))[3] for a in q])
            q = q[dist < np.quantile(dist, .35)]
            pf = [np.polyfit(q[:, 0], q[:, i], 3) for i in (1, 2)]
            for xx in np.linspace(q[:, 0].min(), q[:, 0].max(), cnt) + rg.normal(0, .02, cnt):
                h, _, fi, _ = tree.find_nearest(Vector((xx, np.polyval(pf[0], xx), np.polyval(pf[1], xx))))
                T = tri[fi]
                B = np.linalg.lstsq(np.r_[v[T].T, np.ones((1, 3))], np.r_[np.array(h), 1], rcond=None)[0]
                r0 = (base[T] * B[:, None]).sum(0)
                side = (xx - c[0]) * .45
                l = ln * rg.uniform(.75, 1.1) * (1 - .25 * abs(xx - c[0]) / 1.6)
                pts.append([r0 + l * np.array((side * t, -1.0 * t + .25 * t * t, sgn * (.05 * t + .75 * t * t))) for t in np.linspace(0, 1, 7)])
                uvs.append((tuv[fi] * B[:, None]).sum(0))
    hair_curves("lashes_h", o, "hair_uv", np.array(pts) * .01, np.array(uvs), .000055, np.tile(srgb("140c08")[:3], (len(pts), 1)), hair_material("lashes_h", .25))

    # שיער קצר בעורף ובפאות, מתחת לשולי הקסדה
    sc = group_mask(o, "scalp").astype(float)
    acc = sc.copy()
    kd = KDTree(int(sc.sum()))
    for i, k in enumerate(np.nonzero(sc)[0]):
        kd.insert(v[k], i)
    kd.balance()
    ez0, ez1 = ear[:, 2].min(), ear[:, 2].max()

    def scalp(p, nr):
        z = p[:, 2]
        w = (z < eye[2] + 6.2) & (z > ez0 - 3.0) & (p[:, 1] > ear_y - 2.4) & ((p[:, 1] > ear_y - .3) | (z > M[2] + 2.0))
        in_ear = (np.abs(p[:, 0]) > np.abs(ear[:, 0]).min() - .1) & (p[:, 1] > ear_y - .3) & (p[:, 1] < ear[:, 1].max() + .3) & (z < ez1 + .3)
        d = np.zeros(len(p))
        for i in np.nonzero(w & ~in_ear)[0]:
            side = p[i, 1] < ear[:, 1].max()
            d[i] = 1 if side else smoothstep(1.6, .3, kd.find(p[i])[2])
        return d * smoothstep(ez0 - 3.0, ez0 - 1.0, z)
    rt = scatter(scalp, 14000)
    y = rt[0][:, 1]
    fz = smoothstep(ear_y - 1, ear_y + 4, y)
    d = np.stack([np.zeros(len(y)), .9 - .7 * fz, -.8 - .3 * fz], 1)
    grow("scalp_hair", rt, d, .7 + 1.0 * fz * smoothstep(ez0 - 3, ez0 + 1, rt[0][:, 2]), .40, .55, .0056, srgb("170c07")[:3], .25)
    for k in ("brows", "lashes"):
        P.parts[k].hide_render = P.parts[k].hide_viewport = True


def build_rider_real(rig):
    P = make_person("rider", dict(gender=1, age=.55, muscle=.58, weight=.50, height=.56, proportions=.62), (.08, .77, .15),
                    "young_caucasian_male", ["male_casualsuit05", "punkduck_running_shoes_01"], eyes="brown", subdiv=2, hair=None if FORCE.get("doll") or on("hair") else "short02",
                    targets=() if FORCE.get("doll") else RIDER_FACE)
    P.doll, P.hand_up = bool(FORCE.get("doll")), False
    P.arm.parent, P.arm.rotation_euler = rig, (0, 0, math.pi)
    r = P.poser.rest
    a, b = (P.arm.data.bones[f"orbicularis0{i}.L"].tail_local.z for i in (3, 4))
    P.lid_up, P.lid_lo = ("orbicularis03.", "orbicularis04.") if a > b else ("orbicularis04.", "orbicularis03.")
    P.lid = .55
    if not P.doll:
        wet_eyes(P)
    if on("skin") or on("hair"):
        paint_skin(P)
    if on("hair"):
        rider_hair(P)
    build_helmet(P)
    for s in (-1, 1):            # ידיות עגולות
        cu = tubes("grip", [[(s * 17, 48, 105.2), (s * 34, 48, 105.2)]], 1.45, mat(BLACK), rig)
        cu.data.use_fill_caps = True
    pose_rider(P, 0)
    return P


RIDER_FACE = [("asym/asym-nose-2-l", .5), ("asym/asym-brown-1-r", .6), ("asym/asym-mouth-1-l", .5), ("asym/asym-eye-3-l", .4),
              ("asym/asym-jaw-2-r", .4), ("nose/nose-hump-incr", .45), ("chin/chin-jaw-drop-incr", .2),
              ("cheek/l-cheek-volume-decr", .35), ("cheek/r-cheek-volume-decr", .3)]


# ------------------------------------------------------------------ שלב 6: קהל
# (שם, מאקרו, (אסיה, אירופה, אפריקה), עור, בגדים, שיער, עיניים)
CAST = [
    ("m_shirt", dict(gender=1, age=.52, height=.62, weight=.45, muscle=.6), (.1, .8, .1), "young_caucasian_male2",
     ["male_casualsuit03", "shoes02"], "short01", "brown"),
    ("w_jeans", dict(gender=0, age=.50, height=.52, weight=.42), (.1, .8, .1), "young_caucasian_female",
     ["female_casualsuit01", "punkduck_comfortable_sneakers"], "ponytail01", "green"),
    ("m_old", dict(gender=1, age=.80, height=.45, weight=.72, muscle=.45), (0, 1, 0), "old_caucasian_male",
     ["elvs_male_shirt_untucked_bd1", "mindfront_male_trousers_1", "shoes01", "fedora01"], None, "grey"),
    ("w_cardigan", dict(gender=0, age=.62, height=.60, weight=.50), (.1, .7, .2), "middleage_caucasian_female",
     ["toigo_basic_tucked_t-shirt", "punkduck_female_tight_jeans", "mindfront_cardigan_long_open_front", "culturalibre_sneakers"], "long01", "brown"),
    ("m_polo", dict(gender=1, age=.50, height=.72, weight=.48, muscle=.72), (0, .15, .85), "young_african_male",
     ["namuhekam_male_polo_shirt", "punkduck_male_classic_jeans", "punkduck_running_shoes_01"], "short04", "brown"),
    ("w_old", dict(gender=0, age=.78, height=.38, weight=.68), (0, 1, 0), "old_caucasian_female",
     ["mindfront_knitted_sweater_01", "mindfront_female_trousers_1", "shoes04"], "bob01", "bluegreen"),
    ("m_work", dict(gender=1, age=.66, height=.55, weight=.65, muscle=.6), (.1, .8, .1), "middleage_caucasian_male",
     ["male_worksuit01", "shoes03"], "short02", "brown"),
    ("w_blouse", dict(gender=0, age=.52, height=.66, weight=.45), (0, .2, .8), "young_african_female",
     ["punkduck_lace_up_blouse", "mindfront_female_trousers_1", "punkduck_comfortable_sneakers"], "braid01", "brown"),
]
# הולכים: (דמות, x, y התחלתי, כיוון, מהירות מ/ש, פאזה 0-1, צבע בגד). ימין = עם הקטנוע, שמאל = לקראתו.
WALKERS = [
    (3, 1.31, 3.1, 1, 1.15, .10, "ffffff"), (0, 1.31, 5.6, 1, 1.32, .55, "ffffff"), (7, 1.31, 8.9, 1, 1.05, .32, "ffffff"),
    (2, 1.31, 11.8, 1, .82, .80, "ffffff"), (1, 1.31, 14.6, 1, 1.25, .21, "c9a0a0"), (4, 1.31, 18.0, 1, 1.42, .67, "a8c0e0"),
    (1, -1.20, 5.4, -1, 1.22, .44, "ffffff"), (4, -1.16, 7.9, -1, 1.38, .92, "ffffff"), (5, -1.22, 10.6, -1, .78, .15, "ffffff"),
    (6, -1.18, 13.0, -1, 1.02, .60, "ffffff"), (3, -1.20, 16.4, -1, 1.18, .28, "d8b080"), (0, -1.16, 19.8, -1, 1.36, .74, "90b890"),
]
FAR_Y = 21.0          # מעבר לזה: גרסה מפושטת (מתחת ל-10% מהפוליגונים)


def shoe_drop(P):
    """כמה הסוליה יורדת מתחת לכף הרגל, כדי שהיא תעמוד בדיוק על הרצפה."""
    return -min(rest_coords(c)[:, 2].min() for c in P.clothes)


def tintable(P):
    for o in P.clothes:
        nt = o.data.materials[0].node_tree
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        if not b.inputs["Base Color"].links:
            continue
        src = b.inputs["Base Color"].links[0].from_socket
        oi, mx = nt.nodes.new("ShaderNodeObjectInfo"), nt.nodes.new("ShaderNodeMix")
        mx.data_type, mx.blend_type = "RGBA", "MULTIPLY"
        mx.inputs[0].default_value = 1
        nt.links.new(src, mx.inputs[6]); nt.links.new(oi.outputs["Color"], mx.inputs[7])
        nt.links.new(mx.outputs[2], b.inputs["Base Color"])


def clone(P, parts, col):
    """אדם נוסף עם אותה גאומטריה (בלי זיכרון נוסף) ושלד משלו."""
    Q = Person()
    Q.arm = P.arm.copy(); Q.arm.animation_data_clear()
    bpy.context.scene.collection.objects.link(Q.arm)
    Q.objs = []
    for o in parts:
        c = o.copy(); bpy.context.scene.collection.objects.link(c)
        c.parent, c.hide_render = Q.arm, False
        c.color = srgb(col)
        for m in c.modifiers:
            if m.type == "ARMATURE":
                m.object = Q.arm
        Q.objs.append(c)
    Q.poser, Q.drop = Poser(Q.arm), P.drop
    return Q


def simplify(P, ratio=.09):
    """גרסה רחוקה: כל חלקי הדמות מאוחדים לרשת אחת דלילה."""
    vl = bpy.context.view_layer
    out = []
    for o in [P.body, *P.clothes, *[P.parts[k] for k in ("hair",) if k in P.parts]]:
        c = o.copy(); c.data = o.data; bpy.context.scene.collection.objects.link(c)
        for m in list(c.modifiers):
            if m.type in ("ARMATURE", "SUBSURF"):
                c.modifiers.remove(m)
        vl.update()
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(c.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        d = bpy.data.objects.new(P.body.name + "_far", me); bpy.context.scene.collection.objects.link(d)
        if not d.vertex_groups:
            for g in o.vertex_groups:
                d.vertex_groups.new(name=g.name)
        bpy.data.objects.remove(c)
        dm = d.modifiers.new("dec", "DECIMATE"); dm.ratio = ratio if o is not P.parts.get("hair") else .5
        vl.update()
        dg = bpy.context.evaluated_depsgraph_get()
        m2 = bpy.data.meshes.new_from_object(d.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        d.modifiers.clear(); d.data = m2
        d.modifiers.new("arm", "ARMATURE").object = P.arm
        d.parent = P.arm
        out.append(d)
    return out


def foot_track(q, sd, u, half, lift=.075):
    """מיקום הקרסול והטיית כף הרגל. u = פאזה 0..1, השליש האחרון באוויר.
    בזמן מגע הרגל מסתובבת סביב העקב או סביב הכרית בלבד, ולכן אינה מחליקה."""
    A = q.rest["foot." + sd].translation
    B = q.rest["toe2-1." + sd].translation
    ball, heel = Vector((A.x, B.y + .012, 0)), Vector((A.x, A.y + .045, 0))
    ST = .62

    def planted(k):          # k = 0..1 בתוך המגע. אפס = הקרסול ביחס לנקודת הדריכה
        up, dn = -.30 * (1 - smooth(0, .18, k)), .62 * smooth(.58, 1, k)
        if dn > 0:
            R, pv, a = Matrix.Rotation(dn, 3, "X"), ball, dn
        else:
            R, pv, a = Matrix.Rotation(up, 3, "X"), heel, up
        return pv + R @ (A - pv), a
    if u < ST:
        p, a = planted(u / ST)
        fwd = half * (1 - 2 * u / ST)              # הגוף מתקדם, הרגל נשארת
        return p + Vector((0, -fwd, 0)), a, True
    k = (u - ST) / (1 - ST)
    (p0, a0), (p1, a1) = planted(1), planted(0)
    e = smooth(0, 1, k)
    p = p0.lerp(p1, e) + Vector((0, half * (1 - 2 * e), lift * math.sin(math.pi * k) ** 1.5))
    return p, a0 + (a1 - a0) * smooth(0, .85, k), False


def walk_pose(Q, W, t, f):
    q = Q.poser; q.set = {}
    X, Y, Z = (Vector(v) for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1)))
    leg = q.rest["upperleg01.L"].translation.z - q.rest["foot.L"].translation.z
    step = .80 * leg * (W["v"] / 1.25) ** .45
    T = 2 * step / W["v"]
    half = W["v"] * T * .62 / 2
    ph = W["ph"] + t / T
    c = 2 * math.pi * ph
    Q.arm.location = (W["x"], W["y"] + W["dir"] * W["v"] * t, Q.drop)
    drop = .042 + leg - math.sqrt(leg * leg - (half * .80) ** 2)
    q.set["root"] = Matrix.Translation((.018 * math.sin(c + 1.0), -.01, -drop + .016 * math.cos(2 * c - .5))) @ q.rest["root"]
    q.rot("root", Z, -.09 * math.cos(c)); q.rot("root", X, .03)
    for n, k in (("spine04", .5), ("spine02", .5), ("spine01", .45)):
        q.rot(n, Z, .12 * k * math.cos(c)); q.rot(n, X, .02)
    q.rot("neck02", Z, -.04 * math.cos(c)); q.rot("head", Z, W["look"] * math.sin(t * 1.3 + 6 * W["ph"])); q.rot("head", X, .03 * math.sin(2 * c))
    Q.contact = {}
    for sd, g, o in (("L", 1, 0), ("R", -1, .5)):
        p, a, Q.contact[sd] = foot_track(q, sd, (ph + o) % 1, half)
        p.x -= g * .035
        q.ik("upperleg01." + sd, "lowerleg01." + sd, "foot." + sd, p, (g * .12, -1, .15))
        q.orient("foot." + sd, Matrix.Rotation(a, 3, "X"))
        if a > .02:                                 # אצבעות נשארות שטוחות כשהעקב עולה
            for i in range(1, 6):
                q.rot(f"toe{i}-1.{sd}", X, -a * .9)
        sw = -math.cos(c + (0 if g > 0 else math.pi)) * (.26 + .16 * (W["v"] - .8))
        sh = q.at("upperarm01." + sd)
        el = sh + Vector((g * .20, sw * 1.0 + .06, -1))
        q.aim("upperarm01." + sd, "lowerarm01." + sd, el)
        e2 = q.at("lowerarm01." + sd)
        q.aim("lowerarm01." + sd, "wrist." + sd, e2 + Vector((-g * .03, sw * 1.0 - .30, -1)))
        for i in range(2, 6):
            for j in range(3):
                q.rot(f"finger{i}-{j + 1}.{sd}", Y, g * .22)
    q.write(f)
    Q.arm.keyframe_insert("location", frame=f)


def vendor_pose(Q, W, t, f):
    q = Q.poser; q.set = {}
    X, Y, Z = (Vector(v) for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1)))
    w = .9 + .5 * W["ph"]
    sx = .015 * math.sin(t * w + 6 * W["ph"])
    q.set["root"] = Matrix.Translation((sx, -.01, -.012)) @ q.rest["root"]
    for n in ("spine04", "spine03", "spine01"):
        q.rot(n, X, .05 + .012 * math.sin(t * 1.7 + W["ph"] * 9)); q.rot(n, Z, .05 * math.sin(t * w + W["ph"] * 5))
    q.rot("neck02", Z, W["look"]); q.rot("head", Z, W["look"] + .12 * math.sin(t * 1.4 + W["ph"] * 7)); q.rot("head", X, .06)
    for sd, g in (("L", 1), ("R", -1)):
        q.ik("upperleg01." + sd, "lowerleg01." + sd, "foot." + sd, q.rest["foot." + sd].translation - Vector((g * .03, 0, 0)), (g * .1, -1, .1))
        q.orient("foot." + sd, Matrix.Identity(3))
        sh = q.at("upperarm01." + sd)
        wave = W["wave"] and sd == "R"
        if wave:                      # מציע סחורה לעוברים
            tg = sh + Vector((g * .10, -.30, -.06 + .05 * math.sin(t * 5 + W["ph"] * 6)))
        else:
            tg = sh + Vector((g * .03, -.23, -.36 + .012 * math.sin(t * 3 + W["ph"] * 4)))
        q.ik("upperarm01." + sd, "lowerarm01." + sd, "wrist." + sd, tg, (g * .8, .5, -.6))
        for i in range(2, 6):
            for j in range(3):
                q.rot(f"finger{i}-{j + 1}.{sd}", X, .18)
    q.write(f)


def build_crowd():
    global CROWD
    CROWD = []
    rg = random.Random(SEED + 3)
    full, far = [], []
    for name, macro, race, skin, clothes, hair, eyes in CAST:
        P = make_person(name, macro, race, skin, clothes, hair, eyes=eyes, subdiv=0)
        P.drop = shoe_drop(P); tintable(P)
        parts = [P.body, *P.parts.values(), *P.clothes]
        for o in parts[:1]:
            m = o.modifiers.new("subdiv", "SUBSURF"); m.levels = m.render_levels = 1
        far.append(simplify(P))
        full.append(parts); P.src = True
        for o in (*parts, *far[-1]):
            o.hide_render = o.hide_viewport = True
        CROWD.append(P)
    src, CROWD = CROWD, []

    def spawn(i, W, near, col):
        for o in (full[i] if near else far[i]):
            o.hide_viewport = False
        Q = clone(src[i], full[i] if near else far[i], col)
        for o in full[i] + far[i]:
            o.hide_viewport = True
        Q.W, Q.near = W, near
        CROWD.append(Q)
        return Q
    walkers = list(WALKERS)
    y = 22.5
    while y < 38:                                  # רחוקים: אותן דמויות בגרסה פשוטה
        for s in (1, -1):
            walkers.append((rg.randrange(8), s * rg.uniform(1.18, 1.30), y + rg.uniform(0, .8), s, rg.uniform(.85, 1.4), rg.random(),
                            rg.choice(["ffffff", "d0a090", "90a8d0", "a0c0a0", "e0d0a0"])))
        y += 2.9
    for i, x, y, d, v, ph, col in walkers:
        Q = spawn(i, dict(x=x, y=y, dir=d, v=v, ph=ph, look=rg.uniform(.08, .3), kind="walk"), y < FAR_Y, col)
        Q.arm.rotation_euler.z = math.pi if d > 0 else 0
        for f in range(1, N_FRAMES + 1):
            walk_pose(Q, Q.W, (f - 1) / FPS, f)
    k = 0
    for s in (-1, 1):                              # מוכרים במרכז הדוכן, בין השולחן לקיר
        y = Y0 + (.3 if s > 0 else 1.5)
        while y < 34:
            cy = y + 1.15 + rg.uniform(-.5, .5)
            if cy > 0:
                Q = spawn((6, 5, 2, 7, 0, 3, 4, 1)[k % 8], dict(ph=rg.random(), look=rg.uniform(-.25, .25), wave=k % 3 == 0, kind="vendor"), cy < 15,
                          rg.choice(["ffffff", "ffffff", "e0b0a0", "a0b8d8", "b8d0a8"]))
                Q.arm.location = (s * 3.03, cy, Q.drop)
                Q.arm.rotation_euler.z = -s * math.pi / 2 + rg.uniform(-.25, .25)
                for f in range(1, N_FRAMES + 1, 3 if cy < 15 else 8):
                    vendor_pose(Q, Q.W, (f - 1) / FPS, f)
                k += 1
            y += 2.3 + .95
    n = [sum(len(o.data.polygons) for o in c[i]) for c in (full, far) for i in range(8)]
    print(f"crowd: {sum(q.near for q in CROWD)} detailed (~{sum(n[:8]) // 8} faces), {sum(not q.near for q in CROWD)} simple (~{sum(n[8:]) // 8} faces)", flush=True)


def check_crowd():
    """בדיקה מספרית על השלד המונפש: החלקת רגליים, גובה סוליה, ומרחקים מהקטנוע ומהדוכנים."""
    sc = bpy.context.scene
    W = [q for q in CROWD if q.W["kind"] == "walk"]
    rig = bpy.data.objects["rig"]
    prev, slip, zmin, clear, side, gap = {}, [], [], [], [], []
    for f in range(1, N_FRAMES + 1):
        sc.frame_set(f)
        ry, rx = rig.matrix_world.translation.y, rig.matrix_world.translation.x
        pos = []
        for i, Q in enumerate(W):
            M = Q.arm.matrix_world
            loc = M.translation
            pos.append(loc.copy())
            for b in ("wrist.L", "wrist.R", "shoulder01.L", "shoulder01.R", "foot.L", "foot.R"):
                w = M @ Q.arm.pose.bones[b].head
                side.append(1.725 - abs(w.x) - .06)
                if -1.1 < w.y - ry < 1.2:
                    clear.append(abs(w.x - rx) - .06 - .36)
            leg = Q.poser.rest["upperleg01.L"].translation.z - Q.poser.rest["foot.L"].translation.z
            step = .80 * leg * (Q.W["v"] / 1.25) ** .45
            for sd, o in (("L", 0), ("R", .5)):
                u = (Q.W["ph"] + (f - 1) / FPS / (2 * step / Q.W["v"]) + o) % 1 / .62
                pb, B = Q.arm.pose.bones["foot." + sd], Q.poser.rest["foot." + sd]
                A, T = B.translation, Q.poser.rest["toe2-1." + sd].translation
                pt = "heel" if u < .18 else "ball" if u < 1 else None
                loc_ = Vector((A.x, A.y + .045, 0)) if pt == "heel" else Vector((A.x, T.y + .012, 0))
                w = M @ (pb.matrix @ B.inverted() @ loc_)
                key = (i, sd)
                if pt and prev.get(key, (None,))[0] == pt:
                    slip.append((w - prev[key][1]).length * 1000)
                    zmin.append((w.z - Q.drop) * 1000)
                prev[key] = (pt, w.copy())
        for i in range(len(W)):
            for j in range(i):
                if abs(pos[i].x - pos[j].x) < .5:
                    gap.append(abs(pos[i].y - pos[j].y))
    print(f"CHECK foot slip per frame: mean {np.mean(slip):.2f} mm, max {np.max(slip):.2f} mm ({len(slip)} samples)")
    print(f"CHECK planted height error: max {np.max(np.abs(zmin)):.2f} mm")
    print(f"CHECK clearance to scooter: min {min(clear) * 100:.1f} cm | to stall tables: min {min(side) * 100:.1f} cm | between walkers: min {min(gap):.2f} m", flush=True)


# ------------------------------------------------------------------ חתול רציף + Hair Curves
def tri_atlas(me):
    """UV ייחודי לכל משולש, כדי שכל שערה תדע מאיזו נקודה בעור היא צומחת."""
    n = len(me.polygons)
    g = math.ceil(math.sqrt(n))
    i = np.arange(n)
    o = np.stack([i % g, i // g], 1)[:, None] + np.array([(.1, .1), (.9, .1), (.1, .9)])[None]
    uv = me.uv_layers.new(name="hair_uv")
    uv.data.foreach_set("uv", (o / g).astype(np.float32).ravel())
    return (o / g)


def hair_deform_group():
    if "hair_on_skin" in bpy.data.node_groups:
        return bpy.data.node_groups["hair_on_skin"]
    ng = bpy.data.node_groups.new("hair_on_skin", "GeometryNodeTree")
    ng.interface.new_socket("Geometry", in_out="INPUT", socket_type="NodeSocketGeometry")
    ng.interface.new_socket("Geometry", in_out="OUTPUT", socket_type="NodeSocketGeometry")
    a, d, b = (ng.nodes.new(t) for t in ("NodeGroupInput", "GeometryNodeDeformCurvesOnSurface", "NodeGroupOutput"))
    ng.links.new(a.outputs[0], d.inputs[0])
    ng.links.new(d.outputs[0], b.inputs[0])
    return ng


def hair_material(name, rough=.35, rand_col=.12):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    h, out, at = (nt.nodes.new(t) for t in ("ShaderNodeBsdfHairPrincipled", "ShaderNodeOutputMaterial", "ShaderNodeAttribute"))
    at.attribute_name = "hcol"
    h.model, h.parametrization = "CHIANG", "COLOR"
    h.inputs["Roughness"].default_value, h.inputs["Radial Roughness"].default_value = rough, .45
    h.inputs["Random Roughness"].default_value = .15
    nt.links.new(at.outputs["Color"], h.inputs["Color"])
    nt.links.new(h.outputs[0], out.inputs[0])
    return m


def hair_curves(name, surf, uvname, pts, uv, radius, col, material):
    """pts: (n, k, 3) במרחב האובייקט, במטרים. radius: רדיוס בשורש לכל שערה."""
    n, k, _ = pts.shape
    hc = bpy.data.hair_curves.new(name)
    hc.add_curves([k] * n)
    hc.attributes["position"].data.foreach_set("vector", pts.astype(np.float32).ravel())
    A = lambda nm, ty, dom: hc.attributes.get(nm) or hc.attributes.new(nm, ty, dom)
    taper = np.linspace(1, .15, k)[None]
    A("radius", "FLOAT", "POINT").data.foreach_set("value", (np.broadcast_to(radius, n)[:, None] * taper).astype(np.float32).ravel())
    A("surface_uv_coordinate", "FLOAT2", "CURVE").data.foreach_set("vector", uv.astype(np.float32).ravel())
    A("hcol", "FLOAT_COLOR", "CURVE").data.foreach_set("color", np.c_[np.clip(col, 0, 1), np.ones(n)].astype(np.float32).ravel())
    hc.materials.append(material)
    hc.surface, hc.surface_uv_map = surf, uvname
    surf.add_rest_position_attribute = True
    o = link(name, hc, surf.parent)
    o.matrix_local = surf.matrix_local
    o.modifiers.new("deform", "NODES").node_group = hair_deform_group()
    return o


CAT_YAW = math.radians(-40)
_w = lambda x, y, z: (x * math.cos(-CAT_YAW) - y * math.sin(-CAT_YAW), x * math.sin(-CAT_YAW) + y * math.cos(-CAT_YAW), z)
TAIL = [(0, -10, 4.2), _w(-9.5, -15, 2.1), _w(-9.5, -21, 2.0), _w(-9, -25.6, -.8), _w(-8.6, -26.6, -7), _w(-9.4, -26.8, -14.5), _w(-7.2, -27.6, -21)]
CAT_BONES = [("neck1", (0, 1, 20), (0, 4.5, 25)), ("neck2", (0, 4.5, 25), (0, 6, 28)), ("chead", (0, 6, 28), (0, 6, 35))]
ORANGE, DARK, CREAMC = (np.array(srgb(h)[:3]) for h in ("c4681f", "6e2a0a", "f2dfc2"))


def build_cat_real(rig, fur=True):
    s = SDF((-15, -30, -26), (22, 17, 42), .28)
    E, C = s.ell, s.cap
    s.add(E((0, -4, 7), (8.0, 8.8, 7.4)))
    s.add(C((0, -4, 10), (0, 3.5, 20), 7.0, 5.2), 3)
    s.add(E((0, 4.8, 17), (4.8, 4.4, 6.5)), 2.5)
    s.add(C((0, 3.5, 21), (0, 6, 28), 4.6, 3.9), 2.5)
    for g in (-1, 1):
        s.add(C((g * 2.9, 5.6, 14), (g * 2.7, 7.4, 2.4), 2.3, 1.5), 1.6)
        s.add(E((g * 2.7, 8.7, 1.5), (1.75, 2.6, 1.5)), 1)
        s.add(E((g * 6.6, -1.6, 6.2), (3.1, 6.6, 5.8)), 1.6)
        s.add(E((g * 6.5, 5.0, 1.5), (1.7, 3.6, 1.5)), 1.2)
    for a, b, r in zip(TAIL, TAIL[1:], np.linspace(1.75, 1.25, 6)):
        s.add(C(a, b, r, r - .08), 1.2)
    # ראש
    s.add(E((0, 6.6, 31.2), (5.0, 5.0, 4.5)), 1.5)
    s.add(C((0, 9.5, 32.6), (0, 11.9, 30.5), 1.6, .85), 1.6)
    for g in (-1, 1):
        s.add(E((g * 2.7, 8.2, 29.7), (2.5, 2.7, 2.2)), 1.2)
        s.sub(E((g * 2.2, 11.6, 31.9), (1.15, 1.2, 1.0)), .7)
    for g in (-1, 1):
        s.add(E((g * .95, 11.4, 29.2), (1.35, 1.35, 1.1)), .7)
        R = np.array(Matrix.Rotation(g * .28, 3, "Y") @ Matrix.Rotation(-g * .35, 3, "Z"))
        ear = np.maximum(E((g * 3.35, 6.3, 34.0), (2.35, 1.05, 5.6), R), 33 - s.p[2])
        s.add(ear, .9)
        s.sub(E((g * 3.45, 7.35, 35.2), (1.45, .95, 3.1), R), .3)
    s.add(E((0, 10.8, 28.2), (1.1, 1.2, .8)), .6)
    root = empty("cat", (.04, -.60, 1.247), rig)
    root.rotation_euler.z = CAT_YAW
    o, v = s.mesh("cat_body", root)
    o.modifiers.clear()
    me = o.data
    # החלקה קלה בנתונים עצמם, כדי שהשערות יישבו בדיוק על המשטח
    ed = np.empty(len(me.edges) * 2, np.int32); me.edges.foreach_get("vertices", ed); ed = ed.reshape(-1, 2)
    for _ in range(4):
        acc, cnt = np.zeros_like(v), np.zeros(len(v))
        for a, b in ((0, 1), (1, 0)):
            np.add.at(acc, ed[:, a], v[ed[:, b]]); np.add.at(cnt, ed[:, a], 1)
        v = .5 * v + .5 * acc / np.maximum(cnt, 1)[:, None]
    me.vertices.foreach_set("co", (v * .01).astype(np.float32).ravel()); me.update()
    m = np.abs(v) * (1, 0, 0) + v * (0, 1, 1)

    # מיקום לאורך הזנב
    T = np.array(TAIL, float)
    seg = np.linalg.norm(np.diff(T, axis=0), axis=1)
    cum, best, along, tdir = np.r_[0, np.cumsum(seg)], np.full(len(v), 1e9), np.zeros(len(v)), np.zeros_like(v)
    for i in range(6):
        ab = T[i + 1] - T[i]
        t = np.clip(((v - T[i]) @ ab) / (ab @ ab), 0, 1)
        d = np.linalg.norm(v - T[i] - t[:, None] * ab, axis=1)
        k = d < best
        best[k], along[k], tdir[k] = d[k], (cum[i] + t * seg[i])[k], ab / seg[i]
    is_tail = smoothstep(2.0, 5.0, along) * (best < 2.6)

    # צבע: פסים כהים, בטן, חזה, פה וכפות בהירים
    hd = smoothstep(26, 28.5, v[:, 2])
    wob = .9 * np.sin(m[:, 0] * .7 + v[:, 2] * .25)
    body = np.sin((v[:, 2] * .80 - v[:, 1] * .75 + m[:, 0] * .30 + wob) * 2.25)
    brk = .5 + .5 * np.sin(v[:, 2] * .9 + v[:, 1] * 1.3 + v[:, 0] * .8)      # פסים שבורים
    st = smoothstep(.05 + .45 * brk, .55 + .45 * brk, body) * (1 - hd) * (1 - is_tail)
    st = np.maximum(st, smoothstep(0, .5, np.sin(along * 1.25)) * is_tail)
    mark = smoothstep(.2, .7, np.cos(v[:, 0] * 2.6)) * smoothstep(32.6, 33.6, v[:, 2])
    cheek = smoothstep(.3, .75, np.sin((v[:, 2] + m[:, 0] * .4) * 2.3)) * smoothstep(3.0, 4.2, m[:, 0]) * (v[:, 2] < 32)
    st = np.maximum(st, hd * np.maximum(mark, cheek))
    light = smoothstep(3.0, 6.0, v[:, 1]) * smoothstep(4.6, 2.6, m[:, 0]) * smoothstep(28, 25, v[:, 2]) * smoothstep(7, 11, v[:, 2])
    light = np.maximum(light, smoothstep(3.4, 2.2, v[:, 2]) * (v[:, 1] > 3) * (is_tail < .1))
    light = np.maximum(light, blob(m, (1, 12, 28.9), (2.2, 2.6, 1.6)) * 1.5)
    light = np.maximum(light, 1.2 * blob(m, (2.2, 11.4, 31.9), (1.7, 1.6, 1.4)) * .7)
    light = np.maximum(light, smoothstep(cum[-1] - 4, cum[-1] - 2, along) * is_tail)
    light = np.clip(light, 0, 1)[:, None]
    col = ORANGE * (1 - st[:, None] * .85) + DARK * st[:, None] * .85
    col = col * (1 - light) + CREAMC * light
    nose = blob(v, (0, 12.9, 30.2), (.75, .8, .55)) > .45
    inear = blob(m, (3.6, 7.3, 35.4), (1.5, 1.0, 2.8)) > .5
    col[nose], col[inear] = srgb("c9716b")[:3], srgb("d79a86")[:3]
    ca = me.attributes.new("hcol", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", np.c_[col, np.ones(len(v))].astype(np.float32).ravel())
    mt = bpy.data.materials.new("cat_skin"); mt.use_nodes = True
    at = mt.node_tree.nodes.new("ShaderNodeAttribute"); at.attribute_name = "hcol"
    bs = mt.node_tree.nodes["Principled BSDF"]
    mt.node_tree.links.new(at.outputs["Color"], bs.inputs["Base Color"]); bs.inputs["Roughness"].default_value = .7
    me.materials.append(mt)

    # שלד: צוואר, ראש וזנב. משקלים לפי מיקום
    ad = bpy.data.armatures.new("cat_rig")
    arm = link("cat_rig", ad, root)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    prev = base = ad.edit_bones.new("base")
    base.head, base.tail = (0, 0, 0), (0, 0, .1)
    for chain in (CAT_BONES, [(f"tail{i}", TAIL[i], TAIL[i + 1]) for i in range(6)]):
        prev = base
        for n, a, b in chain:
            e = ad.edit_bones.new(n)
            e.head, e.tail, e.parent = Vector(a) * .01, Vector(b) * .01, prev
            prev = e
    bpy.ops.object.mode_set(mode="OBJECT")
    z = v[:, 2] - .35 * (v[:, 1] - 3)
    up = [smoothstep(19, 23, z), smoothstep(22.5, 25.5, z), smoothstep(25, 28, z)]
    up = [u * (1 - is_tail) for u in up]
    W = {"neck1": up[0] - up[1], "neck2": up[1] - up[2], "chead": up[2]}
    tl = [smoothstep(cum[i] - 1.5 + (2.5 if i == 0 else 0), cum[i] + 1.5 + (2.5 if i == 0 else 0), along) * (is_tail > 0) for i in range(6)] + [np.zeros(len(v))]
    for i in range(6):
        W[f"tail{i}"] = tl[i] - tl[i + 1]
    W["base"] = 1 - sum(W.values())
    for n, w in W.items():
        vg = o.vertex_groups.new(name=n)
        for q in np.unique(np.round(w[w > .01], 2)):
            vg.add(np.nonzero(np.round(w, 2) == q)[0].tolist(), float(q), "REPLACE")
    o.modifiers.new("arm", "ARMATURE").object = arm

    # עיניים
    for g in (-1, 1):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, radius=.0118)
        e = bpy.context.object
        e.name = "cat_eye"
        e.data.shade_smooth()
        e.data.materials.append(cat_eye_material())
        e.parent, e.parent_type, e.parent_bone = arm, "BONE", "chead"
        bpy.context.view_layer.update()
        e.matrix_world = root.matrix_world @ Matrix.Translation((g * .0212, .1030, .3190)) @ Matrix.Rotation(-g * .30, 4, "Z") @ Matrix.Rotation(.05, 4, "X")
    if fur:
        cat_fur(o, v, m, col, tdir, is_tail, hd, nose, inear)
    for b in arm.pose.bones:
        b.rotation_mode = "XYZ"
    return root, arm


def cat_eye_material():
    if "cat_eye" in bpy.data.materials:
        return bpy.data.materials["cat_eye"]
    m = bpy.data.materials.new("cat_eye"); m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    b = N["Principled BSDF"]
    tc, mp, gr, rp = (N.new("ShaderNode" + t) for t in ("TexCoord", "Mapping", "VectorMath", "ValToRGB"))
    mp.inputs["Scale"].default_value = (240, 0, 85)          # אישון אנכי
    gr.operation = "LENGTH"
    L.new(tc.outputs["Object"], mp.inputs[0]); L.new(mp.outputs[0], gr.inputs[0]); L.new(gr.outputs["Value"], rp.inputs[0])
    e = rp.color_ramp.elements
    e[0].position, e[0].color = .60, srgb("050505")
    e[1].position, e[1].color = .68, srgb("a9c23a")
    L.new(rp.outputs[0], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value, b.inputs["Coat Weight"].default_value, b.inputs["Coat Roughness"].default_value = .15, 1, .02
    return m


def surface_samples(me, v, n, rg, weight=None):
    """נקודות אקראיות על המשטח לפי שטח: מיקום, נורמל, UV, ומשקולות לאינטרפולציה."""
    tri = np.empty(len(me.polygons) * 3, np.int32)
    me.polygons.foreach_get("vertices", tri)
    tri = tri.reshape(-1, 3)
    a, b, c = v[tri[:, 0]], v[tri[:, 1]], v[tri[:, 2]]
    cr = np.cross(b - a, c - a)
    p = np.linalg.norm(cr, axis=1)
    if weight is not None:
        p = p * weight[tri].mean(1)
    f = rg.choice(len(tri), n, p=p / p.sum())
    r = np.sqrt(rg.random(n)); q = rg.random(n)
    bc = np.stack([1 - r, r * (1 - q), r * q], 1)
    I = lambda arr: (arr[tri[f]] * bc.reshape(n, 3, *[1] * (arr.ndim - 1))).sum(1)
    vn = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("normal", vn)
    nr = I(vn.reshape(-1, 3)); nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-9
    return I, f, bc, nr


def unit(a):
    return a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-9)


def cat_fur(o, v, m, col, tdir, is_tail, hd, nose, inear):
    rg = np.random.default_rng(SEED)
    atlas = tri_atlas(o.data)
    eye = np.linalg.norm(m - (2.12, 10.4, 31.9), axis=1) < 1.30
    bald = np.where(nose | eye, 0, np.where(inear, .12, 1.0))
    # כיוון הפרווה: מהאף לאחור, לאורך הגב והרגליים למטה, ולאורך הזנב לקצה
    fl_head = unit(v - np.array((0, 14.5, 30.0)))
    fl_body = np.tile((0, -.35, -1.0), (len(v), 1))
    fl = fl_head * hd[:, None] + fl_body * (1 - hd[:, None])
    fl = unit(fl * (1 - is_tail[:, None]) + tdir * is_tail[:, None])
    ln = 1.35 * (1 - hd) + .62 * hd
    ln = np.where(is_tail > .5, 1.6, ln)
    ln = np.where((v[:, 2] < 6) & (v[:, 1] > 3) & (is_tail < .1), .6, ln)
    ln = np.where(v[:, 2] > 34, .40, ln)
    ln = ln * np.where(np.linalg.norm(m - (0, 12, 29.5), axis=1) < 2.4, .45, 1)
    ln = ln + .7 * blob(v, (0, 8.5, 19), (4, 4, 6))
    n = FUR_COUNT
    I, f, bc, nr = surface_samples(o.data, v, n, rg, bald)
    p, d, L = I(v), I(fl), I(ln) * rg.uniform(.72, 1.18, n)
    d = d - (d * nr).sum(1, keepdims=True) * nr
    d = unit(d + rg.normal(0, .16, (n, 3)))
    t = np.linspace(0, 1, 5)[None, :, None]
    pts = p[:, None] + L[:, None, None] * (nr[:, None] * (.52 * t - .22 * t ** 2) + d[:, None] * (.85 * t ** 1.35))
    c = I(col) * rg.uniform(.80, 1.18, (n, 1)) * (1 + rg.normal(0, .03, (n, 3)))
    uv = (atlas[f] * bc[:, :, None]).sum(1)
    hair_curves("fur", o, "hair_uv", pts * .01, uv, .000075, c, hair_material("fur"))
    # שפם
    k = np.nonzero((np.abs(m[:, 0] - 1.75) < .55) & (v[:, 1] > 11.4) & (np.abs(v[:, 2] - 29.2) < .6))[0]
    tri = np.empty(len(o.data.polygons) * 3, np.int32); o.data.polygons.foreach_get("vertices", tri); tri = tri.reshape(-1, 3)
    P, U = [], []
    for g in (-1, 1):
        kk = k[np.sign(v[k, 0]) == g]
        for j in rg.choice(kk, 11):
            fi = np.nonzero((tri == j).any(1))[0][0]
            ro = v[tri[fi]].mean(0)
            dr = unit(np.array((g * 1.0, .18 + rg.normal() * .12, rg.uniform(-.28, .30))))
            l = rg.uniform(4.2, 6.6)
            P.append([ro + dr * l * q + np.array((0, -.9, -.7)) * q * q for q in np.linspace(0, 1, 8)])
            U.append(atlas[fi].mean(0))
    hair_curves("whiskers", o, "hair_uv", np.array(P) * .01, np.array(U), .00016, np.full((len(P), 3), .92), hair_material("whisker", .25))


# ------------------------------------------------------------------ אור ומצלמה
def bulb_material():
    """נורה חמה, שמסומנת גם ב-AOV כדי שהזוהר יחול רק עליה."""
    m = bpy.data.materials.new("bulb"); m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    b = N["Principled BSDF"]
    b.inputs["Emission Color"].default_value = (1, .56, .20, 1)
    b.inputs["Emission Strength"].default_value = 45
    a = N.new("ShaderNodeOutputAOV"); a.aov_name = "bulbs"
    a.inputs["Color"].default_value = (1, .56, .20, 1)
    return m


def build_gi():
    sc = bpy.context.scene
    w = bpy.data.worlds.new("sky"); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs[0].default_value, bg.inputs[1].default_value = (.50, .68, 1, 1), 2.2
    sun = link("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle, sun.data.color = 14, .009, (1, .74, .45)
    sun.rotation_euler = Vector(SUN_DIR).to_track_quat("-Z", "Y").to_euler()
    # שרשראות נורות מצד לצד
    bm, wire = bulb_material(), []
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=.034)
    src = bpy.context.object; src.data.materials.append(bm); src.data.shade_smooth()
    me = src.data; bpy.data.objects.remove(src)
    y, side = Y0 + 1, 1
    while y < Y1 - 3:
        a, c = np.array((side * 3.35, y, 3.75)), np.array((-side * 3.35, y + 2.6, 3.75))
        q = lambda t: a + (c - a) * t - np.array((0, 0, .55 * 4 * t * (1 - t)))
        wire.append([q(t) * 100 for t in np.linspace(0, 1, 25)])
        for t in np.linspace(.06, .94, 9):
            o = link("bulb", me); o.location = q(t) - np.array((0, 0, .05))
        y += 2.6; side = -side
    tubes("wires", wire, .5, mat(BLACK), None)
    # אבק: נפח דליל + גרגרים
    v = bpy.data.materials.new("dust"); v.use_nodes = True
    N, L = v.node_tree.nodes, v.node_tree.links
    N.remove(N["Principled BSDF"])
    vs = N.new("ShaderNodeVolumeScatter")
    vs.inputs["Color"].default_value, vs.inputs["Density"].default_value = (1, .93, .82, 1), .008
    vs.inputs["Anisotropy"].default_value = .45
    L.new(vs.outputs[0], N["Material Output"].inputs["Volume"])
    d = box("dust_air", (0, (Y0 + Y1) / 2, 2.5), (WALL_X * 2 - .02, Y1 - Y0, 5), v)
    d.visible_shadow = False
    b, m = Batch(), mat("fff1d8")
    for _ in range(2600):
        z = rnd.uniform(.0012, .0032)
        b.add((rnd.uniform(-1.6, 1.8), rnd.uniform(-3, 22), rnd.uniform(.2, 3.6)), (z, z, z), m, (rnd.random() * 3, "Y"))
    b.build("dust_motes")
    glow_compositor()


def glow_compositor():
    """זוהר עדין שנוסף אחרי הרינדור: רק מהנורות (AOV) ומאור השמש שבפתחים (Environment)."""
    sc = bpy.context.scene
    vl = sc.view_layers[0]
    vl.use_pass_environment = True
    vl.aovs.add().name = "bulbs"
    g = bpy.data.node_groups.new("glow", "CompositorNodeTree")
    g.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    sc.compositing_node_group = g
    sc.render.use_compositing, sc.render.compositor_device = True, "CPU"
    N, L = g.nodes, g.links
    rl, out = N.new("CompositorNodeRLayers"), N.new("NodeGroupOutput")
    img = rl.outputs["Image"]
    for src, size, gain, tint in (("bulbs", .30, 5.0, (1, .75, .5, 1)), ("Environment", .55, .16, (1, .78, .5, 1))):
        gl = N.new("CompositorNodeGlare")
        gl.inputs["Type"].default_value = "Bloom"
        gl.inputs["Threshold"].default_value = 0
        gl.inputs["Size"].default_value = size
        gl.inputs["Strength"].default_value = 1
        L.new(rl.outputs[src], gl.inputs["Image"])
        mx = N.new("ShaderNodeMix"); mx.data_type, mx.blend_type = "RGBA", "MULTIPLY"
        mx.inputs[0].default_value = 1
        mx.inputs[7].default_value = tuple(c * gain for c in tint[:3]) + (1,)
        L.new(gl.outputs["Glare"], mx.inputs[6])
        ad = N.new("ShaderNodeMix"); ad.data_type, ad.blend_type = "RGBA", "ADD"
        ad.inputs[0].default_value = 1
        L.new(img, ad.inputs[6]); L.new(mx.outputs[2], ad.inputs[7])
        img = ad.outputs[2]
    L.new(img, out.inputs[0])


def build_light():
    if on("gi"):
        return build_gi()
    sc = bpy.context.scene
    w = bpy.data.worlds.new("sky")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs[0].default_value, bg.inputs[1].default_value = (.62, .78, 1, 1), 1.5
    sun = link("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle, sun.data.color = 5.5, .012, (1, .93, .80)
    sun.rotation_euler = Vector((.22, -.42, -1)).to_track_quat("-Z", "Y").to_euler()
    # אור שמיים רך שנכנס דרך פתח הגג
    a = link("skylight", bpy.data.lights.new("skylight", "AREA"))
    a.data.shape, a.data.size, a.data.size_y = "RECTANGLE", 1.6, Y1 - Y0
    a.data.energy, a.data.color = 1500, (.92, .96, 1)
    a.location = (0, (Y0 + Y1) / 2, WALL_H - .1)
    a.visible_camera = False
    return sun


def look_at(cam, target):
    c = cam.constraints.new("TRACK_TO")
    c.target, c.track_axis, c.up_axis = target, "TRACK_NEGATIVE_Z", "UP_Y"


def new_cam(name, lens):
    cam = link(name, bpy.data.cameras.new(name))
    cam.data.sensor_fit, cam.data.sensor_height, cam.data.lens = "VERTICAL", 36, lens
    cam.data.clip_start = .02
    t = empty(name + "_target")
    look_at(cam, t)
    return cam, t


def area(name, loc, aim, size, energy, col):
    a = link(name, bpy.data.lights.new(name, "AREA"))
    a.data.size, a.data.energy, a.data.color = size, energy, col
    a.location = loc
    a.rotation_euler = (Vector(aim) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    a.visible_camera = False


# ------------------------------------------------------------------ הרכבה ורינדור
def setup_render(percent, samples):
    sc = bpy.context.scene
    r = sc.render
    r.engine = "CYCLES"
    sc.cycles.device, sc.cycles.samples = "CPU", samples
    sc.cycles.use_adaptive_sampling, sc.cycles.adaptive_threshold = True, .02
    sc.cycles.use_denoising, sc.cycles.denoiser = True, "OPENIMAGEDENOISE"
    sc.cycles.max_bounces, sc.cycles.diffuse_bounces = (12, 6) if on("gi") else (8, 4)
    sc.cycles.sample_clamp_indirect = 6
    sc.cycles.dicing_rate, sc.cycles.offscreen_dicing_scale = 1.0, 8
    r.resolution_x, r.resolution_y, r.resolution_percentage = *RES, percent
    r.fps, r.use_persistent_data = FPS, True
    r.image_settings.file_format = "PNG"
    sc.frame_start, sc.frame_end = 1, N_FRAMES
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Medium High Contrast"
    sc.view_settings.exposure = .45 if on("gi") else 0


def build_portrait(shot):
    """תקריב סטודיו של הרוכב, בלי השוק. skin: אור אחורי חזק שעובר דרך האוזן והאצבעות."""
    rig = empty("rig")
    P = build_rider_real(rig)
    P.hand_up = shot == "skin"
    pose_rider(P, 0)
    hz = P.poser.at("eye.L").z
    box("backdrop", (0, -3, 1.6), (9, .1, 7), mat("9a917c"))
    for i in range(22):
        box("fruit", (rnd.uniform(-2.2, 1.0), -2.7, rnd.uniform(.8, 2.4)), (.22, .1, .22), mat(rnd.choice(FRUIT)))
    w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.62, .76, 1, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = .20
    k = shot == "skin"
    area("key", (1.0, 1.3, hz + .55), (0, .05, hz), .30, 17 if k else 24, (1, .95, .88))
    area("rim_ear", (.42, -.75, hz + .12), (.07, -.01, hz), .14, 26 if k else 6, (1, .90, .74))
    area("rim_hand", (-.75, -.55, hz + .15), (-.17, .12, hz), .16, 26 if k else 6, (1, .90, .74))
    cam, t = new_cam("cam_" + shot, 78 if k else 120)
    if k:
        cam.location, t.location = (.80, .98, hz + .02), (-.052, .06, hz - .018)
    else:
        cam.location, t.location = (.72, 1.02, hz - .05), (.012, .08, hz - .055)
    return cam


def build(shot):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module="cycles")
    if shot == "wall":
        c = [(0, -2, 0), (0, 2, 0), (0, 2, 3), (0, -2, 3)]
        if on("stone"):
            stone_plane("wall", c, stone_material(*WALL_TEX), (4, 3))
        else:
            box("wall", (-.1, 0, 1.5), (.2, 4, 3), mat("e2d3b0"))
        for i in range(5):           # סרגל: 25 ס"מ בדיוק, פסים של 5
            box("ruler", (.07, .44, 1.405 + .05 * i), (.012, .03, .05), mat("d22b20" if i % 2 == 0 else "f4f4f4"))
        w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True
        w.node_tree.nodes["Background"].inputs[0].default_value = (.6, .75, 1, 1)
        w.node_tree.nodes["Background"].inputs[1].default_value = .18
        sun = link("side_sun", bpy.data.lights.new("side_sun", "SUN"))
        sun.data.energy, sun.data.angle, sun.data.color = 9, .01, (1, .86, .66)
        sun.rotation_euler = Vector((-.30, 1, -.42)).to_track_quat("-Z", "Y").to_euler()
        cam, t = new_cam("cam_wall", 40)
        cam.location, t.location = (2.1, -.35, 1.55), (0, 0, 1.5)
    elif shot in ("skin", "beard"):
        cam = build_portrait(shot)
    elif shot == "cat":
        rig = empty("rig")
        build_scooter(rig)
        build_market()
        build_light()
        if on("hair"):
            _, arm = build_cat_real(rig)
            for n, k in (("neck1", .22), ("neck2", .33), ("chead", .45)):
                arm.pose.bones[n].rotation_euler = (0, math.radians(-62) * k, 0)
        else:
            build_cat(rig)[1].rotation_euler.z = math.radians(-62)
        area("cat_key", (1.6, -1.3, 2.3), (.05, -.6, 1.45), .5, 30, (1, .95, .88))
        cam, t = new_cam("cam_cat", 62)
        cam.location, t.location = (.95, -1.55, 1.66), (.03, -.62, 1.375)
    else:
        build_market()
        rig = empty("rig")
        wheels = build_scooter(rig)
        rider, rhead = (build_rider_real(rig), None) if on("human") else build_rider(rig)
        cat, chead, tail = (*build_cat_real(rig), None) if on("hair") else build_cat(rig)
        build_light()
        cam, target = new_cam("cam", 31)
        animate(rig, wheels, rider, rhead, cat, chead, tail, cam, target)
        if on("crowd"):
            build_crowd()
        bpy.context.scene.render.use_motion_blur = True
        bpy.context.scene.render.motion_blur_shutter = .35
        if shot in ("face", "body"):
            cam, t = new_cam("cam_" + shot, 70 if shot == "face" else 50)
            cam.parent = t.parent = rig
            if shot == "face":
                hz = rider.poser.at("eye.L").z if on("human") else 1.6
                cam.location, t.location = (.42, 1.18, hz + .03), (0, .02, hz - .02)
                area("face_key", (-.8, 1.5, hz + .7), (0, 0, hz), .6, 14, (1, .94, .86))
                bpy.data.objects["face_key"].parent = rig
            else:
                cam.location, t.location = (2.3, 2.1, 1.25), (0, .08, .93)
    bpy.context.scene.camera = cam


def main():
    global STAGE, SSS_LEVEL
    a = argparse.ArgumentParser()
    a.add_argument("--stage", type=int, default=STAGE)
    a.add_argument("--shot", choices=("main", "wall", "cat", "face", "body", "skin", "beard"), default="main")
    a.add_argument("--with", dest="w", default="", help="למשל: --with hair,gi")
    a.add_argument("--without", dest="wo", default="")
    a.add_argument("--name", help="שם לקובצי הפלט")
    a.add_argument("--sss", choices=tuple(SSS), default=SSS_LEVEL)
    a.add_argument("--frames", default="6,36,66")
    a.add_argument("--percent", type=int, default=33)
    a.add_argument("--samples", type=int, default=64)
    a.add_argument("--out", default=os.path.join(HERE, "renders"))
    a.add_argument("--video", action="store_true", help="רינדור כל 72 הפריימים ל-MP4")
    a.add_argument("--check", action="store_true", help="בדיקת הקהל במספרים, בלי רינדור")
    a.add_argument("--blend", help="שמירת הסצנה גם כקובץ .blend")
    o = a.parse_args(sys.argv[1:])
    STAGE, SSS_LEVEL = o.stage, o.sss
    FORCE.update({k: True for k in o.w.split(",") if k}, **{k: False for k in o.wo.split(",") if k})
    os.makedirs(o.out, exist_ok=True)
    build(o.shot)
    setup_render(o.percent, o.samples)
    sc = bpy.context.scene
    if o.check:
        return check_crowd()
    if o.blend:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(o.blend))
    tag = o.name or (f"skin_{SSS_LEVEL}" if o.shot == "skin" else f"stage{STAGE}" + ("" if o.shot == "main" else "_" + o.shot))
    frames = [1] if o.shot in ("wall", "cat", "skin", "beard") else range(1, N_FRAMES + 1) if o.video else [int(x) for x in o.frames.split(",")]
    for f in frames:
        sc.render.filepath = os.path.join(o.out, f"{tag}_{f:04d}.png")
        if o.video and os.path.exists(sc.render.filepath):
            continue                 # ממשיך מהמקום שבו נעצר
        sc.frame_set(f)
        bpy.ops.render.render(write_still=True)
        print("rendered", sc.render.filepath, flush=True)
    if o.video:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(FPS), "-i", os.path.join(o.out, tag + "_%04d.png"),
                        "-c:v", "libx264", "-crf", "17", "-pix_fmt", "yuv420p", os.path.join(o.out, tag + ".mp4")], check=True)


if __name__ == "__main__":
    main()
