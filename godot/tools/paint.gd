extends RefCounted
## Painterly drawing helpers on top of draw.gd (Phase 5 "The Painted Ruins").
## Soft gradients, blob foliage, dappled light and mist — all seeded, so the
## same seed always makes the same picture (the pack's reproducibility promise).
const Draw = preload("res://tools/draw.gd")


## Vertical gradient fill, fully opaque. Top colour blends to bottom colour.
static func grad(im: Image, x: int, y: int, w: int, h: int, top: Color, bottom: Color) -> void:
	for yy in range(y, y + h):
		if yy < 0 or yy >= im.get_height():
			continue
		var t: float = float(yy - y) / maxf(1.0, float(h - 1))
		var c := top.lerp(bottom, t)
		c.a = 1.0
		for xx in range(x, x + w):
			if xx >= 0 and xx < im.get_width():
				im.set_pixel(xx, yy, c)


## 3-stop vertical gradient inside a rect: shade -> base -> light (soft shading,
## no hard 1-pixel outline). Keeps whatever alpha the shape already has.
static func soft_fill(im: Image, r: Rect2i, base: Color, shade: Color, light: Color) -> void:
	for yy in range(r.position.y, r.position.y + r.size.y):
		if yy < 0 or yy >= im.get_height():
			continue
		var t: float = float(yy - r.position.y) / maxf(1.0, float(r.size.y - 1))
		var c: Color = shade.lerp(base, t * 2.0) if t < 0.5 else base.lerp(light, (t - 0.5) * 2.0)
		for xx in range(r.position.x, r.position.x + r.size.x):
			if xx < 0 or xx >= im.get_width():
				continue
			var old := im.get_pixel(xx, yy)
			if old.a > 0.0:
				c.a = old.a
				im.set_pixel(xx, yy, c)


## One soft circle: solid core, edge fades over 3 alpha steps (painted edge).
static func soft_circle(im: Image, cx: float, cy: float, r: float, c: Color) -> void:
	var x0 := maxi(0, int(cx - r - 3))
	var x1 := mini(im.get_width() - 1, int(cx + r + 3))
	var y0 := maxi(0, int(cy - r - 3))
	var y1 := mini(im.get_height() - 1, int(cy + r + 3))
	for yy in range(y0, y1 + 1):
		for xx in range(x0, x1 + 1):
			var d := Vector2(xx + 0.5 - cx, yy + 0.5 - cy).length() - r
			var a := 1.0
			if d > 0.0:
				a = clampf(1.0 - d / 3.0, 0.0, 1.0)
			if a <= 0.0:
				continue
			var old := im.get_pixel(xx, yy)
			var na: float = old.a + a * c.a * (1.0 - old.a)
			if na <= 0.0:
				continue
			var mix := c.lerp(old, old.a * (1.0 - a * c.a) / na)
			mix.a = na
			im.set_pixel(xx, yy, mix)


## Foliage clump: overlapping soft circles with seeded jittered radius and
## colour, reads as painted leaves instead of a blocky silhouette.
static func blob(im: Image, cx: float, cy: float, r: float, colors: Array, seed_value: int) -> void:
	var n := maxi(3, int(r / 2.0))
	for i in range(n):
		var jx := (Draw.noise(i, 0, seed_value) - 0.5) * r * 1.4
		var jy := (Draw.noise(i, 1, seed_value) - 0.5) * r * 0.9
		var jr := r * (0.45 + 0.4 * Draw.noise(i, 2, seed_value))
		var c: Color = colors[int(Draw.noise(i, 3, seed_value) * colors.size()) % colors.size()]
		soft_circle(im, cx + jx, cy + jy, jr, c)


## Warm elliptical light pools on a ground band, soft edge via soft_circle
## scaled: amber #ffd166 at 25% alpha, scattered by seed.
static func dapple(im: Image, y0: int, y1: int, seed_value: int) -> void:
	var warm := Color("ffd166")
	warm.a = 0.25
	var pools := 6
	for i in range(pools):
		var px := Draw.noise(i, 7, seed_value) * im.get_width()
		var py := float(y0) + Draw.noise(i, 8, seed_value) * float(y1 - y0)
		var pr := 8.0 + 14.0 * Draw.noise(i, 9, seed_value)
		# squash vertically: draw the soft circle into a small strip then blend wide
		for yy in range(maxi(0, int(py - pr * 0.35 - 3)), mini(im.get_height(), int(py + pr * 0.35 + 3))):
			for xx in range(maxi(0, int(px - pr - 3)), mini(im.get_width(), int(px + pr + 3))):
				var dx := (xx + 0.5 - px) / pr
				var dy := (yy + 0.5 - py) / (pr * 0.35)
				var d := sqrt(dx * dx + dy * dy) - 1.0
				var a := clampf(1.0 - d * pr / 3.0, 0.0, 1.0) * warm.a
				if a <= 0.0:
					continue
				var old := im.get_pixel(xx, yy)
				var mix := warm.lerp(old, 1.0 - a)
				mix.a = old.a
				im.set_pixel(xx, yy, mix)


## Horizontal mist bands, strongest at the horizon line y, fading over 24 px.
static func mist(im: Image, y: int, c: Color) -> void:
	for yy in range(maxi(0, y - 24), mini(im.get_height(), y + 24)):
		var a: float = c.a * (1.0 - absf(float(yy - y)) / 24.0)
		if a <= 0.0:
			continue
		for xx in range(im.get_width()):
			var old := im.get_pixel(xx, yy)
			# Source-over composite: over transparency the mist keeps its own
			# colour (the old lerp against RGB(0,0,0) came out nearly black).
			var out_a := a + old.a * (1.0 - a)
			if out_a <= 0.0:
				continue
			var rgb := (Color(c.r, c.g, c.b) * a + Color(old.r, old.g, old.b) * (old.a * (1.0 - a))) / out_a
			rgb.a = out_a
			im.set_pixel(xx, yy, rgb)


## Tapered stroke along a quadratic curve (p0 -> control -> p1). Width shrinks
## from w0 to w1; used for the gnarled trunk and roots of the great tree.
static func stroke(im: Image, p0: Vector2, ctrl: Vector2, p1: Vector2, w0: float, w1: float, c: Color, shade: Color) -> void:
	var steps := 48
	for i in range(steps + 1):
		var t := float(i) / steps
		var a := p0.lerp(ctrl, t)
		var b := ctrl.lerp(p1, t)
		var p := a.lerp(b, t)
		var w := lerpf(w0, w1, t) * 0.5
		soft_circle(im, p.x, p.y, w, c)
		# a thin shaded line on the left of the stroke gives the bark volume
		soft_circle(im, p.x - w * 0.55, p.y, w * 0.35, shade)
