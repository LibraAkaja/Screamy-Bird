extends CharacterBody2D

signal died

# Voice maps to a target vertical speed: quiet = fall, medium = hover, loud = climb
const FALL_SPEED := 332.0     # speed when silent 380
const CLIMB_SPEED := 332.0    # speed at full loudness 380
const UP_ACCEL := 2400.0      # how fast the bird can turn upward (recovery)
const DOWN_ACCEL := 1000.0    # how fast it sinks when you go quiet

# Loudness range in decibels that gets mapped to 0..1
var db_quiet := -53.0   # at or below this = silence
var db_loud := -8.0    # at or above this = full climb  (Web:-4.0) (Desktop:-8.0)

var loudness := 0.0         # smoothed 0..1
var raw_loudness := 0.0     # instant 0..1
var alive := true
var floor_y := 800.0

const MIC_PERMISSION := "android.permission.RECORD_AUDIO"

func _ready() -> void:
	if OS.get_name() == "Android":
		if MIC_PERMISSION in OS.get_granted_permissions():
			start_mic()
		else:
			get_tree().on_request_permissions_result.connect(_on_permission_result)
			OS.request_permissions()
	elif not OS.has_feature("web"):
		start_mic()

func _on_permission_result(permission: String, granted: bool) -> void:
	if permission == MIC_PERMISSION and granted:
		start_mic()

func start_mic() -> void:
	AudioServer.set_input_device_active(true)

func _process(_delta: float) -> void:
	var frame_count := AudioServer.get_input_frames_available()
	if frame_count <= 0:
		return

	var samples := AudioServer.get_input_frames(frame_count)
	if samples.is_empty():
		return

	var peak := 0.0
	for sample in samples:
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))

	var db := -200.0
	if peak > 0.000001:
		db = linear_to_db(peak)

	raw_loudness = clampf(inverse_lerp(db_quiet, db_loud, db), 0.0, 1.0)

func get_raw_loudness() -> float:
	return raw_loudness

func _physics_process(delta: float) -> void:
	var smoothing := 20.0 if raw_loudness > loudness else 5.0
	loudness = lerpf(loudness, raw_loudness, clampf(smoothing * delta, 0.0, 1.0))

	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.speed_scale = 0.5 + loudness * 2.5

	if not alive:
		return

	var target := lerpf(FALL_SPEED, -CLIMB_SPEED, loudness)
	var rate := UP_ACCEL if target < velocity.y else DOWN_ACCEL
	velocity.y = move_toward(velocity.y, target, rate * delta)
	move_and_slide()

	rotation = clampf(velocity.y / 800.0, -0.5, 0.9)

	# Die at the top or bottom edge of the screen
	if position.y > floor_y or position.y < 0:
		die()

func die() -> void:
	if alive:
		alive = false
		if has_node("AnimatedSprite2D"):
			$AnimatedSprite2D.stop()
		died.emit()
