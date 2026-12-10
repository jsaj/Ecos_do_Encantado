extends Node3D
## Demo 3D cartoon da Cuca (WASD anda · Espaço ataca). Usa o mesmo rig da versão vetor,
## e a mesma pose/túnica/cabelo da página de comparação.

const Rig := preload("res://scripts/demo/cuca_rig.gd")
const Model := preload("res://scripts/demo/cuca_model_3d.gd")

const YAW := PI / 4.0
const EL := PI / 4.0
const SPD := 1.9
const RATE := 7.4
const MOON := Vector3(-.75, .8, .25)

var rig := Rig.new()
var model: Node3D
var cam: Camera3D
var t := 0.0
var ph := 0.0
var wk := 0.0
var atk := -1.0
var heading := YAW - .65
var terr := 0.0
var lk := 0.0
var pos := Vector3.ZERO
var fire_pos := Vector3(1.6, 1.1, -3.4)
var flames: Array[MeshInstance3D] = []
var rng := RandomNumberGenerator.new()
var space_was := false
var shot_path := ""


func _ready() -> void:
	rng.seed = 11
	_environment()
	_scene()
	model = Model.new()
	add_child(model)
	model.setup(rig, fire_pos)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 11.83
	cam.near = .1
	cam.far = 80.0
	add_child(cam)
	var lbl := Label.new()
	lbl.text = "3D cartoon · WASD anda · Espaço ataca"
	lbl.position = Vector2(16, 12)
	var cl := CanvasLayer.new()
	cl.add_child(lbl)
	add_child(cl)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_path = a.substr(7)
	for i in 30:
		_step(.033, false)
	_apply(0.0)
	if shot_path != "":
		_run_shot()


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#071014")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _mat_flat(c: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c)
	return m


