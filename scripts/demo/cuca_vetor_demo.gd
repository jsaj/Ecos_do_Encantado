extends Node2D
## Demo vetor procedural da Cuca (WASD anda · Espaço ataca), traço de xilogravura.
## Lê o mesmo rig do 3D: cada traço é a projeção isométrica de um ponto do corpo 3D,
## então olhos, dentes, mandíbula, costuras e cabelo seguem a mesma pose e a mesma física.

const Rig := preload("res://scripts/demo/cuca_rig.gd")

const YAW := PI / 4.0
const EL := PI / 4.0
const CE := 0.7071068
const SE := 0.7071068
const SPD := 1.9
const RATE := 7.4
const PXU := 160.0       # px de "tela de desenho" por unidade; o nó inteiro é reduzido por UNIT_SCALE
const UNIT_SCALE := 0.477

const INK := Color("#0b0709")
const CUT := Color("#7fa6ad")
const VIO := Color("#9a80cc")
const TOOTH := Color("#f1e6cf")
const LIME := [Color("#8b9126"), Color("#a9b02c"), Color("#c6cc40")]
const HAT := [0, .55, 1.1, 1.65, 2.2, 2.75, 3.3, 3.85, 4.4, 4.95, 5.5, 6.05]
const STI := [[1.35, .3], [1.75, .38], [1.5, .52], [1.95, .6], [1.2, .68], [1.62, .76], [2.0, .47], [1.1, .42], [1.8, .22], [1.45, .88], [.95, .58], [2.25, .66], [4.7, .32], [4.4, .52], [5.0, .62]]
const SCR := [[1.4, .3, 1.75, .55], [1.85, .58, 1.5, .82], [4.6, .4, 4.9, .7]]
const SLT := [[1.6, .62, .88], [2.1, .7, .95], [1.2, .7, .93], [4.9, .66, .92]]

var rig := Rig.new()
var P: Dictionary
var rel := 0.0
var t := 0.0
var ph := 0.0
var wk := 0.0
var atk := -1.0
var heading := YAW - .65
var terr := 0.0
var lk := 0.0
var pos := Vector3.ZERO
var space_was := false
var shot_path := ""
var rng := RandomNumberGenerator.new()
var props: Array = []   # [x, z, tipo, escala, giro]


func _ready() -> void:
	get_viewport().msaa_2d = Viewport.MSAA_4X
	rng.seed = 11
	for i in 60:
		props.append([(rng.randf() - .5) * 18.0, (rng.randf() - .5) * 14.0, 0, .6 + rng.randf() * .8, rng.randf() * 6.0])
	for i in 14:
		props.append([(rng.randf() - .5) * 18.0, (rng.randf() - .5) * 14.0, 1, .5 + rng.randf() * .9, rng.randf() * 6.0])
	var lbl := Label.new()
	lbl.text = "Vetor procedural · WASD anda · Espaço ataca"
	lbl.position = Vector2(16, 12)
	var cl := CanvasLayer.new()
	cl.add_child(lbl)
	add_child(cl)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_path = a.substr(7)
	RenderingServer.set_default_clear_color(Color("#071014"))
	scale = Vector2(UNIT_SCALE, UNIT_SCALE)
	_place()
	get_viewport().size_changed.connect(_place)
	for i in 30:
		_step(.033, false)
	_tick(0.0)
	if shot_path != "":
		_run_shot()


func _place() -> void:
	var s := get_viewport_rect().size
	position = Vector2(s.x * .5, s.y * .68)


# ---------- movimento (igual ao 3D) ----------

func _turn(h: float, dt: float) -> void:
	var d := fposmod(h - heading + PI, TAU) - PI
	heading += d * minf(1.0, dt * 8.0)
	terr = d


