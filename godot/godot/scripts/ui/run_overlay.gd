extends Control

const STARS := [preload("res://assets/effects/stars1.png"), preload("res://assets/effects/stars2.png"), preload("res://assets/effects/stars3.png")]
const VIGNETTES := [preload("res://assets/effects/ui2f.png"), preload("res://assets/effects/ui22f.png")]

@export var player: CharacterBody3D
@export var response := 9.0
@export var vignette_start_speed := 6.0
@export var vignette_full_speed := 45.0
@export var star_speed := 30.0
@export var maneuver_star_duration := 1.0

var _stars: TextureRect
var _vignette: TextureRect
var _art_time := 0.0
var _maneuver_remaining := 0.0
var star_intensity := 0.0
var vignette_intensity := 0.0


func _ready() -> void:
	_vignette = _layer()
	_stars = _layer()
	if is_instance_valid(player):
		player.maneuver.connect(_on_maneuver)


func _on_maneuver(event: StringName) -> void:
	if event == &"wall_jump" or event == &"landing_roll":
		_maneuver_remaining = maneuver_star_duration


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var travel := player.get_real_velocity()
	_update_effects(Vector2(travel.x, travel.z).length(), player.air_rolling or player._roll_follow_through > 0.0, delta)


func _update_effects(speed: float, rolling: bool, delta: float) -> void:
	_art_time = fposmod(_art_time + delta, 6.0)
	var active := speed > star_speed or rolling or _maneuver_remaining > 0.0
	_maneuver_remaining = maxf(0.0, _maneuver_remaining - delta)
	var weight := 1.0 - exp(-response * delta)
	star_intensity = lerpf(star_intensity, 1.0 if active else 0.0, weight)
	var goal := smoothstep(vignette_start_speed, maxf(vignette_start_speed + 0.01, vignette_full_speed), speed)
	vignette_intensity = lerpf(vignette_intensity, goal, weight)
	_stars.texture = STARS[int(_art_time) % STARS.size()]
	_vignette.texture = VIGNETTES[int(_art_time) % VIGNETTES.size()]
	_stars.modulate.a = star_intensity
	_vignette.modulate.a = vignette_intensity


func _layer() -> TextureRect:
	var layer := TextureRect.new()
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.modulate.a = 0.0
	return layer
