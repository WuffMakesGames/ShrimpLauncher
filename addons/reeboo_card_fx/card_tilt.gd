## REEBOO Card FX Kit - card feel for one card: fake 3D tilt toward the mouse (damped spring), hover pop, smooth return,
## lean into motion and a slow idle sway. Put it on a Sprite2D or TextureRect whose material is a REEBOO card shader
## (any .gdshader in addons/reeboo_card_fx/shaders). It writes the shader parameters tilt, hover and card_size.
## Copyright (c) 2026 REEBOO Labs. See LICENSE.txt.
class_name ReebooCardTilt
extends CanvasItem

## The mouse entered the card (AUTO) or set_hovered(true) was called (EXTERNAL).
signal hovered
signal unhovered
## Left mouse button pressed while the card is hovered.
signal pressed

enum HoverMode {
	AUTO,      ## the card tests the mouse against its own rectangle
	EXTERNAL,  ## something else (ReebooHandFan, your code) calls set_hovered()
	OFF,       ## never hovered; tilt only from set_tilt_target(), motion lean and idle sway
}

@export var hover_mode := HoverMode.AUTO
## Duplicate the ShaderMaterial in _ready so every card tilts on its own (canvas_item shaders have no per-instance uniforms).
@export var make_material_unique := true

@export_group("Tilt")
## How far the card follows the mouse (1 = the shader's max_tilt_deg at the card edge).
@export_range(0.0, 2.0, 0.01) var tilt_amount := 1.0
## Spring stiffness: higher = snappier.
@export_range(1.0, 600.0, 1.0) var stiffness := 180.0
## Spring damping: lower = more wobble on release.
@export_range(0.0, 60.0, 0.5) var damping := 13.0
## Lean into movement (cards being dragged or dealt tip toward where they go).
@export_range(0.0, 2.0, 0.01) var motion_lean := 0.35
## Speed (pixels per second) that gives a full lean.
@export_range(100.0, 5000.0, 10.0) var lean_speed := 1400.0
## Slow sway while the card is not hovered (0 = still).
@export_range(0.0, 0.5, 0.005) var idle_sway := 0.05
@export_range(0.0, 4.0, 0.01) var idle_sway_speed := 0.7

@export_group("Hover")
## Scale while hovered (1 = no pop). Set animate_scale off when a layout script (ReebooHandFan) owns the scale.
@export_range(1.0, 1.5, 0.005) var hover_scale := 1.07
@export var animate_scale := true
@export_range(0.01, 1.0, 0.01) var hover_time := 0.18
@export_range(0.01, 1.0, 0.01) var return_time := 0.28
## How fast the shader's hover highlight fades in and out (per second).
@export_range(0.5, 30.0, 0.5) var highlight_speed := 10.0

## Current tilt sent to the shader (-1..1 per axis; read only).
var tilt := Vector2.ZERO
var is_hovered := false

var _vel := Vector2.ZERO
var _hover_amt := 0.0
var _base_scale := Vector2.ONE
var _last_pos := Vector2.ZERO
var _speed := Vector2.ZERO
var _override_target := Vector2.ZERO
var _has_override := false
var _time := 0.0
var _scale_tween: Tween
var _phase := 0.0


func _ready() -> void:
	if make_material_unique and material is ShaderMaterial:
		material = material.duplicate()
	_base_scale = get("scale")
	_last_pos = _global_pos()
	_phase = randf() * TAU
	if _node() is Control:
		var c := _node() as Control
		c.pivot_offset = c.size * 0.5
		c.resized.connect(_update_card_size)
	_update_card_size()


## Card rectangle in local coordinates (unscaled), used for the hover test and the tilt direction.
func get_card_rect() -> Rect2:
	if _node() is Sprite2D:
		return (_node() as Sprite2D).get_rect()
	if _node() is Control:
		return Rect2(Vector2.ZERO, (_node() as Control).size)
	return Rect2(-Vector2(50, 70), Vector2(100, 140))


