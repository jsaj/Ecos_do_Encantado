extends RefCounted
## Textura do manto: remendos, costuras e frestas violeta. O shader aplica ganho 2.4 sobre a base cinza.

static var _s := 5

static func _r() -> float:
	_s = (_s * 16807) % 2147483647
	return float(_s) / 2147483647.0


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= 512 or y >= 512:
		return
	var b := img.get_pixel(x, y)
	img.set_pixel(x, y, b.lerp(Color(c.r, c.g, c.b, 1.0), c.a))


static func _line(img: Image, x0: float, y0: float, x1: float, y1: float, w: float, c: Color) -> void:
	var n := maxi(1, int(Vector2(x1 - x0, y1 - y0).length()))
	var h := int(ceil(w / 2.0))
	for i in n + 1:
		var f := float(i) / n
		var x := int(lerpf(x0, x1, f))
		var y := int(lerpf(y0, y1, f))
		for dx in range(-h, h + 1):
			for dy in range(-h, h + 1):
				if dx * dx + dy * dy <= h * h + 1:
					_px(img, x + dx, y + dy, c)


static func make() -> ImageTexture:
	_s = 5
	var img := Image.create(512, 512, false, Image.FORMAT_RGB8)
	img.fill(Color8(106, 106, 106))
	for i in 16:
		var x := _r() * 430.0
		var y := _r() * 420.0
		var w := 35.0 + _r() * 80.0
		var h := 28.0 + _r() * 65.0
		var a := .22 + _r() * .2
		_r()
		for yy in range(int(y), int(y + h)):
			for xx in range(int(x), int(x + w)):
				_px(img, xx, yy, Color(0, 0, 0, a))
		var st := Color(205 / 255.0, 160 / 255.0, 1.0, .8)
		var xs := x + 4
		var ys := y + 4
		var xe := x + w - 4
		var ye := y + h - 4
		var d := 0.0
		for e in [[xs, ys, xe, ys], [xe, ys, xe, ye], [xe, ye, xs, ye], [xs, ye, xs, ys]]:
			var len := Vector2(e[2] - e[0], e[3] - e[1]).length()
			var k := 0.0
			while k < len:
				var f0 := k / len
				var f1 := minf(k + 7.0, len) / len
				_line(img, lerpf(e[0], e[2], f0), lerpf(e[1], e[3], f0), lerpf(e[0], e[2], f1), lerpf(e[1], e[3], f1), 3, st)
				k += 12.0
	var cx := Color(190 / 255.0, 150 / 255.0, 245 / 255.0, 1)
	for i in 70:
		var x := _r() * 512.0
		var y := _r() * 512.0
		var l := 10.0 + _r() * 12.0
		_line(img, x - l / 2, y - l / 2, x + l / 2, y + l / 2, 5, cx)
		_line(img, x + l / 2, y - l / 2, x - l / 2, y + l / 2, 5, cx)
	for i in 9:
		var x := _r() * 512.0
		var y := _r() * 350.0
		var l := 60.0 + _r() * 80.0
		var an := (_r() - .5) * 1.1
		var col := Color(215 / 255.0, 180 / 255.0, 1.0, .9)
		_line(img, x, y, x + cos(an) * l, y + sin(an) * l, 3.0 + _r() * 2.0, col)
		var nx := -sin(an)
		var ny := cos(an)
		for j in 6:
			var f := .12 + j * .15
			var px := x + cos(an) * l * f
			var py := y + sin(an) * l * f
			_line(img, px + nx * 8, py + ny * 8, px - nx * 8, py - ny * 8, 3, col)
	for i in 14:
		var x := _r() * 512.0
		var y := _r() * 512.0
		var l := 30.0 + _r() * 50.0
		var w := 2.0 + _r() * 3.0
		var ex := x + (_r() - .5) * 20.0
		_r()
		_line(img, x, y, ex, y + l, w, Color(0, 0, 0, .55))
	return ImageTexture.create_from_image(img)
