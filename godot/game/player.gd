extends RefCounted
## STEP 2 player rules: eight-way movement, dodge roll with i-frames, 3 HP.
## Pure rules: no nodes, no drawing, and NO input reads here. main.gd reads
## the input map actions and calls these functions. Tested by test_player.gd.

const MAX_HP := 3
const SPEED := 120.0
const DODGE_SPEED := 300.0
const DODGE_TIME := 0.25
const DODGE_COOLDOWN := 0.6
const MIN_X := 20.0
const MAX_X := 620.0
const MIN_Y := 120.0
const MAX_Y := 240.0

var pos := Vector2(40.0, 200.0)
var hp := MAX_HP
var dodge_t := 0.0
var dodge_cd := 0.0
var dodge_dir := Vector2.RIGHT
var last_dir := Vector2.RIGHT


func dead() -> bool:
	return hp <= 0


func dodging() -> bool:
	return dodge_t > 0.0


## i-frames: while the roll runs, hits do nothing.
func invulnerable() -> bool:
	return dodging()


## Start a roll in dir (or the last faced way). False while on cooldown.
func dodge(dir: Vector2) -> bool:
	if dodge_cd > 0.0 or dead():
		return false
	dodge_dir = dir.normalized() if dir.length() > 0.01 else last_dir
	dodge_t = DODGE_TIME
	dodge_cd = DODGE_COOLDOWN
	return true


## Eight-way move. Diagonals are limited to length 1 so they are not faster.
func move(dir: Vector2, dt: float) -> void:
	if dead():
		return
	var d := dir.limit_length(1.0)
	if d.length() > 0.01:
		last_dir = d.normalized()
	var velocity: Vector2 = dodge_dir * DODGE_SPEED if dodging() else d * SPEED
	pos += velocity * dt
	pos.x = clampf(pos.x, MIN_X, MAX_X)
	pos.y = clampf(pos.y, MIN_Y, MAX_Y)


func step(dt: float) -> void:
	dodge_t = maxf(0.0, dodge_t - dt)
	dodge_cd = maxf(0.0, dodge_cd - dt)


## One hit. Returns false (no damage) during i-frames or when already dead.
func hit() -> bool:
	if dead() or invulnerable():
		return false
	hp -= 1
	return true