## Hover from outside (HoverMode.EXTERNAL), e.g. by ReebooHandFan.
func set_hovered(on: bool) -> void:
	if on == is_hovered:
		return
	is_hovered = on
	if on:
		hovered.emit()
	else:
		unhovered.emit()
	if animate_scale:
		_tween_scale(_base_scale * (hover_scale if on else 1.0), hover_time if on else return_time, on)


## Drive the tilt yourself (-1..1 per axis), e.g. from a gamepad stick or a scripted showcase. clear_tilt_target() gives it back.
func set_tilt_target(t: Vector2) -> void:
	_override_target = t
	_has_override = true


func clear_tilt_target() -> void:
	_has_override = false


## Quick scale punch (play, hit, buff). Strength 0.1 = +10 %.
func pulse(strength := 0.12) -> void:
	if not animate_scale:
		return
	var target: Vector2 = _base_scale * (hover_scale if is_hovered else 1.0)
	set("scale", target * (1.0 + strength))
	_tween_scale(target, 0.35, true, Tween.TRANS_ELASTIC)


## Kick the spring (e.g. when a card lands): adds velocity to the tilt.
func nudge(impulse: Vector2) -> void:
	_vel += impulse


## Change the resting scale (the hover scale is relative to it).
func set_base_scale(s: Vector2) -> void:
	_base_scale = s
	if animate_scale:
		set("scale", s * (hover_scale if is_hovered else 1.0))


func _process(delta: float) -> void:
	var dt := minf(delta, 1.0 / 30.0)
	_time += dt
	
	# Get hover
	var rect := get_card_rect()
	var mouse := get_local_mouse_position()
	if hover_mode == HoverMode.AUTO:
		set_hovered(is_visible_in_tree()
			and get_window().has_focus()
			and get_viewport_rect().has_point(get_global_mouse_position()) and rect.has_point(mouse))
	
	# Get target
	var target := Vector2.ZERO
	if _has_override:
		target = _override_target
	elif is_hovered and hover_mode != HoverMode.OFF:
		var rel := (mouse - rect.get_center()) / (rect.size * 0.5)
		target = rel.clamp(Vector2(-1, -1), Vector2(1, 1)) * tilt_amount
	else:
		target = Vector2(sin(_time * idle_sway_speed + _phase), cos(_time * idle_sway_speed * 0.77 + _phase * 1.3)) * idle_sway
	
	# lean into motion
	var gp := _global_pos()
	var v := (gp - _last_pos) / maxf(dt, 0.0001)
	_last_pos = gp
	_speed = _speed.lerp(v, 1.0 - exp(-12.0 * dt))
	target += Vector2(_speed.x, -_speed.y * 0.5) / lean_speed * motion_lean
	target = target.clamp(Vector2(-1.4, -1.4), Vector2(1.4, 1.4))
	# damped spring toward the target
	var acc := (target - tilt) * stiffness - _vel * damping
	_vel += acc * dt
	tilt += _vel * dt
	_hover_amt = move_toward(_hover_amt, 1.0 if is_hovered else 0.0, highlight_speed * dt)
	if material is ShaderMaterial:
		var m := material as ShaderMaterial
		m.set_shader_parameter("tilt", tilt)
		m.set_shader_parameter("hover", _hover_amt)


func _input(event: InputEvent) -> void:
	if is_hovered and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()


func _update_card_size() -> void:
	if not material is ShaderMaterial:
		return
	var sz := Vector2.ZERO
	if _node() is Sprite2D:
		var s := _node() as Sprite2D
		if s.texture:
			sz = s.region_rect.size if s.region_enabled else s.texture.get_size()
	elif _node() is Control:
		sz = (_node() as Control).size
		(_node() as Control).pivot_offset = sz * 0.5
	(material as ShaderMaterial).set_shader_parameter("card_size", sz)


func _global_pos() -> Vector2:
	if _node() is Node2D:
		return (_node() as Node2D).global_position
	if _node() is Control:
		return (_node() as Control).global_position
	return Vector2.ZERO


func _tween_scale(to: Vector2, time: float, pop: bool, trans := Tween.TRANS_BACK) -> void:
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", to, time).set_trans(trans if pop else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _node() -> CanvasItem:
	return self