func _step(dt: float, input := true) -> void:
	t += dt
	terr = 0.0
	var mv := Vector3.ZERO
	var moving := false
	if input:
		var kx := int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
		var ky := int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
		if kx != 0 or ky != 0:
			mv = (Vector3(cos(YAW), 0, -sin(YAW)) * kx + Vector3(sin(YAW), 0, cos(YAW)) * ky).normalized()
			moving = true
		var sp := Input.is_physical_key_pressed(KEY_SPACE)
		if sp and not space_was and atk < 0.0:
			atk = 0.0
		space_was = sp
	if atk >= 0.0:
		atk += dt / .95
		if atk >= 1.0:
			atk = -1.0
		moving = false
	if moving:
		_turn(atan2(mv.x, mv.z), dt)
		pos += mv * dt * SPD * wk
	elif atk < 0.0 and not input:
		_turn(YAW - .65, dt)
	wk += ((1.0 if moving else 0.0) - wk) * minf(1.0, dt * 8.0)
	ph += dt * RATE * wk
	lk += (clampf(terr * .9, -.6, .6) - lk) * minf(1.0, dt * 9.0)


func _tick(dt: float) -> void:
	P = rig.pose(ph, wk, atk, t, SPD * PI / RATE, lk)
	rig.sim_hair(P, heading, pos, dt, t)
	rel = heading - YAW
	queue_redraw()


func _process(delta: float) -> void:
	if shot_path != "":
		return
	var dt := minf(delta, .05)
	_step(dt)
	_tick(dt)


func _run_shot() -> void:
	var seq := [["idle", 0.0, -1.0], ["walk", 1.0, -1.0], ["atk", 0.0, 0.42]]
	for s in seq:
		wk = s[1]
		atk = s[2]
		for i in 40:
			t += .033
			ph += .033 * RATE * wk
			_tick(.033)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path + "_" + s[0] + ".png")
	get_tree().quit()


# ---------- projeção ----------

func view(p: Vector3) -> Vector3:
	var c := cos(rel)
	var s := sin(rel)
	var x := p.x * c + p.z * s
	var w := -p.x * s + p.z * c
	return Vector3(x, p.y * CE - w * SE, w)


func hv(p: Vector3) -> Vector3:
	var cy := cos(YAW)
	var sy := sin(YAW)
	var x := p.x - pos.x
	var z := p.z - pos.z
	var w := x * sy + z * cy
	return Vector3(x * cy - z * sy, p.y * CE - w * SE, w)


func pt(a: Vector3) -> Vector2:
	return Vector2(a.x * PXU, -a.y * PXU)


func _hsh(a: float) -> float:
	var s := sin(a * 127.1) * 43758.5453
	return s - floor(s)


# ---------- primitivas de traço ----------

func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([col, col, col]), PackedVector2Array())


## Traço afilado: largura w0→w1 (px), com barriga opcional bg.
func tap(pts: Array, w0: float, w1: float, col: Color, bg := 0.0) -> void:
	var q: Array[Vector2] = []
	for p in pts:
		q.append(pt(p))
	var n := q.size() - 1
	var Lp: Array[Vector2] = []
	var Rp: Array[Vector2] = []
	for i in q.size():
		var a := q[maxi(0, i - 1)]
		var b := q[mini(n, i + 1)]
		var d := b - a
		var l := maxf(d.length(), .0001)
		var u := float(i) / n
		var w := lerpf(w0, w1, u) * (1.0 + bg * sin(u * PI))
		Lp.append(Vector2(q[i].x - d.y / l * w, q[i].y + d.x / l * w))
		Rp.append(Vector2(q[i].x + d.y / l * w, q[i].y - d.x / l * w))
	for i in n:
		_tri(Lp[i], Rp[i], Lp[i + 1], col)
		_tri(Rp[i], Rp[i + 1], Lp[i + 1], col)
	if w0 > 1.0:
		draw_circle(q[0], w0 * .98, col)
	if w1 > 1.0:
		draw_circle(q[n], w1 * .98, col)


