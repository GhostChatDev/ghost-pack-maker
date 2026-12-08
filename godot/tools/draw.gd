extends RefCounted
## Tiny pixel drawing helpers. Every function works on an RGBA8 Image.

static func make(w: int, h: int) -> Image:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0))
	return im


static func rect(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if xx >= 0 and yy >= 0 and xx < im.get_width() and yy < im.get_height():
				im.set_pixel(xx, yy, c)


static func dot(im: Image, x: int, y: int, c: Color) -> void:
	rect(im, x, y, 1, 1, c)


static func ellipse(im: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(im.get_height()):
		for x in range(im.get_width()):
			var dx: float = (x + 0.5 - cx) / rx
			var dy: float = (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				im.set_pixel(x, y, c)


## Adds a 1 px outline around everything that is drawn (4-neighbour).
static func outline(im: Image, c: Color) -> void:
	var src := im.duplicate() as Image
	for y in range(im.get_height()):
		for x in range(im.get_width()):
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < im.get_width() and ny < im.get_height():
					if src.get_pixel(nx, ny).a > 0.0:
						im.set_pixel(x, y, c)
						break


## Same number for the same (x, y, seed). 0.0 to 1.0. Used for seamless tile noise.
static func noise(x: int, y: int, seed_value: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_value * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0
