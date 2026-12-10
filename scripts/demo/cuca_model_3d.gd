extends Node3D
## Modelo 3D cartoon da Cuca, construído em código a partir do rig compartilhado (cuca_rig.gd).
## Raiz = posição no mundo; B = corpo (gira com o rumo); o cabelo fica na raiz, em coordenadas de mundo.

const Rig := preload("res://scripts/demo/cuca_rig.gd")
const RobeTex := preload("res://scripts/demo/cuca_robe_tex.gd")
const TOON := preload("res://shaders/cuca_toon.gdshader")
const OUTL := preload("res://shaders/cuca_outline.gdshader")
const RA := 40
const RL := 20
const NN := Rig.NN
const HAIR_W := .019

var rig: RefCounted
var B := Node3D.new()
var mats: Array[ShaderMaterial] = []
var bones: Array = []   # [pivot, chave_a, chave_b]
var knots: Array = []   # [mesh, chave]
var feet := {}
var hand: Node3D
var fist: Node3D
var big: Node3D
var sml: Node3D
var slv := {}
var col: Node3D
var hd: Node3D
var lj: Node3D
var robe_mi: MeshInstance3D
var robe_idx := PackedInt32Array()
var robe_uv := PackedVector2Array()
var hair_mi: Array[MeshInstance3D] = []
var hair_groups: Array = []
var m_body: ShaderMaterial
var m_robe: ShaderMaterial
var m_bone: ShaderMaterial
var m_claw: ShaderMaterial
var m_tooth: ShaderMaterial
var m_eye: ShaderMaterial
var m_pup: ShaderMaterial
var m_hair: Array[ShaderMaterial] = []
var outline_w := .014


func setup(r: RefCounted, fire_pos: Vector3) -> void:
	rig = r
	add_child(B)
	_materials()
	_build()
	set_fire(fire_pos)


func set_fire(p: Vector3) -> void:
	for m in mats:
		m.set_shader_parameter("fire_pos", p)


