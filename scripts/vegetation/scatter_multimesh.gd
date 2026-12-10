extends MultiMeshInstance3D

## Espalha cópias de uma malha (grama, flores) num anel ao redor da origem do nó,
## usando MultiMesh para desenhar tudo em uma única chamada de draw.

@export var instance_mesh: Mesh
@export var count: int = 30
@export var radius: float = 3.0
@export var avoid_center_radius: float = 0.5
@export var min_scale: float = 0.8
@export var max_scale: float = 1.3
@export var y_offset: float = 0.0


func _ready() -> void:
	if instance_mesh == null:
		push_warning("%s: defina 'instance_mesh' para espalhar algo." % name)
		return

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = instance_mesh
	mm.instance_count = count

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	for i in range(count):
		var angle := rng.randf() * TAU
		var dist := sqrt(rng.randf()) * radius
		if dist < avoid_center_radius:
			dist = avoid_center_radius + rng.randf() * max(radius - avoid_center_radius, 0.01)

		var pos := Vector3(cos(angle) * dist, y_offset, sin(angle) * dist)
		var rot_y := rng.randf() * TAU
		var s := rng.randf_range(min_scale, max_scale)
		var basis := Basis(Vector3.UP, rot_y).scaled(Vector3.ONE * s)
		mm.set_instance_transform(i, Transform3D(basis, pos))

	multimesh = mm