func line(a: Vector3, b: Vector3, w: float, col: Color) -> void:
	draw_line(pt(a), pt(b), col, w, true)


func dot(a: Vector3, r: float, col: Color) -> void:
	draw_circle(pt(a), r, col)


func joint(a: Vector3, r: float) -> void:
	dot(a, r, INK)
	draw_arc(pt(a), r * .62, PI * .65, PI * 1.35, 8, CUT, 1.2, true)


func limb(a: Vector3, b: Vector3, w0: float, w1: float) -> void:
	tap([a, a.lerp(b, .5), b], w0, w1, INK, .1)
	var p := pt(a)
	var q := pt(b)
	var d := q - p
	var l := maxf(d.length(), .0001)
	var n := Vector2(-d.y / l, d.x / l)
	if n.x > 0.0:
		n = -n
	var o := (w0 + w1) * .27
	draw_line(p + d * .18 + n * o, p + d * .8 + n * o * .8, CUT, 1.3, true)


func sleeve(s: Vector3, e: Vector3) -> void:
	var p := pt(s)
	var q := pt(e)
	var d := q - p
	var l := maxf(d.length(), .0001)
	var u := d / l
	var n := Vector2(-u.y, u.x)
	var W := 15.0
	var ln := l * .72
	var poly := PackedVector2Array([p + n * W * .75])
	for i in 6:
		var a := (1.0 - i / 5.0) * W
		var dd := ln * (.8 if i % 2 == 1 else 1.02)
		poly.append(p + u * dd + n * a)
	poly.append(p - n * W * .75)
	_fill(poly, INK)


func _fill(poly: PackedVector2Array, col: Color) -> void:
	var tr := Geometry2D.triangulate_polygon(poly)
	if tr.is_empty():
		return
	for i in range(0, tr.size(), 3):
		_tri(poly[tr[i]], poly[tr[i + 1]], poly[tr[i + 2]], col)


func dig(D: Dictionary, tr: Callable, r: float, cl: float) -> void:
	var q: Array = []
	for p in D["p"]:
		q.append(view(tr.call(p)))
	var pp: PackedVector3Array = D["p"]
	var e := pp[pp.size() - 1]
	var tip := view(tr.call(e + (D["c"] as Vector3).normalized() * cl))
	tap(q, r * PXU, r * .55 * PXU, INK)
	tap([q[q.size() - 1], tip], r * .8 * PXU, 0.0, INK)


func _rv(k: String) -> Vector3:
	return view(P[k])


# ---------- túnica ----------

func robe2(n: int) -> PackedVector2Array:
	var L: Array[Vector3] = []
	var R: Array[Vector3] = []
	var hem: Array[Vector3] = []
	for k in n + 1:
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		var first := true
		for i in 24:
			var v := view(rig.robe_pt(P, float(i) / 24.0 * TAU, k * 6.0 / 7.0, n))
			if first or v.x < a.x:
				a = v
			if first or v.x > b.x:
				b = v
			first = false
		L.append(a)
		R.append(b)
	for i in 48:
		var q := view(rig.robe_pt(P, float(i) / 48.0 * TAU, 1, 1))
		if q.z > -.12:
			hem.append(q)
	hem.sort_custom(func(a, b): return a.x < b.x)
	var out := PackedVector2Array()
	for p in L:
		out.append(pt(p))
	for p in hem:
		out.append(pt(p))
	for i in range(R.size() - 1, -1, -1):
		out.append(pt(R[i]))
	return out