func _mat(c: String, o := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := TOON
	if o.get("double", false):
		sh = Shader.new()
		sh.code = TOON.code.replace("cull_back", "cull_disabled")
	m.shader = sh
	m.set_shader_parameter("base_color", Vector3(Color(c).r, Color(c).g, Color(c).b))
	m.set_shader_parameter("flat_color", o.get("flat", false))
	m.set_shader_parameter("rim_amt", o.get("rim", .55))
	m.set_shader_parameter("fire_power", o.get("p", 1.5))
	if o.has("tx"):
		m.set_shader_parameter("tex", o["tx"])
		m.set_shader_parameter("use_tex", true)
		m.set_shader_parameter("tex_gain", o.get("tg", 1.0))
	if o.get("outline", true) and not o.get("flat", false):
		var ol := ShaderMaterial.new()
		var osh := OUTL
		if o.get("double", false):
			osh = Shader.new()
			osh.code = OUTL.code
		ol.shader = osh
		ol.set_shader_parameter("width", o.get("ow", outline_w))
		m.next_pass = ol
	mats.append(m)
	return m


func _materials() -> void:
	var tx := RobeTex.make()
	m_body = _mat("#26222b")
	m_robe = _mat("#2b2534", {"double": true, "tx": tx, "tg": 2.4})
	m_bone = _mat("#3a3542")
	m_claw = _mat("#15111a")
	m_tooth = _mat("#efe5cf", {"p": .3, "outline": false, "rim": 0.0})
	m_eye = _mat("#ff8a12", {"flat": true})
	m_pup = _mat("#2a0c00", {"flat": true})
	for c in ["#8b9126", "#a9b02c", "#c6cc40"]:
		m_hair.append(_mat(c, {"p": .8, "double": true, "ow": .0098}))


# ---------- primitivas ----------

func _q(a: Vector3, b: Vector3) -> Quaternion:
	b = b.normalized()
	if a.dot(b) < -.9999:
		return Quaternion(Vector3.RIGHT, PI)
	return Quaternion(a, b)


func _cyl(r_bottom: float, r_top: float, seg := 7) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bottom
	c.height = 1.0
	c.radial_segments = seg
	c.rings = 1
	return c


func _mi(parent: Node3D, mesh: Mesh, m: Material, p := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = p
	parent.add_child(n)
	return n


## Cilindro de comprimento 1 saindo da origem pelo eixo +Y. O pivô recebe escala em Y.
func _bone_node(parent: Node3D, r_bottom: float, r_top: float, m: Material) -> Node3D:
	var pv := Node3D.new()
	parent.add_child(pv)
	_mi(pv, _cyl(r_bottom, r_top), m, Vector3(0, .5, 0))
	return pv


func _ball(parent: Node3D, r: float, m: Material, p := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	var n := _mi(parent, s, m, p)
	n.scale = sc
	return n


func _spike(parent: Node3D, r: float, l: float, m: Material, p: Vector3, d: Vector3) -> Node3D:
	var pv := Node3D.new()
	pv.position = p
	pv.quaternion = _q(Vector3.UP, d)
	parent.add_child(pv)
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = l
	c.radial_segments = 6
	c.rings = 1
	_mi(pv, c, m, Vector3(0, l / 2.0, 0))
	return pv


func _chain(parent: Node3D, pts: PackedVector3Array, r0: float, r1: float, m: Material) -> void:
	var n := pts.size() - 1
	for i in n:
		var d := pts[i + 1] - pts[i]
		var pv := _bone_node(parent, lerpf(r0, r1, float(i) / n), lerpf(r0, r1, float(i + 1) / n), m)
		pv.position = pts[i]
		pv.scale.y = d.length()
		pv.quaternion = _q(Vector3.UP, d)


func _digit(parent: Node3D, D: Dictionary, r: float, cl: float) -> void:
	_chain(parent, D["p"], r, r * .55, m_bone)
	var p: PackedVector3Array = D["p"]
	_spike(parent, r * .8, cl, m_claw, p[p.size() - 1], D["c"])


func _snout(r1: float, r2: float, l: float, sy: float) -> Node3D:
	var holder := Node3D.new()
	holder.scale = Vector3(1, sy, 1)
	var rot := Node3D.new()
	rot.rotation.x = PI / 2.0
	holder.add_child(rot)
	_mi(rot, _cyl(r1, r2, 10), null, Vector3(0, l / 2.0, 0))
	return holder


func _rag(r1: float, r2: float, l: float, n: int) -> ArrayMesh:
	# manga/gola com borda inferior em dentes
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cnt := n * 2
	var top: Array[Vector3] = []
	var bot: Array[Vector3] = []
	for i in cnt:
		var a := float(i) / cnt * TAU
		top.append(Vector3(cos(a) * r2, 0, sin(a) * r2))
		var y := -l if i % 2 == 1 else -l * .55
		bot.append(Vector3(cos(a) * r1, y, sin(a) * r1))
	for i in cnt:
		var j := (i + 1) % cnt
		for v in [top[i], bot[i], top[j], top[j], bot[i], bot[j]]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


# ---------- construção ----------

func _build() -> void:
	for k in ["L", "R"]:
		bones.append([_bone_node(B, .05, .04, m_body), "hip" + k, "kn" + k])
		bones.append([_bone_node(B, .048, .026, m_body), "kn" + k, "ank" + k])
		bones.append([_bone_node(B, .044, .034, m_body), "sh" + k, "el" + k])
		bones.append([_bone_node(B, .04, .025, m_body), "el" + k, "wr" + k])
		for pr in [["kn", .06], ["ank", .045], ["el", .05], ["wr", .04]]:
			knots.append([_ball(B, pr[1], m_bone), pr[0] + k])
	bones.append([_bone_node(B, .03, .036, m_bone), "wrR", "stB"])
	bones.append([_bone_node(B, .03, .024, m_bone), "wrR", "stT"])
	bones.append([_bone_node(B, .07, .058, m_body), "neck", "head"])
	knots.append([_ball(B, .042, m_bone), "k1"])
	knots.append([_ball(B, .042, m_bone), "k2"])
	for k in ["L", "R"]:
		var gp := Node3D.new()
		B.add_child(gp)
		feet[k] = gp
		for D in rig.toes:
			_digit(gp, D, .03, .13)
		_ball(gp, .04, m_bone, Vector3(0, -.015, .02))
	hand = Node3D.new()
	B.add_child(hand)
	_ball(hand, .052, m_body, Vector3(0, -.06, 0), Vector3(1, 1.25, .7))
	for D in rig.fingers:
		_digit(hand, D, .017, .08)
	fist = Node3D.new()
	B.add_child(fist)
	_ball(fist, .062, m_body)
	for j in 3:
		var y := -.05 + j * .04
		var pts := PackedVector3Array()
		for q in 6:
			var an := -.6 + q * .55
			pts.append(Vector3(cos(an) * .05, y, sin(an) * .05))
		_chain(fist, pts, .016, .01, m_bone)
	big = Node3D.new()
	sml = Node3D.new()
	B.add_child(big)
	B.add_child(sml)
	_ball(big, .055, m_bone)
	for D in rig.tal:
		_digit(big, D, .03 * D["s"], .2 * D["s"])
	_chain(sml, rig.hook, .03, .006, m_bone)
	_spike(sml, .012, .07, m_claw, rig.hook[rig.hook.size() - 1], Vector3(.5, -.87, 0))
	_spike(sml, .014, .1, m_claw, rig.hook[2], Vector3(-.9, .5, .2))
	# túnica deformável
	robe_mi = MeshInstance3D.new()
	robe_mi.material_override = m_robe
	robe_mi.extra_cull_margin = 3.0
	B.add_child(robe_mi)
	for k in RL:
		for a in RA:
			var i := k * (RA + 1) + a
			robe_idx.append_array(PackedInt32Array([i, i + 1, i + RA + 1, i + 1, i + RA + 2, i + RA + 1]))
	for k in RL + 1:
		for a in RA + 1:
			robe_uv.append(Vector2(float(a) / RA, float(k) / RL))
	for k in ["L", "R"]:
		var s := MeshInstance3D.new()
		s.mesh = _rag(.11, .075, .4, 6)
		s.material_override = m_robe
		B.add_child(s)
		slv[k] = s
	var cm := MeshInstance3D.new()
	cm.mesh = _rag(.3, .1, .26, 9)
	cm.material_override = m_robe
	cm.scale.x = .9
	B.add_child(cm)
	col = cm
	# cabeça
	hd = Node3D.new()
	B.add_child(hd)
	_ball(hd, .19, m_body, Vector3.ZERO, Vector3(.8, .88, 1.12))
	_ball(hd, .1, m_body, Vector3(0, .09, -.11), Vector3(.8, .7, 1))
	var uj := Node3D.new()
	lj = Node3D.new()
	uj.position = Vector3(0, -.02, .1)
	lj.position = Vector3(0, -.09, .06)
	hd.add_child(uj)
	hd.add_child(lj)
	var s1 := _snout(.125, .034, .88, .55)
	uj.add_child(s1)
	s1.get_child(0).get_child(0).material_override = m_body
	_ball(uj, .05, m_body, Vector3(0, .008, .88), Vector3(1.1, .8, 1))
	var s2 := _snout(.1, .028, .84, .36)
	lj.add_child(s2)
	s2.get_child(0).get_child(0).material_override = m_bone
	for i in 10:
		for sg in [-1, 1]:
			var z := .2 + i * .07
			var h := lerpf(.125, .034, z / .88)
			_spike(uj, .009, .06 if i == 1 else .034 + .012 * (i % 2), m_tooth, Vector3(sg * h * .72, -h * .4 - .004, z), Vector3(sg * .25, -1, 0))
	for i in 7:
		for sg in [-1, 1]:
			var z := .22 + i * .085
			var h := lerpf(.1, .028, z / .84)
			_spike(lj, .008, .03 + .01 * (i % 2), m_tooth, Vector3(sg * h * .72, h * .26, z), Vector3(-sg * .2, 1, 0))
	for sg in [-1, 1]:
		_ball(hd, .055, m_bone, Vector3(sg * .095, .12, .085), Vector3(1, .75, 1.2))
		_ball(hd, .052, m_eye, Vector3(sg * .105, .095, .168))
		_ball(hd, .014, m_pup, Vector3(sg * .128, .1, .213))
		_ball(lj, .035, m_bone, Vector3(sg * .075, .01, 0))
	# cabelo (3 malhas, uma por tom)
	for s in 3:
		var L: Array = []
		for h in rig.hair:
			if h.sh == s:
				L.append(h)
		var mi := MeshInstance3D.new()
		mi.material_override = m_hair[s]
		mi.extra_cull_margin = 5.0
		add_child(mi)
		hair_mi.append(mi)
		var id := PackedInt32Array()
		for i in L.size():
			for k in NN - 1:
				for j in 3:
					var a := (i * NN + k) * 3 + j
					var b := (i * NN + k) * 3 + (j + 1) % 3
					id.append_array(PackedInt32Array([a, a + 3, b, b, a + 3, b + 3]))
		hair_groups.append({"L": L, "idx": id})


# ---------- atualização por quadro ----------

func update_pose(P: Dictionary, h: float, pos: Vector3) -> void:
	B.rotation.y = h
	for b in bones:
		var a: Vector3 = P[b[1]]
		var d: Vector3 = (P[b[2]] as Vector3) - a
		var pv: Node3D = b[0]
		pv.position = a
		pv.scale.y = d.length()
		pv.quaternion = _q(Vector3.UP, d)
	for kn in knots:
		(kn[0] as Node3D).position = P[kn[1]]
	for k in ["L", "R"]:
		var f: Node3D = feet[k]
		f.position = P["ank" + k]
		f.rotation.x = P["fp" + k]
		var s: Node3D = slv[k]
		s.position = P["sh" + k]
		s.quaternion = _q(Vector3.UP, (P["sh" + k] as Vector3) - (P["el" + k] as Vector3))
	hand.position = P["wrL"]
	hand.quaternion = _q(Vector3.DOWN, (P["wrL"] as Vector3) - (P["elL"] as Vector3))
	var sd: Vector3 = P["sd"]
	fist.position = P["wrR"]
	fist.quaternion = _q(Vector3.UP, -sd)
	big.position = P["stB"]
	big.quaternion = _q(Vector3.UP, sd)
	sml.position = P["stT"]
	sml.quaternion = _q(Vector3.UP, -sd)
	col.position = (P["neck"] as Vector3) + Vector3(0, .06, 0)
	_update_robe(P)
	hd.position = P["head"]
	hd.rotation = Vector3(-float(P["nod"]), P["look"], P["tilt"])
	lj.rotation.x = float(P["jaw"]) - .02
	_update_hair(pos)


func _update_robe(P: Dictionary) -> void:
	var n := (RA + 1) * (RL + 1)
	var v := PackedVector3Array()
	v.resize(n)
	var i := 0
	for k in RL + 1:
		for a in RA + 1:
			v[i] = rig.robe_pt(P, -float(a % RA) / RA * TAU, k, RL)
			i += 1
	var nm := PackedVector3Array()
	nm.resize(n)
	for t in range(0, robe_idx.size(), 3):
		var i0 := robe_idx[t]
		var i1 := robe_idx[t + 1]
		var i2 := robe_idx[t + 2]
		var fn := (v[i2] - v[i0]).cross(v[i1] - v[i0])  # Godot: frente = sentido horário
		nm[i0] += fn
		nm[i1] += fn
		nm[i2] += fn
	for q in n:
		nm[q] = nm[q].normalized()
	# a costura (a=0 e a=RA) compartilha posição: une as normais para não aparecer fenda
	for k in RL + 1:
		var a0 := k * (RA + 1)
		var a1 := a0 + RA
		var s := (nm[a0] + nm[a1]).normalized()
		nm[a0] = s
		nm[a1] = s
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nm
	arr[Mesh.ARRAY_TEX_UV] = robe_uv
	arr[Mesh.ARRAY_INDEX] = robe_idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	robe_mi.mesh = am


func _update_hair(pos: Vector3) -> void:
	var Z := Vector3(.3, .2, .93).normalized()
	for gi in hair_groups.size():
		var L: Array = hair_groups[gi]["L"]
		var vs := PackedVector3Array()
		var ns := PackedVector3Array()
		vs.resize(L.size() * NN * 3)
		ns.resize(vs.size())
		var o := 0
		for H in L:
			for k in NN:
				var d: Vector3 = (H.p[mini(k + 1, NN - 1)] - H.p[maxi(k - 1, 0)]).normalized()
				var e1 := d.cross(Z).normalized()
				var e2 := d.cross(e1)
				var r := HAIR_W * (1.0 if H.lg else .85) * pow(1.0 - float(k) / (NN - 1), .75) + .0015
				for j in 3:
					var c := cos(j * 2.094)
					var s := sin(j * 2.094)
					var nn := e1 * c + e2 * s
					ns[o] = nn
					vs[o] = Vector3(H.p[k].x - pos.x + nn.x * r, H.p[k].y + nn.y * r, H.p[k].z - pos.z + nn.z * r)
					o += 1
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_INDEX] = hair_groups[gi]["idx"]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		hair_mi[gi].mesh = am
