"""Mossbound Ruins hero: an original lantern keeper, built and rendered with bpy.

Smooth rounded parts on a simple armature (bone-parented), two-tone cel
materials lit from the upper left (warm key like the ruins scene), Freestyle
dark outlines, orthographic side camera, transparent film, Cycles on CPU.
Raw 512px frames go to <outdir>/raw; python/sprite_sheets.py turns them into
64px-tall, 24-colour pixel-art sheets.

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
    "ember": "#FFA93A", "metal": "#4A3A2E",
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
    "skin": toon_mat("skin", C["skin"], C["skin_dark"]),
    "hair": toon_mat("hair", C["hair"], C["outline"]),
    "wood": toon_mat("wood", C["wood"], C["wood_dark"]),
    "pants": toon_mat("pants", C["pants"], C["outline"]),
    "metal": toon_mat("metal", C["metal"], C["outline"]),
    "glow": glow_mat("glow", C["glow_hot"]),
    "ember": glow_mat("ember", C["glow"]),
    "eye": glow_mat("eye", C["outline"]),
}


def part(kind, name, loc, scale, mat, rot=(0, 0, 0), **kw):
    if kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, location=loc)
    elif kind == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=1, depth=1, location=loc)
    elif kind == "cone":
        bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=1, radius2=0.35,
                                        depth=1, location=loc)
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


# --- body (faces +X, camera looks from -Y) ---------------------------------
P("sphere", "boot_f", (0.03, -0.07, 0.05), (0.10, 0.055, 0.05), "wood", bone="leg_f")
P("sphere", "boot_b", (0.03, 0.07, 0.05), (0.10, 0.055, 0.05), "wood", bone="leg_b")
P("cyl", "leg_f", (0, -0.07, 0.18), (0.035, 0.035, 0.18), "pants", bone="leg_f")
P("cyl", "leg_b", (0, 0.07, 0.18), (0.035, 0.035, 0.18), "pants", bone="leg_b")
P("sphere", "tunic", (0, 0, 0.42), (0.15, 0.13, 0.20), "cloak", bone="spine")
P("cyl", "belt", (0, 0, 0.34), (0.148, 0.128, 0.035), "wood", bone="spine")
P("cone", "cloak", (-0.06, 0, 0.50), (0.23, 0.20, 0.44), "cloak", bone="cloak")
P("sphere", "hood", (-0.04, 0, 0.82), (0.16, 0.15, 0.16), "hood", bone="head")
P("sphere", "face", (0.10, 0, 0.79), (0.11, 0.105, 0.115), "skin", bone="head")
P("sphere", "fringe", (0.09, 0, 0.885), (0.105, 0.10, 0.04), "hair", bone="head")
P("sphere", "eye_f", (0.208, -0.045, 0.80), (0.021, 0.021, 0.026), "eye", bone="head")
P("sphere", "eye_b", (0.208, 0.045, 0.80), (0.021, 0.021, 0.026), "eye", bone="head")
P("sphere", "sleeve_f", (0.14, -0.13, 0.51), (0.12, 0.042, 0.045), "cloak", bone="arm_f")
P("sphere", "hand_f", (0.27, -0.13, 0.49), (0.045, 0.045, 0.045), "skin", bone="arm_f")
P("sphere", "sleeve_b", (-0.03, 0.13, 0.44), (0.05, 0.042, 0.12), "cloak", bone="arm_b")
P("sphere", "hand_b", (-0.03, 0.13, 0.32), (0.042, 0.042, 0.042), "skin", bone="arm_b")
P("sphere", "satchel", (0.02, -0.16, 0.32), (0.075, 0.045, 0.06), "wood", bone="spine")
# --- staff + lantern --------------------------------------------------------
P("cyl", "shaft", (0.30, -0.13, 0.76), (0.022, 0.022, 1.46), "wood", bone="staff")
P("sphere", "knob", (0.30, -0.13, 1.50), (0.035, 0.035, 0.035), "wood", bone="staff")
P("cyl", "hook", (0.36, -0.13, 1.47), (0.017, 0.017, 0.16), "wood",
  rot=(0, math.radians(60), 0), bone="staff")
P("cyl", "link", (0.41, -0.13, 1.41), (0.008, 0.008, 0.06), "metal", bone="lantern")
P("cone", "lantop", (0.41, -0.13, 1.375), (0.05, 0.05, 0.04), "metal", bone="lantern")
for j, (dx, dy) in enumerate([(-0.045, -0.045), (0.045, -0.045),
                              (-0.045, 0.045), (0.045, 0.045)]):
    P("cyl", f"lanpost{j}", (0.41 + dx, -0.13 + dy, 1.30),
      (0.009, 0.009, 0.11), "metal", bone="lantern")
P("sphere", "lanflame", (0.41, -0.13, 1.30), (0.045, 0.045, 0.052), "glow", bone="lantern")
P("sphere", "lanbase", (0.41, -0.13, 1.24), (0.045, 0.045, 0.02), "metal", bone="lantern")

# --- simple skeleton -------------------------------------------------------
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
bone("leg_f", (0, -0.07, 0.32), (0, -0.07, 0.05), "root")
bone("leg_b", (0, 0.07, 0.32), (0, 0.07, 0.05), "root")
bone("arm_f", (0.03, -0.13, 0.53), (0.27, -0.13, 0.49), "spine")
bone("arm_b", (-0.03, 0.13, 0.53), (-0.03, 0.13, 0.32), "spine")
bone("staff", (0.30, -0.13, 0.05), (0.30, -0.13, 1.50), "arm_f")
bone("lantern", (0.41, -0.13, 1.44), (0.41, -0.13, 1.24), "staff")
bpy.ops.object.mode_set(mode="OBJECT")

# Bone-parent every part, keeping its built world transform.
for o, bn in PARTS:
    mw = o.matrix_world.copy()
    o.parent = arm
    o.parent_type = "BONE"
    o.parent_bone = bn
    o.matrix_world = mw

from mathutils import Matrix  # noqa: E402


def pose(angles, bob=0.0):
    """Rotate each named bone about the WORLD Y axis (side-view swing)."""
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    arm.pose.bones["root"].location = (0, bob, 0)  # root bone is 1 unit, +Z
    for name, deg in angles.items():
        B = arm.data.bones[name].matrix_local.to_3x3()
        R = Matrix.Rotation(math.radians(deg), 3, "Y")
        arm.pose.bones[name].rotation_quaternion = (B.inverted() @ R @ B).to_quaternion()


def idle_pose(i, n=6):
    t = 2 * math.pi * i / n
    return ({
        "head": 3 * math.sin(t),
        "cloak": 4 * math.sin(t + 0.7),
        "arm_b": 5 * math.sin(t + 0.5),
        "arm_f": 2 * math.sin(t + 0.2),
        "staff": 2 * math.sin(t + 0.3),
        "lantern": 8 * math.sin(t + 1.2),
    }, 0.014 * math.sin(t))  # bob ~1px at 64px tall, so idle visibly breathes


def run_pose(i, n=8):
    t = 2 * math.pi * i / n
    return ({
        "leg_f": 32 * math.sin(t),
        "leg_b": 32 * math.sin(t + math.pi),
        "arm_b": 25 * math.sin(t),
        "arm_f": 4 * math.sin(t + 0.2),
        "spine": 6 + 2 * math.sin(2 * t),
        "head": -4 + 2 * math.sin(2 * t + 0.5),
        "cloak": 10 + 6 * math.sin(t + 0.9),
        "staff": 3 + 4 * math.sin(t + 0.4),
        "lantern": 10 * math.sin(t + 1.3),
    }, 0.02 * abs(math.sin(t)))


def run_pose_grounded(i, n=8):
    """Run cycle with the low foot kept above the planted idle ground line:
    near the airborne apex the leg swing shortens 20%, so the shared 64px
    trim box anchors idle and run on the same pixel row."""
    angles, bob = run_pose(i, n)
    t = 2 * math.pi * i / n
    if abs(math.sin(t)) > 0.9:
        angles["leg_f"] *= 0.8
        angles["leg_b"] *= 0.8
    return angles, bob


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
ls.linestyle.thickness = 7.0  # ~1px after the ~7x downscale to 64px tall
ls.select_silhouette = True
ls.select_border = True
ls.select_crease = False

ANIMS = {"idle": (6, idle_pose), "run": (8, run_pose_grounded)}
for anim, (n, fn) in ANIMS.items():
    for i in range(n):
        angles, bob = fn(i, n)
        pose(angles, bob)
        bpy.context.view_layer.update()
        scene.render.filepath = os.path.join(RAW, f"{anim}_{i:02d}.png")
        bpy.ops.render.render(write_still=True)
        print(f"rendered {anim} frame {i + 1}/{n}", flush=True)

import json  # noqa: E402

with open(os.path.join(OUT, "hero_meta.json"), "w") as f:
    json.dump({"frames": {a: n for a, (n, _) in ANIMS.items()},
               "raw_size": 512, "palette": C}, f, indent=1)
print("HERO RENDER DONE", flush=True)
