class_name World
extends Node3D
## Kleine Insel mit einem Baum, vollständig im Code gebaut.


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.8, 0.92)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.85, 1.0)
	env.ambient_light_energy = 0.4
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = env.background_color
	env.fog_depth_begin = 35.0
	env.fog_depth_end = 90.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 0.6
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

	var sea := PlaneMesh.new()
	sea.size = Vector2(240, 240)
	var sea_mat := StandardMaterial3D.new()
	sea_mat.albedo_color = Color(0.2, 0.52, 0.7)
	sea.material = sea_mat
	LowPoly.add(self, sea, Vector3(0, -3, 0))

	var grass := LowPoly.add(self, LowPoly.flat(LowPoly.cone(10, 10.4, 1, 16), Color(0.45, 0.72, 0.32)), Vector3(0, -0.5, 0))
	_solid(grass)
	LowPoly.add(self, LowPoly.flat(LowPoly.cone(9.9, 6, 3, 16), Color(0.5, 0.36, 0.25), 0.3), Vector3(0, -2.4, 0))

	var trunk := LowPoly.add(self, LowPoly.flat(LowPoly.cone(0.4, 0.75, 4, 7), Color(0.45, 0.3, 0.2)), Vector3(0, 2, 0))
	_solid(trunk)
	var leaves := [
		[Vector3(0, 5, 0), 2.1, Color(0.3, 0.6, 0.28)],
		[Vector3(1.4, 4.2, 0.6), 1.4, Color(0.36, 0.66, 0.3)],
		[Vector3(-1.3, 4.4, -0.7), 1.5, Color(0.26, 0.54, 0.27)],
		[Vector3(-0.2, 4.1, 1.4), 1.2, Color(0.4, 0.69, 0.32)],
	]
	for l: Array in leaves:
		LowPoly.add(self, LowPoly.flat(LowPoly.ball(l[1], 8, 4), l[2], 0.12), l[0])

	for rock: Array in [[Vector3(5, 0.2, -4), 0.9], [Vector3(-6, 0.1, 3), 0.6], [Vector3(3, 0.1, 6.5), 0.5]]:
		_solid(LowPoly.add(self, LowPoly.flat(LowPoly.ball(rock[1], 6, 3), Color(0.6, 0.6, 0.63), 0.08), rock[0]))


func _solid(node: MeshInstance3D) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = node.mesh.create_convex_shape()
	body.add_child(col)
	node.add_child(body)
