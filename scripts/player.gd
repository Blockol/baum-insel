class_name Player
extends CharacterBody3D
## Eine Spielfigur. Lokal gesteuert oder aus Netzwerkdaten nachgeführt.

const SPEED := 5.0
const JUMP := 6.5
const GRAVITY := 18.0

var is_local := false
var hue := 0.0
var player_name := ""
var target_pos := Vector3.ZERO
var target_yaw := 0.0
var moving := false

var _model := Node3D.new()
var _legs: Array[MeshInstance3D] = []
var _label := Label3D.new()
var _walk := 0.0


func setup(local: bool, new_name: String, new_hue: float) -> void:
	is_local = local
	hue = new_hue
	player_name = new_name
	add_child(_model)
	var shirt := Color.from_hsv(hue, 0.65, 0.9)
	var dark := Color.from_hsv(hue, 0.6, 0.4)
	LowPoly.add(_model, LowPoly.flat(LowPoly.cone(0.2, 0.36, 0.75, 6), shirt), Vector3(0, 0.77, 0))
	LowPoly.add(_model, LowPoly.flat(LowPoly.ball(0.28), Color(1.0, 0.82, 0.66)), Vector3(0, 1.36, 0))
	LowPoly.add(_model, LowPoly.flat(LowPoly.cone(0.0, 0.32, 0.4, 6), dark), Vector3(0, 1.72, 0))
	for x: float in [-0.1, 0.1]:
		LowPoly.add(_model, LowPoly.flat(LowPoly.box(Vector3(0.06, 0.08, 0.05)), Color(0.12, 0.12, 0.15)), Vector3(x, 1.4, -0.26))
	for x: float in [-0.15, 0.15]:
		_legs.append(LowPoly.add(_model, LowPoly.flat(LowPoly.box(Vector3(0.18, 0.4, 0.22)), dark), Vector3(x, 0.2, 0)))
	# Nur die eigene Figur kollidiert, andere Spieler blockieren nicht.
	collision_layer = 0
	collision_mask = 1 if local else 0
	if local:
		var shape := CapsuleShape3D.new()
		shape.radius = 0.32
		shape.height = 1.7
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position.y = 0.85
		add_child(col)
	_label.text = new_name
	_label.position.y = 2.2
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 48
	_label.outline_size = 14
	_label.pixel_size = 0.006
	add_child(_label)


## direction ist die gewünschte Laufrichtung in Weltkoordinaten.
func walk(direction: Vector3, jump: bool, delta: float) -> void:
	velocity.x = move_toward(velocity.x, direction.x * SPEED, 40.0 * delta)
	velocity.z = move_toward(velocity.z, direction.z * SPEED, 40.0 * delta)
	if is_on_floor():
		if jump:
			velocity.y = JUMP
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	moving = direction.length() > 0.1
	if moving:
		target_yaw = atan2(-direction.x, -direction.z)


func _process(delta: float) -> void:
	if not is_local:
		if position.distance_to(target_pos) > 6.0:
			position = target_pos
		position = position.lerp(target_pos, 1.0 - exp(-14.0 * delta))
	_model.rotation.y = lerp_angle(_model.rotation.y, target_yaw, 1.0 - exp(-14.0 * delta))
	_walk += delta * 11.0
	var swing := sin(_walk) * 0.7 if moving else 0.0
	for i in 2:
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, swing if i == 0 else -swing, 1.0 - exp(-18.0 * delta))