func _scene() -> void:
	var fl := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 5.6
	disc.bottom_radius = 5.6
	disc.height = .01
	disc.radial_segments = 22
	fl.mesh = disc
	fl.material_override = _mat_flat("#2a5257")
	fl.position.y = -.01
	add_child(fl)
	var dark := _mat_flat("#1c2a31")
	var tuftm := _mat_flat("#2f5a5a")
	var rockm := _mat_flat("#4a7478")
	var pd := _mat_flat("#183036")
	# árvores secas ao fundo
	var tp := [[-9.6, -4.6, 1.1], [-6.3, -6.2, 1.25], [-2.8, -6.6, 1.0], [3.3, -6.8, 1.1], [6.8, -5.8, 1.3], [10.0, -4.2, 1.1], [-12.5, -2.0, 1.2], [13.0, -1.5, 1.2], [.6, -9.0, 1.2]]
	for e in tp:
		var p := _w(e[0], e[1])
		var s: float = e[2]
		var c := CylinderMesh.new()
		c.top_radius = .18 * s
		c.bottom_radius = .3 * s
		c.height = 2.6 * s
		c.radial_segments = 7
		var n := MeshInstance3D.new()
		n.mesh = c
		n.material_override = dark
		n.position = p + Vector3(0, 1.3 * s, 0)
		add_child(n)
		for i in 5:
			var a := i * 1.26 + rng.randf()
			var br := CylinderMesh.new()
			br.top_radius = .03 * s
			br.bottom_radius = .1 * s
			br.height = 1.2 * s
			var b := MeshInstance3D.new()
			b.mesh = br
			b.material_override = dark
			b.position = p + Vector3(0, (1.9 + i * .15) * s, 0) + Vector3(cos(a), .3, sin(a)) * .45 * s
			b.rotation = Vector3(sin(a) * 1.0, 0, -cos(a) * 1.0)
			add_child(b)
	# tufos
	var tuft := CylinderMesh.new()
	tuft.top_radius = 0.0
	tuft.bottom_radius = .045
	tuft.height = .5
	tuft.radial_segments = 4
	for i in 90:
		var u := (rng.randf() - .5) * 26.0
		var d := -7.0 + rng.randf() * 13.0
		if Vector2(u * .7, d).length() < 4.2:
			continue
		var p := _w(u, d)
		for k in 4:
			var m := MeshInstance3D.new()
			m.mesh = tuft
			m.material_override = tuftm
			m.position = p + Vector3((rng.randf() - .5) * .25, .25, (rng.randf() - .5) * .25)
			m.rotation = Vector3((rng.randf() - .5) * .8, rng.randf() * 6.0, (rng.randf() - .5) * .8)
			m.scale = Vector3.ONE * (.6 + rng.randf() * .8)
			add_child(m)
	for i in 22:
		var a := rng.randf() * TAU
		var q := 4.6 + rng.randf() * 5.0
		var sp := SphereMesh.new()
		var rr := .14 + rng.randf() * .26
		sp.radius = rr
		sp.height = rr * 2.0
		sp.radial_segments = 6
		sp.rings = 3
		var m := MeshInstance3D.new()
		m.mesh = sp
		m.material_override = rockm
		m.position = _w(cos(a) * q * 1.3, sin(a) * q * .8) + Vector3(0, rr * .4, 0)
		m.scale.y = .65
		add_child(m)
	# caldeirão
	var cp := _w(1.35, -3.3)
	fire_pos = cp + Vector3(0, 1.1, 0)
	var pot := SphereMesh.new()
	pot.radius = .62
	pot.height = 1.24
	var pm := MeshInstance3D.new()
	pm.mesh = pot
	pm.material_override = pd
	pm.position = cp + Vector3(0, .8, 0)
	add_child(pm)
	var brew := CylinderMesh.new()
	brew.top_radius = .47
	brew.bottom_radius = .47
	brew.height = .01
	var bm := MeshInstance3D.new()
	bm.mesh = brew
	bm.material_override = _mat_flat("#c9cf3c")
	bm.position = cp + Vector3(0, 1.2, 0)
	add_child(bm)
	for i in 9:
		var a := i * .698
		var rk := SphereMesh.new()
		rk.radius = .17
		rk.height = .34
		rk.radial_segments = 6
		rk.rings = 3
		var r := MeshInstance3D.new()
		r.mesh = rk
		r.material_override = rockm
		r.position = cp + Vector3(cos(a) * .8, .05, sin(a) * .8)
		add_child(r)
	for i in 9:
		var a := i * .698 + .3
		var fm := CylinderMesh.new()
		fm.top_radius = 0.0
		fm.bottom_radius = .12
		fm.height = .55
		fm.radial_segments = 5
		var f := MeshInstance3D.new()
		f.mesh = fm
		f.material_override = _mat_flat("#ff8a12" if i % 2 else "#ffc04a")
		f.position = cp + Vector3(cos(a) * .52, .24 + .275, sin(a) * .52)
		add_child(f)
		flames.append(f)


## u: direita da tela; d: para perto da câmera
func _w(u: float, d: float) -> Vector3:
	var rt := Vector3(cos(YAW), 0, -sin(YAW))
	var tw := Vector3(sin(YAW), 0, cos(YAW))
	return rt * u + tw * d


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


func _apply(dt: float) -> void:
	var P: Dictionary = rig.pose(ph, wk, atk, t, SPD * PI / RATE, lk)
	rig.sim_hair(P, heading, pos, dt, t)
	model.position = pos
	model.update_pose(P, heading, pos)
	for i in flames.size():
		flames[i].scale.y = .75 + .5 * absf(sin(t * 6.0 + i * 2.0))
	var c := pos + Vector3(0, 1.55, 0)
	var cd := Vector3(sin(YAW) * cos(EL), sin(EL), cos(YAW) * cos(EL))
	cam.global_position = c + cd * 60.84
	cam.look_at(c, Vector3.UP)


func _process(delta: float) -> void:
	if shot_path != "":
		return
	var dt := minf(delta, .05)
	_step(dt)
	_apply(dt)


func _run_shot() -> void:
	# captura determinística: idle, caminhada e ataque (usado só na verificação)
	var seq := [["idle", 0.0, 0.0, -1.0], ["walk", 1.0, 0.0, -1.0], ["atk", 0.0, 0.0, 0.42]]
	for s in seq:
		wk = s[1]
		atk = s[3]
		for i in 40:
			t += .033
			ph += .033 * RATE * wk
			if s[3] >= 0.0:
				atk = s[3]
			_apply(.033)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path + "_" + s[0] + ".png")
	get_tree().quit()
