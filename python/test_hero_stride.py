"""QA the run pose math: long strides keep their FORWARD reach, feet ground.

The old grounding code ran Newton's method to boot_bottom(a)=0, whose root
is a=0: it reset the forward leg to vertical in every frame, so no forward
stride ever rendered. These checks fail on that code and pass on the fix
(lift the rig to the lowest boot, never zero a leg). Pure math: no bpy.

Usage: python3 python/test_hero_stride.py
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "blender"))
from hero_pose import run_pose, run_pose_grounded  # noqa: E402

FAILS = []


def check(ok, msg):
    print(("PASS: " if ok else "FAIL: ") + msg)
    if not ok:
        FAILS.append(msg)


N = 8
poses = [run_pose_grounded(i, N) for i in range(N)]
raw = [run_pose(i, N) for i in range(N)]

# 1. The forward-reaching thigh angle must SURVIVE grounding. Old code reset
#    it to ~0 deg in every frame; the raw pose asks for down to -40 deg.
min_fwd = min(min(a["leg_f"], a["leg_b"]) for a, *_ in poses)
check(min_fwd <= -20.0,
      f"a run frame reaches forward >= 20 deg (min thigh angle {min_fwd:.1f})")

# 2. Grounding must not change ANY leg or shin angle from the raw pose.
same = all(abs(a["leg_f"] - r["leg_f"]) < 1e-9
           and abs(a["leg_b"] - r["leg_b"]) < 1e-9
           and abs(a["shin_f"] - r["shin_f"]) < 1e-9
           and abs(a["shin_b"] - r["shin_b"]) < 1e-9
           for (a, *_), (r, *_) in zip(poses, raw))
check(same, "grounding keeps the full stride angles (no leg zeroed/shortened)")

# 3. Long strides: front-to-back thigh spread is wide in the contact frames.
spread = max(abs(a["leg_f"] - a["leg_b"]) for a, *_ in poses)
check(spread >= 60.0, f"stride spread >= 60 deg between the legs (got {spread:.1f})")

# 4. One foot kicks up behind: a folded shin (>= 40 deg) exists in the cycle.
kick = max(max(a["shin_f"], a["shin_b"]) for a, *_ in poses)
check(kick >= 40.0, f"rear shin folds >= 40 deg for the kick-up (got {kick:.1f})")

# 5. Every frame is grounded — checked against an INDEPENDENT model, not the
#    implementation's own leg_bottom (that made the old check 0 by
#    construction). Forward kinematics from the rig geometry in hero.py:
#    hip z=0.33, shin head 0.14 below the hip, boot centre (0.045, 0.065)
#    radii (0.13, 0.065), cuff centre (0, 0.135) radii (0.062, 0.05).
#    Points are rotated step by step (thigh about the hip, shin about the
#    shin head) and the boot ellipsoid / cuff rim are SAMPLED, so a wrong
#    closed-form support function in hero_pose cannot hide here.
import math  # noqa: E402


def fk_low_z(a_deg, s_deg):
    a, s = math.radians(a_deg), math.radians(s_deg)

    def rot(x, z, t):  # world-Y rotation, same sign convention as the rig
        return x * math.cos(t) + z * math.sin(t), -x * math.sin(t) + z * math.cos(t)

    hx, hz = rot(0.0, -0.14, a)
    hz += 0.33
    low = 1e9
    for i in range(180):
        u = 2 * math.pi * i / 180
        for j in range(90):
            v = math.pi * j / 89
            bx, bz = rot(0.045 + 0.13 * math.sin(v) * math.cos(u),
                         -0.125 + 0.065 * math.cos(v), a + s)
            low = min(low, hz + bz)
        cx, cz = rot(0.062 * math.cos(u), -0.055 - 0.05, a + s)
        low = min(low, hz + cz)
        cx, cz = rot(0.062 * math.cos(u), -0.055 + 0.05, a + s)
        low = min(low, hz + cz)
    return low


lows = [min(fk_low_z(a["leg_f"], a["shin_f"]),
            fk_low_z(a["leg_b"], a["shin_b"])) + lift
        for a, _, _, lift, _ in poses]
check(max(abs(v) for v in lows) <= 0.003,
      f"lowest boot on the ground per the independent FK model "
      f"(err {max(abs(v) for v in lows):.4f})")

# 6. The property the staff raise exists for: the staff tip's world height
#    (rig lift + raise along the upright staff bone's +Z) never drops below
#    its rest height when the hips sink. Asserted from the rendered invariant,
#    not by repeating max(0, -lift).
drops = [(lift, sr) for _, _, _, lift, sr in poses if lift < -1e-9]
check(bool(drops) and all(abs(lift + sr) <= 1e-9 for lift, sr in drops)
      and all(lift + sr >= -1e-9 for _, _, _, lift, sr in poses),
      "staff tip height never drops below rest when the hips sink")

# 7. Rendered proof (when the sheets exist, as in CI and after a local
#    render): every run frame's opaque pixels reach the cell's bottom row,
#    so the feet really sit on the shared trim box's ground line.
OUT = os.environ.get("HERO_OUT", "out-blender")
sheet = os.path.join(OUT, "hero_run.png")
if os.path.exists(sheet):
    import json  # noqa: E402
    from PIL import Image  # noqa: E402
    meta = json.load(open(os.path.join(OUT, "sheets.json")))["animations"]["run"]
    im = Image.open(sheet).convert("RGBA")
    fw, n = meta["frame_w"], meta["frames"]
    # The shared trim box's ground line is the cell bottom; the ~5x BOX
    # downscale can fade the very last row below the alpha cut, so allow
    # 1 px of rounding (the sheet QA separately proves spread <= 1).
    bots = []
    for i in range(n):
        for y in range(im.height - 1, -1, -1):
            if any(im.getpixel((x, y))[3] for x in range(i * fw, (i + 1) * fw)):
                bots.append(y)
                break
    ok = len(bots) == n and min(bots) >= im.height - 2
    check(ok, f"rendered run frames: feet on the ground line every cell "
              f"(lowest rows {sorted(set(bots))}, cell height {im.height})")
else:
    print(f"note: {sheet} not present; rendered-feet check runs in CI")

if FAILS:
    print(f"{len(FAILS)} STRIDE CHECK(S) FAILED")
    sys.exit(1)
print("ALL STRIDE CHECKS PASSED")
