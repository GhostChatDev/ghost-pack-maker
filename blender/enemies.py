"""Mossbound Ruins enemies: moss golem, thorn crawler, lamp moth (all original).

Same pipeline as blender/hero.py: smooth shaped parts on a bone skeleton,
two-tone cel materials, Freestyle dark outlines, orthographic side camera,
transparent film, Cycles on CPU. Raw 512px frames go to <outdir>/raw as
<char>_<anim>_##.png; python/enemy_sheets.py makes the pixel-art sheets.

Run:  blender --background --python blender/enemies.py -- out-blender
  or: python3.11 blender/enemies.py out-blender   (bpy pip module, used in CI)
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else (
    sys.argv[1] if len(sys.argv) > 1 else "out-blender")
RAW = os.path.join(OUT, "raw")
os.makedirs(RAW, exist_ok=True)

C = {
    "outline": "#221A17", "stone": "#A6A492", "stone_dark": "#757566",
    "moss": "#6E7E3D", "moss_dark": "#526B2D", "shell": "#6A6340",
    "wood": "#8C5B3C", "wood_dark": "#5F3D28", "red": "#C93038",
    "wing": "#F5E6B8", "wing_dark": "#C9A876", "glow": "#FFDF80",
    "glow_hot": "#FFF3B0", "ember": "#FFA93A", "white": "#FFFFFF",
    "grey": "#5A5A52",
}


def rgb(h):
    h = h.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return tuple(out)


def toon_mat(name, lit, dark):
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


M = {}


def make_mats():
    global M
    M = {
        "stone": toon_mat("stone", C["stone"], C["stone_dark"]),
        "stone_d": toon_mat("stone_d", C["stone_dark"], C["grey"]),
        "moss": toon_mat("moss", C["moss"], C["moss_dark"]),
        "shell": toon_mat("shell", C["shell"], C["wood_dark"]),
        "wood": toon_mat("wood", C["wood"], C["wood_dark"]),
        "thorn": toon_mat("thorn", C["wood_dark"], C["outline"]),
        "fur": toon_mat("fur", C["wing"], C["wing_dark"]),
        "wing": toon_mat("wing", C["wing"], C["wing_dark"]),
        "red": glow_mat("red", C["red"]),
        "glow": glow_mat("glow", C["glow"]),
        "glow_hot": glow_mat("glow_hot", C["glow_hot"]),
        "ember": glow_mat("ember", C["ember"]),
        "eye": glow_mat("eye", C["outline"]),
        "white": glow_mat("white", C["white"]),
    }


def part(kind, name, loc, scale, mat, rot=(0, 0, 0)):
    if kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, location=loc)
    elif kind == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=1, depth=1, location=loc)
    elif kind == "cone":
        bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=1, radius2=0.2,
                                        depth=1, location=loc)
    elif kind == "torus":
        bpy.ops.mesh.primitive_torus_add(major_segments=28, minor_segments=8,
                                         major_radius=1.0, minor_radius=0.07,
                                         location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    o.rotation_euler = rot
    o.data.materials.append(M[mat])
    bpy.ops.object.shade_smooth()
    return o


class Rig:
    def __init__(self):
        self.parts = []
        self.arm = None

    def P(self, kind, name, loc, scale, mat, rot=(0, 0, 0), bone=None):
        o = part(kind, name, loc, scale, mat, rot)
        self.parts.append((o, bone))
        return o

    def build(self, bones):
        bpy.ops.object.armature_add(location=(0, 0, 0))
        arm = bpy.context.object
        arm.name = "rig"
        bpy.ops.object.mode_set(mode="EDIT")
        eb = arm.data.edit_bones
        eb.remove(eb[0])
        for name, head, tail, parent in bones:
            b = eb.new(name)
            b.head, b.tail = head, tail
            if parent:
                b.parent = eb[parent]
                b.use_connect = False
        bpy.ops.object.mode_set(mode="OBJECT")
        for o, bn in self.parts:
            mw = o.matrix_world.copy()
            o.parent = arm
            o.parent_type = "BONE"
            o.parent_bone = bn
            o.matrix_world = mw
        self.arm = arm

    def pose(self, angles, bob=0.0, lift=0.0):
        """angles: bone -> degrees about world Y, or (degrees, axis).
        bob moves the spine (breathing); lift raises the whole rig."""
        for pb in self.arm.pose.bones:
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.location = (0, 0, 0)
        self.arm.pose.bones["root"].location = (0, lift, 0)
        if "spine" in self.arm.pose.bones:
            self.arm.pose.bones["spine"].location = (0, bob, 0)
        for name, v in angles.items():
            deg, axis = v if isinstance(v, tuple) else (v, "Y")
            B = self.arm.data.bones[name].matrix_local.to_3x3()
            R = Matrix.Rotation(math.radians(deg), 3, axis)
            self.arm.pose.bones[name].rotation_quaternion = (B.inverted() @ R @ B).to_quaternion()
        bpy.context.view_layer.update()

# --- moss golem: wide, slow, glowing eyes + carved chest rune ----------------
def build_golem():
    r = Rig()
    # legs: short thick stone columns with big feet
    for s, y in (("f", -0.14), ("b", 0.14)):
        r.P("sphere", f"g_thigh_{s}", (0, y, 0.24), (0.115, 0.105, 0.15),
            "stone_d", bone=f"leg_{s}")
        r.P("sphere", f"g_foot_{s}", (0.05, y, 0.07), (0.14, 0.10, 0.07),
            "stone", bone=f"leg_{s}")
        r.P("sphere", f"g_anklemoss_{s}", (0.0, y - 0.04, 0.13), (0.08, 0.06, 0.04),
            "moss", bone=f"leg_{s}")
    # torso: barrel chest, belly, back hump
    r.P("sphere", "g_torso", (0, 0, 0.62), (0.36, 0.28, 0.32), "stone", bone="spine")
    r.P("sphere", "g_chest", (0.20, 0, 0.70), (0.24, 0.24, 0.23), "stone", bone="spine")
    r.P("sphere", "g_belly", (0.06, 0, 0.44), (0.30, 0.23, 0.16), "stone_d", bone="spine")
    r.P("sphere", "g_hump", (-0.24, 0, 0.82), (0.18, 0.21, 0.15), "stone_d", bone="spine")
    r.P("sphere", "g_backmoss", (-0.24, -0.10, 0.92), (0.20, 0.18, 0.07), "moss", bone="spine")
    r.P("sphere", "g_chestmoss", (0.10, -0.24, 0.88), (0.18, 0.09, 0.07), "moss", bone="spine")
    r.P("sphere", "g_bellymoss", (-0.10, -0.20, 0.46), (0.14, 0.07, 0.06), "moss", bone="spine")
    # carved glowing rune on the near chest face (original angular glyph),
    # y=-0.44 puts it in front of the near arm so the side camera sees it whole
    r.P("cyl", "g_rune0", (0.16, -0.44, 0.66), (0.016, 0.016, 0.16), "ember", bone="spine")
    r.P("cyl", "g_rune1", (0.21, -0.44, 0.715), (0.014, 0.014, 0.11), "ember",
        rot=(0, math.radians(50), 0), bone="spine")
    r.P("cyl", "g_rune2", (0.21, -0.44, 0.605), (0.014, 0.014, 0.11), "ember",
        rot=(0, math.radians(-50), 0), bone="spine")
    # shoulders with moss caps + twig sprigs, long arms, boulder fists
    for s, y in (("f", -0.30), ("b", 0.30)):
        r.P("sphere", f"g_shoulder_{s}", (0.0, y, 0.88), (0.16, 0.14, 0.14),
            "stone", bone="spine")
        r.P("sphere", f"g_shmoss_{s}", (-0.02, y, 0.97), (0.16, 0.14, 0.06),
            "moss", bone="spine")
        r.P("cone", f"g_sprig_{s}", (-0.06, y, 1.06), (0.02, 0.02, 0.10),
            "moss", rot=(0, math.radians(15), 0), bone="spine")
        r.P("sphere", f"g_upper_{s}", (0.12, y * 1.1, 0.66), (0.11, 0.09, 0.20),
            "stone", bone=f"arm_{s}")
        r.P("sphere", f"g_fore_{s}", (0.17, y * 1.15, 0.42), (0.12, 0.10, 0.16),
            "stone_d", bone=f"arm_{s}")
        r.P("sphere", f"g_fist_{s}", (0.24, y * 1.18, 0.235), (0.14, 0.11, 0.115),
            "stone", bone=f"arm_{s}")
        r.P("sphere", f"g_knuck_{s}", (0.34, y * 1.18, 0.21), (0.05, 0.05, 0.05),
            "stone_d", bone=f"arm_{s}")
        r.P("sphere", f"g_fistmoss_{s}", (0.16, y * 1.22, 0.31), (0.09, 0.06, 0.045),
            "moss", bone=f"arm_{s}")
    # small head above the shoulder line, heavy brow, amber eyes, mouth line
    r.P("sphere", "g_head", (0.10, 0, 1.10), (0.145, 0.13, 0.12), "stone", bone="head")
    r.P("cyl", "g_brow", (0.20, -0.02, 1.16), (0.03, 0.035, 0.11), "stone_d",
        rot=(math.pi / 2, 0, 0), bone="head")
    for s, y in (("f", -0.055), ("b", 0.055)):
        r.P("sphere", f"g_eye_{s}", (0.225, y, 1.10), (0.034, 0.032, 0.032),
            "ember", bone="head")
    r.P("cyl", "g_mouth", (0.235, -0.02, 1.045), (0.008, 0.012, 0.055), "eye",
        rot=(math.pi / 2, 0, 0), bone="head")
    r.P("sphere", "g_crownmoss", (0.06, 0, 1.20), (0.12, 0.11, 0.05), "moss", bone="head")
    r.build([
        ("root", (0, 0, 0), (0, 0, 1), None),
        ("spine", (0, 0, 0.35), (0, 0, 0.90), "root"),
        ("head", (0.05, 0, 0.98), (0.10, 0, 1.22), "spine"),
        ("arm_f", (0.0, -0.30, 0.88), (0.10, -0.35, 0.24), "spine"),
        ("arm_b", (0.0, 0.30, 0.88), (0.10, 0.35, 0.24), "spine"),
        ("leg_f", (0, -0.14, 0.34), (0.02, -0.14, 0.05), "root"),
        ("leg_b", (0, 0.14, 0.34), (0.02, 0.14, 0.05), "root"),
    ])
    return r


def golem_idle(i, n=6):
    t = 2 * math.pi * i / n
    return {"head": 2 * math.sin(t), "arm_f": 3 * math.sin(t + 0.5),
            "arm_b": 3 * math.sin(t + 0.5 + math.pi)}, 0.012 * math.sin(t), 0.0


def golem_foot_bottom(a):
    """Lowest z of the foot ellipsoid when the leg swings a rad about the
    hip (0.02, y, 0.34); foot centre offset (0.03, -0.27), radii 0.14/0.07."""
    cz = 0.34 - 0.03 * math.sin(a) - 0.27 * math.cos(a)
    return cz - math.hypot(0.14 * math.sin(a), 0.07 * math.cos(a))


def golem_walk(i, n=6):
    t = 2 * math.pi * i / n
    sf = math.sin(t)
    angles = {"leg_f": 16 * sf, "leg_b": -16 * sf,
              "arm_f": -8 * sf, "arm_b": 8 * sf,
              "head": 2 * math.sin(t + 0.4), "spine": 3 + 1.5 * math.sin(2 * t)}
    lift = max(0.0, -golem_foot_bottom(math.radians(16 * sf)),
               -golem_foot_bottom(math.radians(-16 * sf)))
    return angles, 0.018 * abs(math.sin(2 * t)), lift


# --- thorn crawler: low spiky shell in a thorn cage, red eyes, 6 legs --------
def build_crawler():
    r = Rig()
    r.P("sphere", "c_body", (0, 0, 0.26), (0.29, 0.21, 0.17), "shell", bone="spine")
    r.P("sphere", "c_belly", (0, 0, 0.17), (0.24, 0.18, 0.08), "wood", bone="spine")
    # woven thorn cage: three rings wrapping the shell + outward spikes
    for j, (y, tilt) in enumerate([(-0.10, -12), (0.0, 0), (0.10, 12)]):
        r.P("torus", f"c_ring{j}", (0, y, 0.27), (0.30, 0.20, 0.22), "thorn",
            rot=(math.pi / 2, math.radians(tilt), 0), bone="spine")
    r.P("torus", "c_ring3", (0, 0, 0.30), (0.31, 0.23, 0.16), "thorn",
        rot=(math.radians(70), 0, 0), bone="spine")
    spikes = [(0.20, 0.40, 60), (0.08, 0.44, 25), (-0.06, 0.44, -10),
              (-0.20, 0.40, -45), (0.26, 0.30, 80), (-0.27, 0.30, -75),
              (0.0, 0.45, 0), (-0.13, 0.42, -25)]
    for j, (x, z, deg) in enumerate(spikes):
        r.P("cone", f"c_spike{j}", (x, -0.02 + 0.04 * (j % 3), z),
            (0.022, 0.022, 0.11), "thorn", rot=(0, math.radians(deg), 0), bone="spine")
    # head: mossy face, big red eyes, mandibles
    r.P("sphere", "c_head", (0.30, 0, 0.21), (0.10, 0.09, 0.09), "moss", bone="head")
    for s, y in (("f", -0.05), ("b", 0.05)):
        r.P("sphere", f"c_eye_{s}", (0.375, y, 0.235), (0.036, 0.034, 0.034),
            "red", bone="head")
        r.P("cone", f"c_fang_{s}", (0.39, y * 0.8, 0.13), (0.014, 0.014, 0.07),
            "thorn", rot=(0, math.radians(160), 0), bone="head")
    # six legs: 3 per side, upper + lower + pointed foot, all on bones
    for s, y in (("f", -0.17), ("b", 0.17)):
        for k, x in enumerate((0.18, 0.0, -0.18)):
            bn = f"leg_{s}{k}"
            lean = (k - 1) * 18  # front legs reach forward, rear legs back
            r.P("cyl", f"c_up_{s}{k}", (x + 0.04, y, 0.17), (0.016, 0.016, 0.17),
                "wood", rot=(0, math.radians(-35 + lean), 0), bone=bn)
            r.P("cyl", f"c_lo_{s}{k}", (x + 0.11, y - 0.02, 0.065), (0.012, 0.012, 0.15),
                "thorn", rot=(0, math.radians(28 + lean), 0), bone=bn)
            r.P("cone", f"c_tip_{s}{k}", (x + 0.155, y - 0.03, 0.015),
                (0.012, 0.012, 0.05), "thorn", rot=(0, math.radians(155 + lean), 0), bone=bn)
    bones = [("root", (0, 0, 0), (0, 0, 1), None),
             ("spine", (0, 0, 0.14), (0, 0, 0.35), "root"),
             ("head", (0.22, 0, 0.21), (0.40, 0, 0.21), "spine")]
    for s, y in (("f", -0.17), ("b", 0.17)):
        for k, x in enumerate((0.18, 0.0, -0.18)):
            bones.append((f"leg_{s}{k}", (x, y * 0.8, 0.22), (x + 0.15, y, 0.01), "root"))
    r.build(bones)
    return r


def crawler_idle(i, n=6):
    t = 2 * math.pi * i / n
    angles = {"head": 5 * math.sin(t + 0.3)}
    for s in ("f", "b"):
        for k in range(3):
            angles[f"leg_{s}{k}"] = 4 * math.sin(t + k * 1.1 + (0 if s == "f" else math.pi))
    return angles, 0.012 * math.sin(t + 0.2), 0.0


def crawler_scuttle(i, n=8):
    t = 2 * math.pi * i / n
    angles = {"head": -4 + 2 * math.sin(2 * t), "spine": 3}
    for s in ("f", "b"):
        for k in range(3):
            # tripod gait, legs yaw about Z so feet slide along the ground
            # (constant height); the b side runs slightly late so opposite
            # half-cycles never render identical frames.
            phase = t + (0 if (k + (0 if s == "f" else 1)) % 2 == 0 else math.pi)
            if s == "b":
                phase += 0.55
            angles[f"leg_{s}{k}"] = (20 * math.sin(phase), "Z")
    return angles, 0.010 * math.sin(t) + 0.006 * abs(math.sin(2 * t)), 0.0

# --- lamp moth: flying, cream wings, glowing abdomen, feathered antennae -----
def build_moth():
    r = Rig()
    r.P("sphere", "m_thorax", (0.10, 0, 0.55), (0.11, 0.095, 0.10), "fur", bone="spine")
    r.P("sphere", "m_collar", (0.17, 0, 0.60), (0.07, 0.075, 0.065), "fur", bone="spine")
    # glowing segmented abdomen, hanging back and down
    for j, (x, z, s) in enumerate([(-0.02, 0.50, 0.095), (-0.11, 0.45, 0.09),
                                   (-0.19, 0.395, 0.08), (-0.255, 0.34, 0.062)]):
        r.P("sphere", f"m_abd{j}", (x, 0, z), (s, s * 0.9, s),
            "glow_hot" if j < 2 else "glow", bone="abdomen")
    # head: dark eye, snout, two feathered antennae sweeping up-back
    r.P("sphere", "m_head", (0.26, 0, 0.60), (0.06, 0.055, 0.055), "fur", bone="head")
    r.P("sphere", "m_eye", (0.30, -0.035, 0.615), (0.030, 0.028, 0.030), "eye", bone="head")
    r.P("sphere", "m_eyedot", (0.31, -0.055, 0.625), (0.011, 0.011, 0.011), "white", bone="head")
    for s, y in (("f", -0.03), ("b", 0.03)):
        r.P("cyl", f"m_ant0_{s}", (0.30, y, 0.70), (0.008, 0.008, 0.12), "wood",
            rot=(0, math.radians(25), 0), bone="head")
        r.P("cone", f"m_ant1_{s}", (0.36, y, 0.79), (0.02, 0.012, 0.10), "wood",
            rot=(0, math.radians(55), 0), bone="head")
    # wings: big cream forewing + smaller hindwing per side, flap about body X
    for s, y in (("f", -0.06), ("b", 0.06)):
        r.P("sphere", f"m_fore_{s}", (-0.06, y, 0.78), (0.30, 0.022, 0.16), "wing",
            rot=(0, math.radians(-32), 0), bone=f"wing_{s}")
        r.P("sphere", f"m_hind_{s}", (-0.13, y, 0.60), (0.19, 0.018, 0.10), "fur",
            rot=(0, math.radians(-12), 0), bone=f"wing_{s}")
    # six tiny dangling legs
    for k, x in enumerate((0.16, 0.10, 0.04)):
        r.P("cyl", f"m_leg{k}", (x, -0.04, 0.44), (0.007, 0.007, 0.11), "wood",
            rot=(0, math.radians(-20 - 15 * k), 0), bone="spine")
    r.build([
        ("root", (0, 0, 0), (0, 0, 1), None),
        ("spine", (0, 0, 0.45), (0.15, 0, 0.60), "root"),
        ("head", (0.20, 0, 0.58), (0.33, 0, 0.63), "spine"),
        ("abdomen", (0.02, 0, 0.52), (-0.28, 0, 0.32), "spine"),
        ("wing_f", (0.06, -0.05, 0.62), (-0.20, -0.05, 0.90), "spine"),
        ("wing_b", (0.06, 0.05, 0.62), (-0.20, 0.05, 0.90), "spine"),
    ])
    return r


def moth_fly(i, n=6):
    t = 2 * math.pi * i / n
    flap = math.sin(t)
    return {"wing_f": (38 * flap, "X"), "wing_b": (38 * flap, "X"),
            "head": 3 * math.sin(t + 0.6), "abdomen": 6 * math.sin(t + 1.0)}, \
        0.0, 0.030 * math.sin(t + 0.4)


CHARS = {
    "golem": (build_golem, {"idle": (6, golem_idle), "walk": (6, golem_walk)}, 5.0),
    "crawler": (build_crawler, {"idle": (6, crawler_idle), "scuttle": (8, crawler_scuttle)}, 3.0),
    "moth": (build_moth, {"fly": (6, moth_fly)}, 3.0),
}

# --- scene: side camera, Freestyle outlines, Cycles CPU, transparent film ----
def setup_scene(thick):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 1.9
    cam = bpy.data.objects.new("cam", cam_data)
    cam.location = (0.12, -6, 0.75)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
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
    if ls.linestyle is None:
        ls.linestyle = bpy.data.linestyles.new("outline")
    ls.linestyle.color = rgb(C["outline"])
    ls.linestyle.thickness = thick
    ls.select_silhouette = True
    ls.select_border = True
    ls.select_crease = False
    eye_col = bpy.data.collections.new("eye_highlights")
    scene.collection.children.link(eye_col)
    ls.select_by_collection = True
    ls.collection = eye_col
    ls.collection_negation = "EXCLUSIVE"
    return scene, eye_col


meta = {}
for char, (build, anims, thick) in CHARS.items():
    scene, eye_col = setup_scene(thick)
    make_mats()
    rig = build()
    for o, _ in rig.parts:
        if o.name == "m_eyedot":
            eye_col.objects.link(o)
    meta[char] = {}
    for anim, (n, fn) in anims.items():
        for i in range(n):
            angles, bob, lift = fn(i, n)
            rig.pose(angles, bob, lift)
            scene.render.filepath = os.path.join(RAW, f"{char}_{anim}_{i:02d}.png")
            bpy.ops.render.render(write_still=True)
            print(f"rendered {char} {anim} frame {i + 1}/{n}", flush=True)
        meta[char][anim] = n

with open(os.path.join(OUT, "enemies_meta.json"), "w") as f:
    json.dump({"frames": meta, "raw_size": 512, "palette": C}, f, indent=1)
print("ENEMIES RENDER DONE", flush=True)