func _robe_draw() -> void:
	var n := 10
	var poly := robe2(n)
	# faixas entre as bordas esquerda/direita + leque até a barra rasgada (sem depender de triangulação)
	var cnt := poly.size()
	for k in n:
		var Lk := poly[k]
		var Ln := poly[k + 1]
		var Rk := poly[cnt - 1 - k]
		var Rn := poly[cnt - 2 - k]
		_tri(Lk, Rk, Ln, INK)
		_tri(Rk, Rn, Ln, INK)
	var ctr := (poly[n] + poly[cnt - 1 - n]) * .5
	for i in range(n, cnt - 1 - n):
		_tri(ctr, poly[i], poly[i + 1], INK)
	# luz de recorte na borda esquerda
	var edge: Array = []
	for i in n + 1:
		edge.append(Vector3(poly[i].x / PXU, -poly[i].y / PXU, 0))
	tap(edge, 2.2, 0.0, CUT)
	# costuras presas à superfície
	var R := func(a: float, h: float) -> Vector3: return view(rig.robe_pt(P, a, h, 1))
	var vis := func(a: float, h: float) -> bool: return R.call(a, h).z > R.call(a + PI, h).z
	for i in HAT.size():
		var a: float = HAT[i]
		if not vis.call(a, .5):
			continue
		var c: float = (R.call(a, .5).x + R.call(a + PI, .5).x) / 2.0
		if R.call(a, .5).x > c - .03:
			continue
		var h0 := .14 + _hsh(i + 1) * .18
		var h1 := .58 + _hsh(i + 7) * .3
		var pts: Array = []
		for q in 7:
			pts.append(R.call(a, lerpf(h0, h1, q / 6.0)))
		tap(pts, 1.5, 0.0, CUT)
	for s in SLT:
		if not vis.call(s[0], (s[1] + s[2]) / 2.0):
			continue
		var pts: Array = []
		for q in 5:
			pts.append(R.call(s[0], lerpf(s[1], s[2], q / 4.0)))
		tap(pts, 2.6, 0.0, VIO)
	for s in SCR:
		if not vis.call((s[0] + s[2]) / 2.0, (s[1] + s[3]) / 2.0):
			continue
		var pts: Array = []
		var m := 6
		for q in m + 1:
			pts.append(R.call(lerpf(s[0], s[2], float(q) / m), lerpf(s[1], s[3], float(q) / m)))
		tap(pts, 1.5, .8, CUT)
		for q in range(1, m):
			var p: Vector3 = pts[q]
			var dx: float = pts[q + 1].x - pts[q - 1].x
			var dy: float = pts[q + 1].y - pts[q - 1].y
			var l := maxf(sqrt(dx * dx + dy * dy), .0001)
			line(Vector3(p.x - dy / l * .035, p.y + dx / l * .035, 0), Vector3(p.x + dy / l * .035, p.y - dx / l * .035, 0), 1.4, VIO)
	for i in STI.size():
		var a: float = STI[i][0]
		var h: float = STI[i][1]
		if not vis.call(a, h):
			continue
		var p: Vector3 = R.call(a, h)
		var u: Vector3 = R.call(a + .2, h)
		var w: Vector3 = R.call(a, h + .02)
		var du := (u - p) * .6
		var dw := (w - p) * .6
		var c := VIO if i % 3 != 0 else CUT
		line(p - du - dw, p + du + dw, 1.7, c)
		line(p - du + dw, p + du - dw, 1.7, c)


# ---------- desenho ----------

