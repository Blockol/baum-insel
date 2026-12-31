extends Node3D
## Menü, Kamera, Spieler und Abgleich mit dem Netzwerkteil in web/net.js.

const SEND_INTERVAL := 1.0 / 15.0
const CODE_LENGTH := 4

var net: JavaScriptObject
var me: Player
var others: Dictionary[String, Player] = {}
var ping := 0

var _yaw := 0.6
var _pitch := -0.35
var _send_timer := 0.0
var _hud_timer := 0.0
var _camera := Camera3D.new()
var _menu := PanelContainer.new()
var _name_edit := LineEdit.new()
var _code_edit := LineEdit.new()
var _host_button := Button.new()
var _join_button := Button.new()
var _status := Label.new()
var _hud := VBoxContainer.new()
var _info := Label.new()
var _copy_button := Button.new()


func _ready() -> void:
	add_child(World.new())
	_camera.fov = 65
	add_child(_camera)
	_build_ui()
	if OS.has_feature("web"):
		net = JavaScriptBridge.get_interface("Net")
		_code_edit.text = str(net.roomFromUrl())
		if _code_edit.text != "":
			_status.text = "Einladung erkannt: einfach auf Beitreten klicken."


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.17, 0.2, 0.88)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(28)
	_menu.add_theme_stylebox_override("panel", style)
	center.add_child(_menu)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 380
	box.add_theme_constant_override("separation", 14)
	_menu.add_child(box)

	var title := Label.new()
	title.text = "Baum-Insel"
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_name_edit.placeholder_text = "Dein Name"
	_name_edit.max_length = 16
	box.add_child(_name_edit)
	_host_button.text = "Neuen Raum erstellen"
	_host_button.pressed.connect(_on_host)
	box.add_child(_host_button)
	var row := HBoxContainer.new()
	box.add_child(row)
	_code_edit.placeholder_text = "Raumcode"
	_code_edit.max_length = CODE_LENGTH
	_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code_edit.text_submitted.connect(func(_t: String) -> void: _on_join())
	row.add_child(_code_edit)
	_join_button.text = "Beitreten"
	_join_button.pressed.connect(_on_join)
	row.add_child(_join_button)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status)
	for c: Control in [_name_edit, _host_button, _code_edit, _join_button]:
		c.add_theme_font_size_override("font_size", 22)
		c.custom_minimum_size.y = 46
		for state: String in ["normal", "hover", "pressed", "disabled", "read_only"]:
			var padded := c.get_theme_stylebox(state).duplicate() as StyleBox if c.has_theme_stylebox(state) else null
			if padded:
				padded.content_margin_left = 14
				padded.content_margin_right = 14
				c.add_theme_stylebox_override(state, padded)

	_hud.position = Vector2(18, 14)
	_hud.visible = false
	layer.add_child(_hud)
	_info.add_theme_font_size_override("font_size", 20)
	_info.add_theme_constant_override("outline_size", 6)
	_info.add_theme_color_override("font_outline_color", Color(0.1, 0.17, 0.2))
	_hud.add_child(_info)
	_copy_button.text = "Einladungslink kopieren"
	_copy_button.focus_mode = Control.FOCUS_NONE
	_copy_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_copy_button.pressed.connect(_on_copy)
	_hud.add_child(_copy_button)


func _on_host() -> void:
	if net == null:
		_enter()
		return
	_set_busy(true, "Raum wird erstellt …")
	net.host()


func _on_join() -> void:
	var code := _code_edit.text.strip_edges().to_upper()
	if code.length() != CODE_LENGTH:
		_status.text = "Der Raumcode hat %d Zeichen." % CODE_LENGTH
		return
	if net == null:
		_status.text = "Mehrspieler gibt es nur im Browser."
		return
	_set_busy(true, "Verbinde mit Raum %s …" % code)
	net.join(code)


func _on_copy() -> void:
	if net:
		net.copyLink()
		_copy_button.text = "Link kopiert"
		await get_tree().create_timer(2.0).timeout
		_copy_button.text = "Einladungslink kopieren"


func _set_busy(busy: bool, text: String) -> void:
	_host_button.disabled = busy
	_join_button.disabled = busy
	_status.text = text


