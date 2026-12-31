class_name LowPoly
## Baut kantige Low-Poly-Meshes aus Godots Grundformen.


static func flat(source: PrimitiveMesh, color: Color, jitter := 0.0) -> ArrayMesh:
	var faces := source.get_faces()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, faces.size(), 3):
		var a := _shift(faces[i], jitter)
		var b := _shift(faces[i + 1], jitter)
		var c := _shift(faces[i + 2], jitter)
		var normal := (c - a).cross(b - a)
		if normal.length_squared() < 0.000001:
			continue
		st.set_normal(normal.normalized())
		for v: Vector3 in [a, b, c]:
			st.add_vertex(v)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.metallic_specular = 0.1
	st.set_material(mat)
	return st.commit()


## Gleiche Ecke ergibt immer dieselbe Verschiebung, damit keine Lücken entstehen.
static func _shift(v: Vector3, amount: float) -> Vector3:
	if amount == 0.0:
		return v
	var s := v.snapped(Vector3.ONE * 0.01) + Vector3.ONE * 0.001
	var n := Vector3(
		sin(s.dot(Vector3(12.99, 78.23, 37.72)) * 43.7),
		sin(s.dot(Vector3(39.35, 11.14, 83.16)) * 27.1),
		sin(s.dot(Vector3(73.16, 52.24, 9.15)) * 31.3))
	return v + n * amount


static func cone(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m


static func ball(radius: float, sides := 7, rings := 4) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = sides
	m.rings = rings
	return m


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func add(parent: Node3D, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node