func _draw() -> void:
	if P.is_empty():
		return
	_ground()
	var items: Array = []
	for k in ["L", "R"]:
		var h := _rv("hip" + k)
		var n := _rv("kn" + k)
		var a := _rv("ank" + k)
		items.append([h.z - .3, func():
			limb(h, n, 8.5, 6.5)
			limb(n, a, 7.0, 3.6)
			joint(n, 7.0)
			var ang: float = P["fp" + k]
			var ank: Vector3 = P["ank" + k]
			var ft := func(p: Vector3) -> Vector3: return p.rotated(Vector3.RIGHT, ang) + ank
			for D in rig.toes:
				dig(D, ft, .03, .13)
			joint(a, 5.5)])
		var s := _rv("sh" + k)
		var e := _rv("el" + k)
		var w := _rv("wr" + k)
		items.append([s.z * 2.0 + (.2 if s.z > 0.0 else -.2), func():
			limb(s, e, 9.0, 6.0)
			limb(e, w, 6.5, 4.0)
			sleeve(s, e)
			joint(e, 6.5)
			if k == "L":
				var qh := Quaternion(Vector3.DOWN, ((P["wrL"] as Vector3) - (P["elL"] as Vector3)).normalized())
				var hl := func(p: Vector3) -> Vector3: return qh * p + (P["wrL"] as Vector3)
				for D in rig.fingers:
					dig(D, hl, .017, .08)
				dot(w, 6.0, INK)])
	var sR := _rv("shR").z
	items.append([sR * 2.0 + (.25 if sR > 0.0 else -.15), _staff])
	items.append([0.0, _robe_draw])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		it[1].call()
	_head()


func _staff() -> void:
	var b := _rv("stB")
	var o := _rv("stT")
	var k1 := _rv("k1")
	var k2 := _rv("k2")
	var w := _rv("wrR")
	tap([o, k1, k2, b], 4.6, 4.6, INK)
	dot(k1, 5.5, INK)
	dot(k2, 5.5, INK)
	var sd: Vector3 = P["sd"]
	var qb := Quaternion(Vector3.UP, sd)
	var qt := Quaternion(Vector3.UP, -sd)
	var bl := func(p: Vector3) -> Vector3: return qb * p + (P["stB"] as Vector3)
	var tl := func(p: Vector3) -> Vector3: return qt * p + (P["stT"] as Vector3)
	for D in rig.tal:
		dig(D, bl, .03 * D["s"], .2 * D["s"])
	dot(b, 8.0, INK)
	var hk: Array = []
	for p in rig.hook:
		hk.append(view(tl.call(p)))
	tap(hk, 4.8, 1.0, INK)
	var last: Vector3 = rig.hook[rig.hook.size() - 1]
	tap([hk[hk.size() - 1], view(tl.call(last + Vector3(.5, -.87, 0) * .07))], 1.8, 0.0, INK)
	tap([hk[2], view(tl.call((rig.hook[2] as Vector3) + Vector3(-.9, .5, .2).normalized() * .1))], 2.4, 0.0, INK)
	dot(w, 9.0, INK)
	draw_arc(pt(w), 6.0, PI * .7, PI * 1.3, 8, CUT, 1.2, true)


