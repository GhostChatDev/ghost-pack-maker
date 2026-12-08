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
from hero_pose import leg_bottom, run_pose, run_pose_grounded  # noqa: E402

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

# 5. Every frame is grounded: after the lift, the LOWEST boot bottom of the
#    two straight-leg extremes sits at z=0 within 0.01 (no float-through).
lows = [min(leg_bottom(a["leg_f"], a["shin_f"]),
            leg_bottom(a["leg_b"], a["shin_b"])) + lift
        for a, _, _, lift, _ in poses]
check(max(abs(v) for v in lows) <= 0.01,
      f"lowest boot rests on the ground every frame (err {max(abs(v) for v in lows):.4f})")

# 6. The staff raise exactly cancels a hip drop (negative lift), never less.
check(all(sr == max(0.0, -lift) for _, _, _, lift, sr in poses)
      and max(sr for *_, sr in poses) > 0.0,
      "staff raise cancels the hip drop so the staff tip keeps its height")

if FAILS:
    print(f"{len(FAILS)} STRIDE CHECK(S) FAILED")
    sys.exit(1)
print("ALL STRIDE CHECKS PASSED")
