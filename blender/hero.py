"""Mossbound Ruins hero: an original lantern keeper, built and rendered with bpy.

v2 (matches the character sheet): face with dotted eyes + smile inside a
pointed hood, torn cloak with folds, brown tunic + belt + chest strap +
satchel, gloves, big round boots, twisted staff with a hooked top and a
double-size lantern. Thigh+shin bones give the run a real kick-up.
Two-tone cel materials, Freestyle dark outlines, orthographic side camera,
transparent film, Cycles on CPU. Raw 512px frames go to <outdir>/raw;
python/sprite_sheets.py makes 96px-tall, 24-colour pixel-art sheets.

Run:  blender --background --python blender/hero.py -- out-blender
  or: python3.11 blender/hero.py out-blender   (bpy pip module, used in CI)
"""
import math
import os
import sys

import bpy

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else (
    sys.argv[1] if len(sys.argv) > 1 else "out-blender")
RAW = os.path.join(OUT, "raw")
os.makedirs(RAW, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# Fixed pack palette (shared with the enemies later). Lit / shadow pairs.
C = {
    "outline": "#221A17", "cloak": "#B85828", "cloak_dark": "#8E3F1C",
    "cloak_lit": "#D97B3F", "skin": "#F4C39A", "skin_dark": "#D19A6E",
    "hair": "#5C3A24", "wood": "#8C5B3C", "wood_dark": "#5F3D28",
    "pants": "#3A3A44", "glow": "#FFDF80", "glow_hot": "#FFF3B0",
    "ember": "#FFA93A", "metal": "#4A3A2E", "white": "#FFFFFF",
}


def rgb(h):
    """sRGB hex -> linear colour: Blender nodes work in linear light."""
    h = h.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return tuple(out)


def toon_mat(name, lit, dark):
    """Two-tone cel: dot(normal, key light dir) -> constant ramp -> emission."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    dot = nt.nodes.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    key = (-0.35, -0.60, 0.72)
    n = math.sqrt(sum(v * v for v in key))
    dot.inputs[1].default_value = tuple(v / n for v in key)
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (*rgb(dark), 1)
    ramp.color_ramp.elements[1].position = 0.45
    ramp.color_ramp.elements[1].color = (*rgb(lit), 1)
    em = nt.nodes.new("ShaderNodeEmission")
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(geo.outputs["Normal"], dot.inputs[0])
    nt.links.new(dot.outputs["Value"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


def glow_mat(name, hexv):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*rgb(hexv), 1)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


M = {
    "cloak": toon_mat("cloak", C["cloak"], C["cloak_dark"]),
    "hood": toon_mat("hood", C["cloak_lit"], C["cloak"]),
    "fold": toon_mat("fold", C["cloak_dark"], C["wood_dark"]),
    "tunic": toon_mat("tunic", C["wood"], C["wood_dark"]),
    "skin": toon_mat("skin", C["skin"], C["skin_dark"]),
    "hair": toon_mat("hair", C["hair"], C["outline"]),
    "wood": toon_mat("wood", C["wood"], C["wood_dark"]),
    "leather": toon_mat("leather", C["wood_dark"], C["outline"]),
    "glove": toon_mat("glove", C["wood_dark"], C["wood"]),
    "pants": toon_mat("pants", C["pants"], C["outline"]),
    "metal": toon_mat("metal", C["metal"], C["outline"]),
    "glow": glow_mat("glow", C["glow_hot"]),
    "ember": glow_mat("ember", C["glow"]),
    "eye": glow_mat("eye", C["outline"]),
    "white": glow_mat("white", C["white"]),
}


def part(kind, name, loc, scale, mat, rot=(0, 0, 0), **kw):
    if kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, location=loc)
    elif kind == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=1, depth=1, location=loc)
    elif kind == "cone":
        bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=1, radius2=0.35,
                                        depth=1, location=loc)
    elif kind == "torus":
        bpy.ops.mesh.primitive_torus_add(major_radius=1, minor_radius=0.26,
                                         major_segments=32, minor_segments=12,
                                         location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    o.rotation_euler = rot
    o.data.materials.append(M[mat])
    bpy.ops.object.shade_smooth()
    return o


PARTS = []


def P(*a, bone, **kw):
    o = part(*a, **kw)
    PARTS.append((o, bone))
    return o


# --- legs: big round boots + cuffs, thigh and shin --------------------------
for s, y, bn in (("f", -0.07, "shin_f"), ("b", 0.07, "shin_b")):
    P("sphere", f"boot_{s}", (0.045, y, 0.065), (0.13, 0.075, 0.065), "wood", bone=bn)
    P("cyl", f"cuff_{s}", (0.0, y, 0.135), (0.062, 0.062, 0.05), "leather", bone=bn)
    P("cyl", f"shin_{s}", (0, y, 0.12), (0.033, 0.033, 0.11), "pants", bone=bn)
    P("cyl", f"thigh_{s}", (0, y, 0.26), (0.038, 0.038, 0.13), "pants",
      bone=f"leg_{s}")
# --- brown tunic, belt + buckle, chest strap, satchel -----------------------
P("sphere", "tunic", (0, 0, 0.43), (0.155, 0.135, 0.20), "tunic", bone="spine")
P("cyl", "belt", (0, 0, 0.345), (0.152, 0.132, 0.035), "leather", bone="spine")
P("sphere", "buckle", (0.15, -0.02, 0.345), (0.02, 0.02, 0.02), "ember", bone="spine")
P("cyl", "strap", (0.03, -0.138, 0.48), (0.016, 0.007, 0.32), "leather",
  rot=(0, math.radians(-20), 0), bone="spine")
P("sphere", "satchel", (0.0, -0.16, 0.31), (0.08, 0.05, 0.065), "wood", bone="spine")
P("sphere", "satchel_flap", (0.0, -0.19, 0.335), (0.075, 0.02, 0.04), "leather",
  bone="spine")
# --- cloak: torn bottom edge + two darker folds, flies back in run ----------
P("cone", "cloak", (-0.07, 0, 0.52), (0.24, 0.205, 0.46), "cloak", bone="cloak")
# cloak cone bottom rim sits at z=0.29; tears overlap it so the hem is one piece
for j, (dx, dy, dz) in enumerate([(-0.27, -0.10, 0.27), (-0.30, 0.0, 0.26),
                                  (-0.27, 0.10, 0.27), (-0.15, -0.17, 0.27),
                                  (-0.15, 0.17, 0.27), (0.02, -0.19, 0.28),
                                  (0.10, -0.12, 0.28)]):
    P("cone", f"tear{j}", (dx, dy, dz), (0.045, 0.04, 0.09),
      "cloak", rot=(0, math.radians(180), 0), bone="cloak")
P("cyl", "fold_f", (-0.16, -0.16, 0.50), (0.022, 0.01, 0.28), "fold",
  rot=(0, math.radians(10), 0), bone="cloak")
P("cyl", "fold_b", (-0.18, 0.15, 0.48), (0.022, 0.01, 0.26), "fold",
  rot=(0, math.radians(12), 0), bone="cloak")
# --- head INSIDE the hood: smooth opening (no rim bumps), face yawed 35 deg
# toward the viewer so BOTH big eyes read from the side camera. --------------
P("sphere", "hood", (-0.02, 0.09, 0.82), (0.19, 0.16, 0.17), "hood", bone="head")
P("cone", "hoodtip", (-0.17, 0, 0.93), (0.075, 0.07, 0.17), "hood",
  rot=(0, math.radians(-115), 0), bone="head")
# the hood opening: a round rim facing the camera, the face sits INSIDE it
P("torus", "hoodrim", (0.075, -0.07, 0.80), (0.105, 0.105, 0.105), "cloak",
  rot=(math.pi / 2, 0, 0), bone="head")
P("sphere", "face", (0.075, -0.04, 0.80), (0.10, 0.07, 0.105), "skin", bone="head")
P("sphere", "fringe", (0.075, -0.075, 0.892), (0.105, 0.05, 0.042), "hair",
  rot=(0, math.radians(-8), 0), bone="head")
EYES = []
# face toward the viewer: two big eyes side by side, both fully visible.
for s, (ex, ey) in (("f", (0.04, -0.095)), ("b", (0.11, -0.095))):
    EYES.append(P("sphere", f"eye_{s}", (ex, ey, 0.81),
                  (0.036, 0.030, 0.040), "eye", bone="head"))
    # highlight sits INSIDE the eye silhouette (x,z) but fully in FRONT of
    # it along the camera axis (-Y), so the whole white disc is visible.
    dot = P("sphere", f"eyedot_{s}", (ex + 0.005, ey - 0.036, 0.822),
            (0.021, 0.021, 0.021), "white", bone="head")
    EYES.append(dot)
# Blink lid bars: wider than the eye discs, in front along -Y. Hidden on open
# frames; on the blink frame they show while the white dots hide, so the
# closed lid ADDS dark pixels instead of removing them.
LIDS = []
for s, (ex, ey) in (("f", (0.04, -0.095)), ("b", (0.11, -0.095))):
    lid = P("sphere", f"lid_{s}", (ex + 0.01, ey - 0.045, 0.81),
            (0.062, 0.02, 0.018), "eye", bone="head")
    lid.hide_render = True
    LIDS.append(lid)
P("sphere", "smile", (0.075, -0.105, 0.748), (0.030, 0.012, 0.009), "eye",
  bone="head")
# --- arms + gloves -----------------------------------------------------------
# Staff arm is the FAR arm (y +0.13): shaft and lantern pass behind the face.
P("sphere", "sleeve_f", (0.14, 0.13, 0.51), (0.12, 0.045, 0.048), "cloak", bone="arm_f")
P("sphere", "glove_f", (0.27, 0.13, 0.49), (0.052, 0.052, 0.052), "glove", bone="arm_f")
P("sphere", "sleeve_b", (-0.03, -0.13, 0.44), (0.05, 0.045, 0.12), "cloak", bone="arm_b")
P("sphere", "glove_b", (-0.03, -0.13, 0.315), (0.048, 0.048, 0.048), "glove", bone="arm_b")
# --- twisted staff, hooked top, double-size lantern -------------------------
for j, z in enumerate([0.18, 0.35, 0.57, 0.79, 1.01, 1.23, 1.41]):
    dx = 0.016 * math.sin(j * 1.4)
    tilt = 7 * math.cos(j * 1.4)
    P("cyl", f"shaft{j}", (0.30 + dx, 0.13, z), (0.026, 0.026, 0.24), "wood",
      rot=(0, math.radians(tilt), 0), bone="staff")
P("sphere", "knot0", (0.316, 0.13, 0.46), (0.034, 0.03, 0.03), "wood", bone="staff")
P("sphere", "knot1", (0.284, 0.13, 0.90), (0.034, 0.03, 0.03), "wood", bone="staff")
P("cyl", "hook0", (0.345, 0.13, 1.53), (0.02, 0.02, 0.14), "wood",
  rot=(0, math.radians(55), 0), bone="staff")
P("cyl", "hook1", (0.42, 0.13, 1.565), (0.018, 0.018, 0.10), "wood",
  rot=(0, math.radians(105), 0), bone="staff")
P("cyl", "hook2", (0.465, 0.13, 1.52), (0.015, 0.015, 0.09), "wood",
  rot=(0, math.radians(160), 0), bone="staff")
P("cyl", "link", (0.465, 0.13, 1.45), (0.009, 0.009, 0.06), "metal", bone="lantern")
P("cone", "lantop", (0.465, 0.13, 1.395), (0.085, 0.085, 0.055), "metal", bone="lantern")
P("sphere", "lanfinial", (0.465, 0.13, 1.43), (0.02, 0.02, 0.02), "metal", bone="lantern")
for j, (dx, dy) in enumerate([(-0.075, -0.075), (0.075, -0.075),
                              (-0.075, 0.075), (0.075, 0.075)]):
    P("cyl", f"lanpost{j}", (0.465 + dx, 0.13 + dy, 1.29),
      (0.012, 0.012, 0.17), "metal", bone="lantern")
P("sphere", "lanflame", (0.465, 0.13, 1.29), (0.075, 0.075, 0.085), "glow", bone="lantern")
P("sphere", "lancore", (0.465, 0.13, 1.29), (0.04, 0.04, 0.05), "ember", bone="lantern")
P("sphere", "lanbase", (0.465, 0.13, 1.185), (0.08, 0.08, 0.03), "metal", bone="lantern")

# --- skeleton: root/spine/head/cloak, thighs + shins, arms, staff, lantern --
bpy.ops.object.armature_add(location=(0, 0, 0))
arm = bpy.context.object
arm.name = "hero_rig"
bpy.ops.object.mode_set(mode="EDIT")
eb = arm.data.edit_bones
eb.remove(eb[0])


def bone(name, head, tail, parent=None):
    b = eb.new(name)
    b.head, b.tail = head, tail
    if parent:
        b.parent = eb[parent]
        b.use_connect = False
    return b


bone("root", (0, 0, 0), (0, 0, 1))
bone("spine", (0, 0, 0.30), (0, 0, 0.55), "root")
bone("head", (0, 0, 0.62), (0, 0, 0.95), "spine")
bone("cloak", (0, 0, 0.60), (-0.15, 0, 0.25), "spine")
for s, y in (("f", -0.07), ("b", 0.07)):
    bone(f"leg_{s}", (0, y, 0.33), (0, y, 0.19), "root")
    bone(f"shin_{s}", (0, y, 0.19), (0, y, 0.03), f"leg_{s}")
bone("arm_f", (0.03, 0.13, 0.53), (0.27, 0.13, 0.49), "spine")
bone("arm_b", (-0.03, -0.13, 0.53), (-0.03, -0.13, 0.32), "spine")
bone("staff", (0.30, 0.13, 0.05), (0.30, 0.13, 1.50), "arm_f")
bone("lantern", (0.465, 0.13, 1.47), (0.465, 0.13, 1.19), "staff")
bpy.ops.object.mode_set(mode="OBJECT")

# Bone-parent every part, keeping its built world transform.
for o, bn in PARTS:
    mw = o.matrix_world.copy()
    o.parent = arm
    o.parent_type = "BONE"
    o.parent_bone = bn
    o.matrix_world = mw

from mathutils import Matrix  # noqa: E402


def pose(angles, bob=0.0, blink=False, lift=0.0):
    """Rotate each named bone about the WORLD Y axis (side-view swing).
    bob moves the SPINE only (breathing/bounce): the feet stay planted.
    lift raises the whole rig so the contact boot rests on the ground."""
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    arm.pose.bones["root"].location = (0, lift, 0)  # bone-local +Y = world +Z
    arm.pose.bones["spine"].location = (0, bob, 0)
    for name, deg in angles.items():
        B = arm.data.bones[name].matrix_local.to_3x3()
        R = Matrix.Rotation(math.radians(deg), 3, "Y")
        arm.pose.bones[name].rotation_quaternion = (B.inverted() @ R @ B).to_quaternion()
    # blink: eye discs stay full size; a bold dark lid bar shows in front of
    # each eye and the white dot hides for this frame only.
    for o in EYES:
        o.hide_render = blink and o.name.startswith("eyedot")
    for o in LIDS:
        o.hide_render = not blink
    if os.environ.get("QA_NO_BLINK"):
        # QA only: render frame 4 with the SAME pose but open eyes, so the
        # blink check can prove the dark-pixel gain comes from the lid,
        # not from head sway (the two renders differ only in the eyes).
        for o in EYES:
            o.hide_render = False
        for o in LIDS:
            o.hide_render = True
    bpy.context.view_layer.update()


def idle_pose(i, n=6):
    t = 2 * math.pi * i / n
    return ({
        "head": 3 * math.sin(t),
        "cloak": 4 * math.sin(t + 0.7),
        "arm_b": 5 * math.sin(t + 0.5),
        "arm_f": -1 + 1 * math.sin(t + 0.2),
        "staff": -2 + 1 * math.sin(t + 0.3),
        "lantern": 10 * math.sin(t + 1.2),
    }, 0.016 * math.sin(t), i == 4, 0.0)  # breath ~1.5px; one blink on frame 4


def run_pose(i, n=8):
    """Long strides, back foot kicked up (shin bends), forward lean."""
    t = 2 * math.pi * i / n
    sf, sb = math.sin(t), math.sin(t + math.pi)
    angles = {
        "leg_f": 40 * sf,
        "leg_b": 40 * sb,
        "shin_f": 55 * max(0.0, sf),   # +angle swings the foot to -X (back):
        "shin_b": 55 * max(0.0, sb),   # shin folds on the REAR swing, kicks up behind
        "arm_b": 35 * sf,                # free arm swings opposite the legs
        "arm_f": -2 + 2 * math.sin(t + 0.2),
        "spine": 14 + 2 * math.sin(2 * t),   # body leans forward
        "head": -10 + 2 * math.sin(2 * t + 0.5),  # head stays level
        "cloak": 30 + 8 * math.sin(t + 0.9),  # cloak flies back
        "lantern": 14 * math.sin(t + 1.3),
    }
    # staff stays upright in the world: cancel the spine lean + arm swing,
    # so its bottom tip never dips below the boots' ground line.
    angles["staff"] = -(angles["spine"] + angles["arm_f"]) - 1 + 2 * math.sin(t + 0.4)
    return angles, 0.025 * abs(math.sin(2 * t)), False, 0.0


def boot_bottom(a):
    """Lowest z of the straight leg's boot (incl. cuff) when the thigh
    swings a radians about the hip (0, y, 0.33)."""
    cz = 0.33 - 0.045 * math.sin(a) - 0.265 * math.cos(a)
    reach = math.hypot(0.13 * math.sin(a), 0.065 * math.cos(a))
    ccz = 0.33 - 0.195 * math.cos(a)  # cuff centre, 0.135 above ground
    creach = math.hypot(0.062 * math.sin(a), 0.05 * math.cos(a))
    return min(cz - reach, ccz - creach)


def run_pose_grounded(i, n=8):
    """Near the contact apex the stride shortens 20%, then the rig is lifted
    so the straight (contact) leg's boot bottom sits exactly on the ground
    line in every frame — no foot sliding through the floor."""
    angles, bob, blink, _ = run_pose(i, n)
    t = 2 * math.pi * i / n
    if abs(math.sin(t)) > 0.9:
        angles["leg_f"] *= 0.8
        angles["leg_b"] *= 0.8
    straight = min(angles["leg_f"], angles["leg_b"])  # folded leg is positive
    b = math.radians(straight)
    # Newton steps: find the contact angle where boot_bottom(a) = 0, then
    # shorten the straight leg to it and lift the rig by any remainder.
    for _ in range(6):
        v = boot_bottom(b)
        d = (boot_bottom(b + 1e-4) - v) / 1e-4
        if abs(d) < 1e-9:
            break
        b -= v / d
    fixed = math.degrees(b)
    if angles["leg_f"] == straight:
        angles["leg_f"] = fixed
    else:
        angles["leg_b"] = fixed
    lift = max(0.0, -boot_bottom(b))
    return angles, bob, blink, lift


# --- camera, outlines, Cycles CPU, transparent film -------------------------
cam_data = bpy.data.cameras.new("cam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = 1.9
cam = bpy.data.objects.new("cam", cam_data)
cam.location = (0.12, -6, 0.75)
cam.rotation_euler = (math.pi / 2, 0, 0)  # look along +Y: side view, +Z up
scene.collection.objects.link(cam)
scene.camera = cam

scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.view_settings.exposure = 0
scene.view_settings.gamma = 1
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 24
scene.cycles.use_denoising = False
scene.render.resolution_x = 512
scene.render.resolution_y = 512
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.use_freestyle = True
vl = bpy.context.view_layer
vl.use_freestyle = True
fs = vl.freestyle_settings
ls = fs.linesets[0] if fs.linesets else fs.linesets.new("outline")
if ls.linestyle is None:  # Blender 5.x starts with no line style attached
    ls.linestyle = bpy.data.linestyles.new("outline")
ls.linestyle.color = rgb(C["outline"])
ls.linestyle.thickness = 5.0  # ~1px after the ~5x downscale to 96px tall
ls.select_silhouette = True
ls.select_border = True
ls.select_crease = False
# The eye highlight is ~10 raw px across; the 5px outline would eat it whole
# (measured: 0 pure-white px survive). Exclude it from the outline lineset.
eye_col = bpy.data.collections.new("eye_highlights")
scene.collection.children.link(eye_col)
for o in EYES:
    if o.name.startswith("eyedot"):
        eye_col.objects.link(o)
ls.select_by_collection = True
ls.collection = eye_col
ls.collection_negation = "EXCLUSIVE"

ANIMS = {"idle": (6, idle_pose), "run": (8, run_pose_grounded)}
for anim, (n, fn) in ANIMS.items():
    for i in range(n):
        angles, bob, blink, lift = fn(i, n)
        pose(angles, bob, blink, lift)
        scene.render.filepath = os.path.join(RAW, f"{anim}_{i:02d}.png")
        bpy.ops.render.render(write_still=True)
        print(f"rendered {anim} frame {i + 1}/{n}", flush=True)

import json  # noqa: E402

with open(os.path.join(OUT, "hero_meta.json"), "w") as f:
    json.dump({"frames": {a: n for a, (n, _) in ANIMS.items()},
               "raw_size": 512, "palette": C}, f, indent=1)
print("HERO RENDER DONE", flush=True)
