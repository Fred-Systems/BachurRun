class_name Player
extends Node3D

signal jumped
signal slid
signal landed

const LANE_X := [-2.2, 0.0, 2.2]

var lane: int = 1
var target_x: float = 0.0
var y: float = 0.0
var vy: float = 0.0
var sliding: bool = false
var slide_timer: float = 0.0
var invuln: float = 0.0
var jump_scale: float = 1.0
var run_time: float = 0.0
var on_bus: Dictionary = {}
var on_zip: bool = false
var zip_y: float = 3.6
var avatar: Node3D
var _arm_l: MeshInstance3D
var _arm_r: MeshInstance3D
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D

func setup(character: Dictionary, outfit: Dictionary, jump_level: int) -> void:
	for child in get_children():
		child.queue_free()
	avatar = MeshFactory.make_character(int(character["id"]), false, outfit)
	avatar.rotation.y = PI
	add_child(avatar)
	_arm_l = avatar.get_meta("arm_l")
	_arm_r = avatar.get_meta("arm_r")
	_leg_l = avatar.get_meta("leg_l")
	_leg_r = avatar.get_meta("leg_r")
	jump_scale = 1.0 + float(character["jump"]) - 1.0 + float(jump_level) * 0.09
	lane = 1
	target_x = LANE_X[lane]
	y = 0.0
	vy = 0.0
	sliding = false
	slide_timer = 0.0
	invuln = 0.0
	on_bus = {}
	on_zip = false
	position = Vector3(target_x, 0, 0)

func move_lane(dir: int) -> void:
	var next := clampi(lane + dir, 0, 2)
	if next != lane:
		lane = next
		target_x = LANE_X[lane]

func jump() -> void:
	if y <= 0.01 and not sliding:
		vy = 10.6 * jump_scale
		y = 0.02
		jumped.emit()

func slide() -> void:
	if y > 0.1:
		vy = minf(vy, -4.0)
		return
	if not sliding:
		sliding = true
		slide_timer = 0.72
		slid.emit()

func release_zip() -> void:
	on_zip = false

func force_jump() -> void:
	vy = 11.0 * jump_scale
	y = maxf(y, 0.05)

func is_hit_invulnerable() -> bool:
	return invuln > 0.0

func get_x() -> float:
	return position.x

func get_y() -> float:
	return y

func update(delta: float, speed_factor: float) -> void:
	position.x = lerpf(position.x, target_x, clampf(delta * 12.0, 0.0, 1.0))
	if on_zip:
		y = zip_y
		vy = 0.0
	elif not on_bus.is_empty():
		y = float(on_bus.get("roof_y", y))
		vy = 0.0
	elif y > 0.0 or vy > 0.0:
		vy -= 21.0 * delta
		y += vy * delta
		if y <= 0.0:
			y = 0.0
			vy = 0.0
			landed.emit()
	position.y = y
	invuln = maxf(0.0, invuln - delta)
	if sliding:
		slide_timer -= delta
		if slide_timer <= 0.0:
			sliding = false
	if avatar != null:
		var target_scale := 0.5 if sliding else 1.0
		avatar.scale.y = lerpf(avatar.scale.y, target_scale, clampf(delta * 16.0, 0.0, 1.0))
		avatar.rotation.x = lerpf(avatar.rotation.x, -0.35 if sliding else 0.0, clampf(delta * 12.0, 0.0, 1.0))
		avatar.visible = invuln <= 0.0 or fmod(invuln, 0.2) < 0.1
		run_time += delta * (6.0 + speed_factor * 4.0)
		var swing := sin(run_time) * 0.75
		if not sliding:
			if _arm_l: _arm_l.rotation.x = swing
			if _arm_r: _arm_r.rotation.x = -swing
			if _leg_l: _leg_l.rotation.x = -swing * 0.8
			if _leg_r: _leg_r.rotation.x = swing * 0.8
		else:
			if _arm_l: _arm_l.rotation.x = -1.0
			if _arm_r: _arm_r.rotation.x = -1.0
			if _leg_l: _leg_l.rotation.x = 0.3
			if _leg_r: _leg_r.rotation.x = -0.3
