extends Control

const LINES := [preload("res://assets/run/run1.png"), preload("res://assets/run/run2.png")]
const GLOWS := [preload("res://assets/run/run1glow.png"), preload("res://assets/run/run2glow.png")]

@export var player: CharacterBody3D
@export var response := 9.0
@export var released_hide_speed := 6.0
@export var glow_start_speed := 9.2
@export var glow_full_speed := 13.0

var _lines: TextureRect
var _glow: TextureRect
var intensity := 0.0
var glow_intensity := 0.0


func _ready() -> void:
	_glow = _layer()
	_lines = _layer()


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var travel := player.get_real_velocity()
	var speed := Vector2(travel.x, travel.z).length()
	var below_release_cutoff := speed < released_hide_speed and not Input.is_action_pressed("run")
	var active: bool = player.running_feedback or speed >= glow_start_speed
	var weight := 1.0 - exp(-response * delta)
	intensity = 0.0 if below_release_cutoff else lerpf(intensity, 1.0 if active else 0.0, weight)
	var glow_goal := smoothstep(glow_start_speed, glow_full_speed, speed) if active else 0.0
	glow_intensity = move_toward(glow_intensity, glow_goal, delta * 3.0)
	var frame := 0 if player.gait_phase < PI else 1
	_lines.texture = LINES[frame]
	_glow.texture = GLOWS[frame]
	_lines.modulate.a = intensity
	_glow.modulate.a = glow_intensity * intensity


func _layer() -> TextureRect:
	var layer := TextureRect.new()
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.modulate.a = 0.0
	return layer
