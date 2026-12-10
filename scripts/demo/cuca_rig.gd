extends RefCounted
## Rig compartilhado da Cuca: pose, passada, ataque, túnica, cabelo e dados de dedos/garras.
## É a mesma matemática da página de comparação (HTML), em coordenadas locais da personagem:
## +Y para cima, +Z para a frente, 1 unidade = 1 m de jogo. A versão 3D e a vetor leem este rig,
## então as proporções e a animação nunca divergem entre os dois estilos.

const NS := 124            # mechas de cabelo
const NN := 10             # nós por mecha
const HW := [[2.68, .12], [2.6, .22], [2.4, .2], [2.1, .175], [1.8, .19], [1.5, .235], [1.2, .26]]  # [altura, raio] da túnica

class Strand:
	var lg := false
	var sh := 0
	var pts := PackedVector3Array()   # forma de repouso, no referencial da cabeça
	var p := PackedVector3Array()     # posição simulada, no mundo
	var v := PackedVector3Array()
	var sg := PackedFloat32Array()    # comprimento de cada segmento

var rng := RandomNumberGenerator.new()
var rag := PackedFloat32Array()
var hair: Array[Strand] = []
var toes: Array = []      # cada item: {p: PackedVector3Array, c: Vector3}
var fingers: Array = []
var tal: Array = []       # garra grande do cajado: {p, c, s}
var hook := PackedVector3Array()
var hair_init := false
var hacc := 0.0


func _init() -> void:
	rng.seed = 77
	_build_rag()
	_build_hair()
	_build_digits()


# ---------- geometria compartilhada ----------

func digit_pts(o: Vector3, dirs: Array, ls: Array) -> PackedVector3Array:
	var p := PackedVector3Array([o])
	for i in dirs.size():
		p.append(p[i] + (dirs[i] as Vector3).normalized() * float(ls[i]))
	return p


func _build_digits() -> void:
	for x in [-.6, 0.0, .6]:
		toes.append({"p": digit_pts(Vector3(x * .03, -.01, .02), [Vector3(x * .5, -.4, 1), Vector3(x * .7, -.25, 1), Vector3(x * .6, -.35, 1)], [.17, .15, .12]), "c": Vector3(x * .6, -.55, 1)})
	toes.append({"p": digit_pts(Vector3(0, -.01, -.02), [Vector3(0, -.4, -1), Vector3(0, -.5, -1)], [.1, .1]), "c": Vector3(0, -.8, -1)})
	for x in [-.5, -.1, .3]:
		fingers.append({"p": digit_pts(Vector3(x * .06, -.1, 0), [Vector3(x * .12, -1, .12), Vector3(x * .1, -1, .5), Vector3(x * .1, -.6, 1)], [.12, .1, .08]), "c": Vector3(0, -.4, 1)})
	fingers.append({"p": digit_pts(Vector3(.06, -.07, .02), [Vector3(1, -.8, .3), Vector3(.5, -1, .6)], [.07, .07]), "c": Vector3(.2, -.6, 1)})
	for e in [[.2, 1.0], [2.2, 1.0], [4.3, 1.0], [5.6, .7]]:
		var ox := cos(e[0]) * .7
		var oz := sin(e[0]) * .7
		var s: float = e[1]
		tal.append({"s": s, "p": digit_pts(Vector3(ox * .03, 0, oz * .03), [Vector3(ox, 1, oz), Vector3(ox * 1.1, 1, oz * 1.1), Vector3(ox * .7, 1, oz * .7)], [.16 * s, .15 * s, .12 * s]), "c": Vector3(-ox * .5, 1, -oz * .5)})
	# gancho do topo do cajado: curva no plano x-y
	hook = PackedVector3Array([Vector3.ZERO])
	var a := .1
	for i in 6:
		a += .42
		var l := .11 - i * .009
		hook.append(hook[i] + Vector3(sin(a) * l, cos(a) * l, 0))


func _build_rag() -> void:
	rag.resize(48)
	for i in 48:
		var base: float
		match i % 3:
			0: base = .4 + rng.randf() * .3
			1: base = .98 + rng.randf() * .24
			_: base = .66 + rng.randf() * .34
		# barra assimétrica: um lado mais comprido, pontas variadas
		rag[i] = maxf(.32, base - .2 * sin(float(i) / 48.0 * TAU + 1.3) * (1.0 if i % 3 == 0 else .35))