func _enter() -> void:
	if me:
		return
	var player_name := _name_edit.text.strip_edges()
	if player_name == "":
		player_name = "Gast %d" % randi_range(10, 99)
	me = Player.new()
	me.setup(true, player_name, randf())
	add_child(me)
	_respawn()
	get_viewport().gui_release_focus()
	_menu.visible = false
	_hud.visible = true
	_set_busy(false, "")


func _leave(reason: String) -> void:
	for id: String in others.keys():
		_remove(id)
	if me:
		me.queue_free()
		me = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_menu.visible = true
	_hud.visible = false
	_set_busy(false, reason)


func _respawn() -> void:
	var angle := randf() * TAU
	me.position = Vector3(cos(angle) * 4.0, 1.0, sin(angle) * 4.0)
	me.velocity = Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if me == null:
		return
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * 0.004
		_pitch = clampf(_pitch - event.relative.y * 0.004, -1.2, 0.1)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	if net:
		_receive()
	if me == null:
		_yaw += delta * 0.12
		_place_camera(Vector3(0, 2.2, 0), 15.0)
		return

	var input := Vector2(
		_axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT),
		_axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN)).limit_length()
	var direction := Vector3(input.x, 0, input.y).rotated(Vector3.UP, _yaw)
	me.walk(direction, Input.is_physical_key_pressed(KEY_SPACE), minf(delta, 0.05))
	if me.position.y < -4.0:
		_respawn()
	_place_camera(me.position + Vector3(0, 1.5, 0), 6.5)

	_send_timer -= delta
	if net and _send_timer <= 0.0:
		_send_timer = SEND_INTERVAL
		net.send(JSON.stringify({
			"n": me.player_name, "h": snappedf(me.hue, 0.001),
			"x": snappedf(me.position.x, 0.01), "y": snappedf(me.position.y, 0.01), "z": snappedf(me.position.z, 0.01),
			"r": snappedf(me.target_yaw, 0.01), "m": me.moving}))
	_hud_timer -= delta
	if _hud_timer <= 0.0:
		_hud_timer = 0.25
		var room := str(net.room) if net else "offline"
		_info.text = "Raum %s   Spieler %d   %d FPS   Ping %d ms\nWASD laufen, Leertaste springen, Klick für Maussicht, Esc löst die Maus" % [
			room, others.size() + 1, Engine.get_frames_per_second(), ping]


func _axis(neg: Key, neg2: Key, pos: Key, pos2: Key) -> float:
	var value := 0.0
	if Input.is_physical_key_pressed(neg) or Input.is_physical_key_pressed(neg2):
		value -= 1.0
	if Input.is_physical_key_pressed(pos) or Input.is_physical_key_pressed(pos2):
		value += 1.0
	return value


func _place_camera(focus: Vector3, distance: float) -> void:
	var offset := Vector3(0, 0, distance).rotated(Vector3.RIGHT, _pitch).rotated(Vector3.UP, _yaw)
	var pos := focus + offset
	pos.y = maxf(pos.y, 0.3)
	_camera.look_at_from_position(pos, focus)


func _receive() -> void:
	var raw := str(net.poll())
	if raw == "[]":
		return
	var events: Variant = JSON.parse_string(raw)
	if not events is Array:
		return
	for e: Variant in events:
		if not e is Dictionary:
			continue
		match str(e.get("t")):
			"ready":
				_enter()
			"error":
				_leave(str(e.get("text")))
			"ping":
				ping = int(e.get("ms", 0))
			"leave":
				_remove(str(e.get("id")))
			"state":
				if me and e.get("s") is Dictionary:
					_apply_state(str(e.get("id")), e["s"])


## Daten kommen von fremden Browsern, deshalb wird alles geprüft.
func _apply_state(id: String, s: Dictionary) -> void:
	for key: String in ["x", "y", "z", "r", "h"]:
		if not s.get(key) is float or not is_finite(s[key]):
			return
	var pos := Vector3(s["x"], s["y"], s["z"]).clampf(-50.0, 50.0)
	if not others.has(id):
		var p := Player.new()
		p.setup(false, str(s.get("n", "Gast")).left(16), clampf(s["h"], 0.0, 1.0))
		p.position = pos
		add_child(p)
		others[id] = p
	var other := others[id]
	other.target_pos = pos
	other.target_yaw = s["r"]
	other.moving = s.get("m") == true


func _remove(id: String) -> void:
	if others.has(id):
		others[id].queue_free()
		others.erase(id)
