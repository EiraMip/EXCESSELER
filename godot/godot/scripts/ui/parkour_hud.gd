extends CanvasLayer

const Player := preload("res://scripts/player.gd")
const EVENTS := {&"ledge_grab": "Хват двумя руками", &"ledge_climb": "Подтягивание", &"coast_stop": "Финальный шаг", &"landing_roll": "Перекат с разгоном", &"dash": "Рывок", &"jump": "Прыжок", &"wall_jump": "Прыжок от стены",
	&"land": "Приземление", &"rhythm": "Разгон A/D", &"exhausted": "Стамина исчерпана"}
@onready var player: Player = $"../Player"
@onready var panel: PanelContainer = $Debug
@onready var log_label: Label = $Debug/Readout
@onready var cross: TextureRect = $Crosshair
@onready var meter: ProgressBar = $Stamina
@onready var brake_indicator: Label = $BrakeIndicator
const CROSS_FRAMES := [0.0, -35.0, 0.0, 35.0]
const CROSS_SIZE := 20.0
const CROSS_SIDE_SIZE := 17.0
const CROSS_TEXTURE := preload("res://assets/parkour/crestic1.png")
const BUBBLE_TEXTURE := preload("res://assets/parkour/bublenot.png")
const DROP_TO_HAND_RATIO := 1.0 / 3.0
# The solid part of the PNG spans about 136 of its 256 pixels.
const DROP_CONTENT_WIDTH := 136.0 / 256.0
const GRIP_TEXTURE := preload("res://assets/parkour/point.png")
var _fatigue_effects: CanvasLayer
var _grip_marker: Sprite3D
var _drift := Vector2.ZERO
var _previous_speed := 0.0
var _acceleration := 0.0
var history := PackedStringArray()
var state := ""
var _elapsed := 0.0
var _ready_last := false


func _ready() -> void:
	process_physics_priority = 10
	meter.max_value = player.stamina_max
	meter.value = player.stamina
	player.maneuver.connect(_on_maneuver)
	cross.texture = CROSS_TEXTURE
	cross.pivot_offset = cross.size * 0.5
	_fatigue_effects = CanvasLayer.new()
	_fatigue_effects.name = "FatigueEffects"
	_fatigue_effects.layer = 3 # Above the first-person hands on layer 2.
	add_child(_fatigue_effects)
	player.hand_tired.connect(_on_hand_tired)
	_grip_marker = Sprite3D.new()
	_grip_marker.texture = GRIP_TEXTURE
	_grip_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_grip_marker.pixel_size = 0.00085
	_grip_marker.hide()
	player.add_child.call_deferred(_grip_marker)
	var backdrop := StyleBoxFlat.new()
	backdrop.bg_color = Color(0.10, 0.08, 0.13, 0.87)
	backdrop.set_corner_radius_all(5)
	for edge in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		backdrop.set_content_margin(edge, 10)
	panel.add_theme_stylebox_override("panel", backdrop)


func _process(delta: float) -> void:
	var local := player.global_basis.inverse() * player.velocity
	var drift_target := Vector2(-local.x, local.z * 0.20).limit_length(10.0) * clampf(_acceleration / 8.0, 0.0, 1.0)
	_drift = _drift.lerp(drift_target, 1.0 - exp(-6.0 * delta))
	var angle: float = CROSS_FRAMES[player.presentation_frame]
	var half_size := (CROSS_SIZE if angle == 0.0 else CROSS_SIDE_SIZE) * 0.5
	cross.offset_left = -half_size + _drift.x
	cross.offset_right = half_size + _drift.x
	cross.offset_top = -half_size + _drift.y
	cross.offset_bottom = half_size + _drift.y
	cross.pivot_offset = Vector2.ONE * half_size
	cross.rotation_degrees = angle
	if _grip_marker.is_inside_tree():
		_grip_marker.visible = player.wall.active
		if player.wall.active:
			_grip_marker.global_position = player.wall.point + player.wall.normal * 0.018


func _on_hand_tired(side: int) -> void:
	var hand := player.camera.get_node("FirstPersonHands/" + ("LeftHand" if side < 0 else "RightHand")) as Node3D
	var bubble := TextureRect.new()
	bubble.texture = BUBBLE_TEXTURE
	bubble.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tip := player.camera.unproject_position(hand.get_node("GripAnchor").global_position)
	var frame := get_viewport().get_visible_rect()
	var screen_edge := frame.position.x if side < 0 else frame.end.x
	# The outer end of the hand is cropped by the screen edge.
	var hand_span := clampf((screen_edge - tip.x) * side, frame.size.x * 0.08, frame.size.x * 0.42)
	var diameter := minf(hand_span * DROP_TO_HAND_RATIO / DROP_CONTENT_WIDTH, frame.size.y * 0.72)
	bubble.size = Vector2.ONE * diameter
	var visible_centers := frame.grow(-diameter * 0.5)
	bubble.position = tip.clamp(visible_centers.position, visible_centers.end) - bubble.size * 0.5
	_fatigue_effects.add_child(bubble)
	var fall := create_tween().set_parallel()
	fall.tween_property(bubble, "position", bubble.position + Vector2(side * 20, 135), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(bubble, "modulate:a", 0.0, 0.7)
	fall.chain().tween_callback(bubble.queue_free)
	_record("Устала левая рука" if side < 0 else "Устала правая рука")


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F3 and event.pressed and not event.echo:
		panel.visible = not panel.visible
		get_viewport().set_input_as_handled()


func _on_maneuver(event: StringName) -> void:
	_record(EVENTS[event])


func _record(label: String) -> void:
	history.insert(0, "%5.1f с   %s" % [_elapsed, label])
	if history.size() > 5:
		history.resize(5)


func _state(speed: float) -> String:
	if player.ledge.active:
		return "Подтягивание" if player.ledge.climbing else "На уступе · Пробел"
	if player.wall.active:
		if player.wall.elapsed > player.hang_duration:
			return "Спуск по стене"
		return "Зацеп слева" if player.wall.side < 0 else "Зацеп справа"
	if player.braking:
		return "Торможение"
	if player.air_rolling:
		return "Перекат в воздухе"
	if player.sliding:
		return "Подкат" if player.is_on_floor() else "Подкат в воздухе"
	if not player.is_on_floor():
		return "Подъём" if player.velocity.y > 0.0 else "Падение"
	if player.low_profile:
		return "Крадущийся шаг" if speed > 0.1 else "Присед"
	if player.running_feedback:
		return "Бег"
	return "Шаг" if speed > 0.1 else "Покой"


func _physics_process(delta: float) -> void:
	_elapsed += delta
	var tenths := ceili(player.brake_cooldown_left * 10.0 - 0.00001)
	brake_indicator.text = "ТОРМОЗ · %.1f с" % (tenths / 10.0) if tenths > 0 else "ТОРМОЗ · ГОТОВ"
	meter.value = player.stamina
	var v := player.get_real_velocity()
	var speed := 0.0 if player.ledge.active else Vector2(v.x, v.z).length()
	_acceleration = lerpf(_acceleration, (speed - _previous_speed) / delta, 1.0 - exp(-8.0 * delta))
	_previous_speed = speed
	var current := _state(speed)
	if current != state:
		state = current
		_record(state)
	if player.push_ready and not _ready_last:
		_record("Рывок готов: Shift")
	_ready_last = player.push_ready
	cross.scale = Vector2.ONE * (1.9 if player.push_ready else 1.0)
	if panel.visible:
		log_label.text = "ПАРКУР   ·   F3\n%s   |   %.1f м/с\n%s" % [state, speed, "\n".join(history)]