func _build_hair() -> void:
	for i in NS:
		var h := Strand.new()
		h.lg = i < 68
		var a := fmod(i * 2.39996, TAU)
		var fr := cos(a)
		var ln := (.75 + rng.randf() * .6) if h.lg else (.38 + rng.randf() * .25)
		var az := a
		if fr > .5:   # abre a face: mechas da frente saem pelos lados
			az = a + (1.0 if sin(a) > 0.0 else -1.0) * (.7 + .5 * (fr - .5))
		var up := (.04 + rng.randf() * .3) if h.lg else (.08 + rng.randf() * .1)
		var dr := (.05 + rng.randf() * .65) if h.lg else (.2 + rng.randf() * .2)
		var cv := (rng.randf() - .5) * 1.5
		var sp := 1.0
		if rng.randf() > .65:
			sp = 1.2 + rng.randf() * .25
		h.sh = rng.randi() % 3
		for k in NN:
			var s := float(k) / (NN - 1)
			var r := .05 + ln * sp * (pow(s, .85) if h.lg else pow(s, .7) * .8)
			var aa := az + cv * s * s
			h.pts.append(Vector3(sin(aa) * r, .22 + up * sin(s * PI * .75) * (1.4 if h.lg else 1.0) - dr * s * s, cos(aa) * r * .9 - .04))
		h.p.resize(NN)
		h.v.resize(NN)
		h.sg.resize(NN)
		for k in range(1, NN):
			h.sg[k] = h.pts[k].distance_to(h.pts[k - 1])
		hair.append(h)


# ---------- cinemática ----------

## Cinemática inversa de duas juntas. Devolve [articulação, destino ajustado].
func ik(a: Vector3, b: Vector3, l1: float, l2: float, dir: Vector3) -> Array:
	var d := b - a
	var l := minf(d.length(), l1 + l2 - .002)
	d = d.normalized()
	var bb := a + d * l
	var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l)
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	var n := (dir - d * dir.dot(d)).normalized()
	return [a + d * x + n * h, bb]


## Passada: o pé de apoio recua em velocidade constante (sem deslizar); no ar sobe e vira o pé.
## Devolve [z, elevação, inclinação do pé].
func gait(f: float, s: float) -> Array:
	var u := fposmod(f / TAU, 1.0)
	if u < .5:
		var a := u / .5
		return [s / 2.0 * (1.0 - 2.0 * a), 0.0, .5 * smoothstep(0.0, 1.0, (a - .72) / .28)]
	var b := (u - .5) / .5
	return [s / 2.0 * (2.0 * smoothstep(0.0, 1.0, b) - 1.0), sin(b * PI) * .21, lerpf(.45, -.25, b)]


## ph: fase da passada; w: 0 parada .. 1 andando; atk: -1 sem ataque, 0..1 no ataque; t: tempo;
## s: comprimento da passada (velocidade·π/ritmo); lk: avanço da cabeça sobre o corpo ao girar.
func pose(ph: float, w: float, atk: float, t: float, s := .8, lk := 0.0) -> Dictionary:
	var P := {"ph": ph, "w": w, "t": t, "lk": lk}
	var idle := 1.0 - w
	var br := sin(t * 1.8) * .012
	var st := 0.0
	if atk >= 0.0:
		if atk < .35:
			st = -smoothstep(0.0, 1.0, atk / .35)                       # preparação
		elif atk < .55:
			st = lerpf(-1.0, 2.0, smoothstep(0.0, 1.0, (atk - .35) / .2))  # golpe
		else:
			st = lerpf(2.0, 0.0, smoothstep(0.0, 1.0, (atk - .55) / .45))  # recuperação
	var imp := 0.0 if atk < 0.0 else exp(-pow((atk - .55) / .05, 2.0))
	var bob := absf(cos(ph)) * .045 * w
	var y0 := br + bob - .03 * w - .05 * imp
	var lean := .1 * w
	var sw := sin(t * .8) * .03 * idle + sin(ph) * .035 * w
	P["at"] = st
	var tw := st * .12 if st > 0.0 else st * .2
	var g: Array = [gait(ph, s * w), gait(ph + PI, s * w)]
	var sides := ["L", "R"]
	for i in 2:
		var k: String = sides[i]
		var sd: float = -1.0 if i == 0 else 1.0
		var gi: Array = g[i]
		var hip := Vector3(sd * .12 + sw * .6, 1.46 + y0, 0)
		var ank := Vector3(sd * .14 + sw * .3, .2 + float(gi[1]) * w, float(gi[0]) + (.07 if sd < 0.0 else -.05) * idle + .02)
		P["hip" + k] = hip
		P["fp" + k] = float(gi[2]) * w + .05 * idle
		var r := ik(hip, ank, .665, .67, Vector3(sd * .1, 0, 1))
		P["kn" + k] = r[0]
		P["ank" + k] = r[1]
		P["sh" + k] = Vector3(sd * .2 - sw * .4, 2.58 + y0 + sd * sin(t * .8) * .02 * idle, lean * 1.2 + sd * (tw + sin(ph) * .05 * w + lk * .1))
	# braço esquerdo balança oposto à perna da frente; o direito segura o cajado
	var wrl := Vector3(-.4 - .12 * maxf(0, -st) + sw * .5, 1.74 + y0 + .1 * absf(st) + sin(t * 1.1) * .012 * idle, .08 + lean + .1 * absf(st) + float(g[1][0]) * .5 * w + sin(t * .9) * .03 * idle)
	var wrr := Vector3(.46 - .06 * maxf(0, st) + sw * .3, 1.76 + y0 + .22 * maxf(0, st) + .2 * maxf(0, -st), .12 + lean + .2 * st + float(g[0][0]) * .12)
	var rl := ik(P["shL"], wrl, .46, .46, Vector3(-.5, 0, -1))
	var rr := ik(P["shR"], wrr, .46, .46, Vector3(.5, 0, -1))
	P["elL"] = rl[0]
	P["wrL"] = rl[1]
	P["elR"] = rr[0]
	P["wrR"] = rr[1]
	# cajado: arco do golpe no plano y-z
	var an := st * .95 if st > 0.0 else st * .9
	an += sin(ph) * .1 * w
	var sdir := Vector3(.06, -cos(an), sin(an)).normalized()
	var wr: Vector3 = P["wrR"]
	P["sd"] = sdir
	P["stB"] = wr + sdir * 1.55
	P["stT"] = wr - sdir * .9
	P["k1"] = (P["stT"] as Vector3).lerp(P["stB"], .32)
	P["k2"] = (P["stT"] as Vector3).lerp(P["stB"], .68)
	P["neck"] = Vector3(sw * .2, 2.66 + y0, lean * 1.3)
	P["head"] = Vector3(sw * .2, 3.06 + y0 + br, .07 + lean * 2.0 + .06 * maxf(0, st))
	P["look"] = sin(t * .7) * .25 * idle + lk
	P["nod"] = -.16 + sin(t * 1.8 + 1.0) * .03 - .1 * maxf(0, st) + .06 * imp
	P["tilt"] = sin(t * .5) * .06 * idle + lk * .15
	P["jaw"] = .03 + .24 * maxf(0, st) + .1 * maxf(0, -st) + .015 * sin(t * 3.0)
	P["lean"] = lean
	P["y0"] = y0
	return P