func _head() -> void:
	var Hb := Basis.from_euler(Vector3(-float(P["nod"]), P["look"], P["tilt"]), EULER_ORDER_YXZ)
	var hpos: Vector3 = P["head"]
	var hq := func(x: float, y: float, z: float) -> Vector3: return view(Hb * Vector3(x, y, z) + hpos)
	var H := _rv("head")
	var jw: float = float(P["jaw"]) - .02
	var face := cos(rel)
	var uj := func(x: float, y: float, z: float) -> Vector3: return hq.call(x, -.02 + y, .1 + z)
	var lj := func(x: float, y: float, z: float) -> Vector3:
		var c := cos(jw)
		var s := sin(jw)
		return hq.call(x, -.09 + y * c - z * s, .06 + y * s + z * c)
	var hair_pass := func(front: bool) -> void:
		for h in rig.hair:
			if (hv(h.p[5]).z > H.z) != front:
				continue
			var q: Array = []
			for p in h.p:
				q.append(hv(p))
			var w := 3.6 if h.lg else 3.0
			tap(q, w + 1.5, 0.0, INK)
			tap(q, w, 0.0, LIME[h.sh])
	var skull := func() -> void:
		tap([_rv("neck"), H], 9.0, 8.0, INK)
		var c := pt(H)
		draw_set_transform(c, 0.0, Vector2(27, 29))
		draw_circle(Vector2.ZERO, 1.0, INK)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_arc(c, 21.0, PI * .75, PI * 1.2, 8, CUT, 1.3, true)
	var snout := func() -> void:
		var sn := [uj.call(0, 0, 0), uj.call(0, 0, .45), uj.call(0, 0, .9)]
		var jb := [lj.call(0, 0, 0), lj.call(0, 0, .42), lj.call(0, 0, .84)]
		tap(jb, 9.0, 2.8, INK, .05)
		tap(sn, 15.0, 4.5, INK, .05)
		dot(sn[2], 6.0, INK)
		dot(jb[0], 5.0, INK)
		for i in 10:
			for s in [-1, 1]:
				var z := .2 + i * .07
				var h := lerpf(.125, .034, z / .88)
				var L := .06 if i == 1 else .034 + .012 * (i % 2)
				tap([uj.call(s * h * .72, -h * .4 - .004, z), uj.call(s * h * .72 + s * .01, -h * .4 - .004 - L, z)], 2.1, 0.0, TOOTH)
		for i in 7:
			for s in [-1, 1]:
				var z := .22 + i * .085
				var h := lerpf(.1, .028, z / .84)
				tap([lj.call(s * h * .72, h * .26, z), lj.call(s * h * .72, h * .26 + .032, z)], 1.8, 0.0, TOOTH)
	var eyes := func() -> void:
		for s in [-1, 1]:
			var e: Vector3 = hq.call(s * .105, .095, .168)
			if e.z > H.z - .01:
				dot(e, 14.0, Color(1.0, .54, .07, .25))
				dot(e, 10.5, INK)
				dot(e, 8.0, Color("#ff8a12"))
				dot(e, 5.0, Color("#ffc04a"))
				dot(hq.call(s * .128, .1, .213), 2.4, INK)
	if face < -.1:
		snout.call()
		hair_pass.call(false)
		skull.call()
		hair_pass.call(true)
	else:
		hair_pass.call(false)
		hair_pass.call(true)
		skull.call()
		snout.call()
		eyes.call()


func _ground() -> void:
	# mancha de chão, sombra e tufos presos ao mundo (dão leitura de deslocamento)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 1))
	var feet := Vector3(0, 0, 0)
	var pts := PackedVector2Array()
	for i in 40:
		var a := float(i) / 40.0 * TAU
		pts.append(pt(Vector3(cos(a) * 9.0, 0, 0)) + Vector2(0, 0))
	# elipse isométrica (raio 5.6, rodada pelo mundo)
	var ell := PackedVector2Array()
	for i in 40:
		var a := float(i) / 40.0 * TAU
		var wp := Vector3(cos(a) * 5.6, 0, sin(a) * 5.6)
		var v := hv(wp + pos)
		ell.append(pt(v))
	_fill(ell, Color("#2a5257"))
	for pr in props:
		var wp := Vector3(pr[0], 0, pr[1])
		var v := hv(wp)
		var d := Vector2(wp.x, wp.z).length()
		if d > 5.2:
			continue
		var p := pt(v)
		if pr[2] == 0:
			var s: float = pr[3]
			tap([Vector3(p.x / PXU - .03 * s, -p.y / PXU, 0), Vector3(p.x / PXU, -p.y / PXU + .4 * s, 0)], 3.0, 0.0, Color("#2f5a5a"))
			tap([Vector3(p.x / PXU + .03 * s, -p.y / PXU, 0), Vector3(p.x / PXU + .1 * s, -p.y / PXU + .32 * s, 0)], 3.0, 0.0, Color("#2f5a5a"))
		else:
			var s: float = pr[3]
			draw_set_transform(p, 0.0, Vector2(1, .65))
			draw_circle(Vector2.ZERO, 22.0 * s, Color("#4a7478"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_set_transform(pt(Vector3.ZERO), 0.0, Vector2(1, .5))
	draw_circle(Vector2.ZERO, .48 * PXU, Color(.365, .122, .243, .42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
