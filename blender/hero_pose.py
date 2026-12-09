"""Pure-math run pose for the Mossbound hero (no bpy: testable anywhere).

The old grounding code ran Newton's method on boot_bottom(a)=0, whose root
is a=0 deg: it reset the forward-reaching leg to vertical in EVERY frame,
so no forward stride ever rendered. This module keeps the full stride
angles and grounds the rig instead: the root is shifted so the LOWEST boot
of either leg (thigh swing AND shin fold both counted) rests exactly on
z=0. When the hips drop (negative lift), the staff is raised by the same
amount so its tip never dips below the ground line.

Geometry matches blender/hero.py: hip at z=0.33, shin bone head at z=0.19,
boot centre (0.045, z=0.065) radii (0.13, 0.065), cuff centre (0, z=0.135)
radii (0.062, 0.05). A positive angle swings the foot to -X (back).
"""
import math


def run_pose(i, n=8):
    """Long strides, back foot kicked up (shin bends), forward lean."""
    t = 2 * math.pi * i / n
    sf, sb = math.sin(t), math.sin(t + math.pi)
    angles = {
        "leg_f": 40 * sf,
        "leg_b": 40 * sb,
        "shin_f": 55 * max(0.0, sf),   # +angle swings the foot to -X (back):
        "shin_b": 55 * max(0.0, sb),   # shin folds on the REAR swing, kicks up
        "arm_b": 35 * sf,              # free arm swings opposite the legs
        "arm_f": -2 + 2 * math.sin(t + 0.2),
        "spine": 14 + 2 * math.sin(2 * t),        # body leans forward
        "head": -10 + 2 * math.sin(2 * t + 0.5),  # head stays level
        "cloak": 30 + 8 * math.sin(t + 0.9),      # cloak flies back
        "lantern": 14 * math.sin(t + 1.3),
    }
    # staff stays upright in the world: cancel the spine lean + arm swing.
    angles["staff"] = -(angles["spine"] + angles["arm_f"]) - 1 + 2 * math.sin(t + 0.4)
    return angles, 0.025 * abs(math.sin(2 * t)), False, 0.0


def boot_bottom(a):
    """Lowest z of the STRAIGHT leg's boot (incl. cuff), thigh angle a rad."""
    cz = 0.33 - 0.045 * math.sin(a) - 0.265 * math.cos(a)
    reach = math.hypot(0.13 * math.sin(a), 0.065 * math.cos(a))
    ccz = 0.33 - 0.195 * math.cos(a)
    creach = math.hypot(0.062 * math.sin(a), 0.05 * math.cos(a))
    return min(cz - reach, ccz - creach)


def leg_bottom(a_deg, s_deg):
    """Lowest z of boot/cuff with thigh angle a AND shin fold s (degrees).
    The shin inherits the thigh rotation, so the boot turns by a+s."""
    a, s = math.radians(a_deg), math.radians(s_deg)
    hx = -0.14 * math.sin(a)               # shin head, relative to the hip
    hz = 0.33 - 0.14 * math.cos(a)
    tot = a + s
    bz = hz - 0.045 * math.sin(tot) - 0.125 * math.cos(tot)
    bre = math.hypot(0.13 * math.sin(tot), 0.065 * math.cos(tot))
    cz = hz - 0.055 * math.cos(tot)
    cre = math.hypot(0.062 * math.sin(tot), 0.05 * math.cos(tot))
    return min(bz - bre, cz - cre)


def run_pose_grounded(i, n=8):
    """Full stride angles, unchanged. The rig is shifted (lift, may be
    negative at the wide contact poses: hips drop) so the lowest boot of
    either leg rests exactly on z=0. staff_raise cancels a hip drop for the
    staff only, so its tip keeps its height above the ground line."""
    angles, bob, blink, _ = run_pose(i, n)
    low = min(leg_bottom(angles["leg_f"], angles["shin_f"]),
              leg_bottom(angles["leg_b"], angles["shin_b"]))
    lift = -low
    staff_raise = max(0.0, -lift)
    return angles, bob, blink, lift, staff_raise