## Ponto da túnica. k vai de 0 (ombros) a n; o último sétimo é a barra rasgada.
func robe_pt(P: Dictionary, a: float, k: float, n: float) -> Vector3:
	var i := clampf(k, 0.0, n) / n * 7.0
	var y: float
	var r: float
	if i <= 6.0:
		var f := mini(5, floori(i))
		y = lerpf(HW[f][0], HW[f + 1][0], i - f)
		r = lerpf(HW[f][1], HW[f + 1][1], i - f)
	else:
		var j := fposmod(a / TAU * 48.0, 48.0)
		y = lerpf(1.2, rag[roundi(j) % 48], i - 6.0)
		r = .265 + (i - 6.0) * .02
	var low := clampf((1.7 - y) / 1.0, 0.0, 1.0)
	var cx := cos(a)
	var sz := sin(a)
	var t: float = P["t"]
	var w: float = P["w"]
	var lean: float = P["lean"]
	var y0: float = P["y0"]
	var ph: float = P["ph"]
	return Vector3(
		cx * r + sin(t * 2.0 + y * 3.0) * .015 * low,
		y + y0,
		sz * r * .72 + lean * clampf(y - 1.4, 0.0, 1.0) * 1.1 + low * w * (sin(ph + (PI if cx > 0.0 else 0.0)) * absf(cx) * .26 - .1) + sin(t * 2.3 + a * 2.0 + y * 4.0) * .02 * low)


# ---------- cabelo ----------

func _head_xf(P: Dictionary, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, P["head"]) \
		* Transform3D(Basis.from_euler(Vector3(-float(P["nod"]) * .4, P["look"], P["tilt"])), Vector3.ZERO)


func _target(h: Strand, k: int, i: int, m: Transform3D, pos: Vector3, t: float) -> Vector3:
	var tg := m * h.pts[k] + pos
	var s := float(k) / (NN - 1)
	tg.x += sin(t * 1.6 + i + s * 4.0) * .03 * s
	tg.y += sin(t * 1.3 + i * 2.0 + s * 5.0) * .03 * s
	return tg


## Mola amortecida com passo fixo de 1/120 s: o resultado não depende da taxa de quadros.
func sim_hair(P: Dictionary, yaw: float, pos: Vector3, dt: float, t: float) -> void:
	var m := _head_xf(P, yaw)
	var sub := 1.0 / 120.0
	hacc = minf(hacc + dt, .066)
	if not hair_init:
		for i in NS:
			var h := hair[i]
			for k in NN:
				h.p[k] = _target(h, k, i, m, pos, t)
				h.v[k] = Vector3.ZERO
		hair_init = true
	while hacc >= sub:
		hacc -= sub
		for i in NS:
			var h := hair[i]
			h.p[0] = _target(h, 0, i, m, pos, t)
			for k in range(1, NN):
				var s := float(k) / (NN - 1)
				var tg := _target(h, k, i, m, pos, t)
				var st := lerpf(190.0, 26.0, s) if h.lg else lerpf(260.0, 90.0, s)
				var v := h.v[k] + (tg - h.p[k]) * st * sub
				v *= exp(-1.5 * sqrt(st) * sub)   # amortecimento próximo do crítico: volta sem tremer
				var p := h.p[k] + v * sub
				var q := h.p[k - 1]
				var d := p.distance_to(q)
				var mx := h.sg[k] * 1.1
				if d > mx:
					p = q + (p - q) * (mx / d)
				h.v[k] = v
				h.p[k] = p
