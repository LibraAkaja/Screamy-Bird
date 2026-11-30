extends Node2D

const PIPE_SCENE := preload("res://Pipe.tscn")
const SAVE_PATH := "user://highscore.cfg"
const START_SPAWN_TIME := 1.8   # seconds between pipes at the start
const MIN_SPAWN_TIME := 1.2     # constant spacing once the ramp ends
const RAMP_END_SCORE := 27      # score where the spacing stops changing
const BASE_SIZE := Vector2(480.0, 800.0)

var score := 0
var high_score := 0
var game_over := false
var started := false
var mic_enabled := true
var game_over_time := 0.0
var pulse_tween: Tween
var screen_h := 800.0

@onready var bird = $Bird
@onready var pipes = $Pipes
@onready var score_label = $CanvasLayer/ScoreLabel
@onready var message_label = $CanvasLayer/MessageLabel
@onready var title_label = $CanvasLayer/TitleLabel
@onready var prompt_label = $CanvasLayer/PromptLabel
@onready var volume_meter = $CanvasLayer/VolumeMeter

func _ready() -> void:
	load_high_score()
	randomize()
	get_window().size_changed.connect(update_layout)
	update_layout()
	
	$SpawnTimer.timeout.connect(spawn_pipe)
	bird.died.connect(end_game)
	score_label.text = "0"

	# Start screen: wait for the player to make a sound
	$SpawnTimer.stop()
	bird.alive = false
	message_label.text = ""
	title_label.text = "SCREAMY BIRD"

	# In a web browser, the mic can only start after the first click
	mic_enabled = not OS.has_feature("web")
	if mic_enabled:
		prompt_label.text = "Make a sound to start!"
	else:
		prompt_label.text = "Click to enable the microphone"
	start_prompt_pulse()
	
# Fit the game to the screen: tall screens get extra height, wide windows keep the bars
func update_layout() -> void:
	var window := get_window()
	var win_size := Vector2(window.size)
	if win_size.y / win_size.x > BASE_SIZE.y / BASE_SIZE.x:
		window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH
	else:
		window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

	var view := get_viewport_rect().size
	screen_h = view.y
	bird.floor_y = screen_h

	# Background covers the whole screen
	var bg := $Background as Sprite2D
	var tex := bg.texture.get_size()
	var s := maxf(view.x / tex.x, view.y / tex.y)
	bg.scale = Vector2(s, s)
	bg.position = view / 2.0

	# Keep text and the volume bar at the same relative spots
	title_label.position.y = screen_h * 0.175
	prompt_label.position.y = screen_h * 0.7
	volume_meter.position.y = screen_h - 40.0
	if not started:
		bird.position.y = screen_h / 2.0

func start_prompt_pulse() -> void:
	pulse_tween = create_tween().set_loops()
	pulse_tween.tween_property(prompt_label, "modulate:a", 0.3, 0.7)
	pulse_tween.tween_property(prompt_label, "modulate:a", 1.0, 0.7)

func start_game() -> void:
	started = true
	bird.alive = true
	pulse_tween.kill()
	var t := create_tween().set_parallel(true)
	t.tween_property(title_label, "modulate:a", 0.0, 0.4)
	t.tween_property(prompt_label, "modulate:a", 0.0, 0.4)
	spawn_pipe()
	$SpawnTimer.start()

func _process(_delta: float) -> void:
	volume_meter.value = bird.loudness

	if mic_enabled and not started and not game_over and bird.get_raw_loudness() > 0.6: # (Web:0.94) 
		start_game()

	# Restart by voice, after a 1.5 s delay so the shout that killed you doesn't trigger it
	if game_over and Time.get_ticks_msec() / 1000.0 - game_over_time > 1.5 and bird.get_raw_loudness() > 0.6:
		get_tree().reload_current_scene()

func spawn_pipe() -> void:
	if game_over:
		return
	var pipe = PIPE_SCENE.instantiate()
	pipe.position = Vector2(BASE_SIZE.x + 80.0, 0.0)
	pipe.screen_h = screen_h
	# Gaps stay near the middle of the screen, so difficulty is the same on any screen
	pipe.gap_y = randf_range(screen_h / 2.0 - 150.0, screen_h / 2.0 + 150.0)
	pipe.hit.connect(end_game)
	pipe.scored.connect(add_score)
	pipes.add_child(pipe)

func add_score() -> void:
	score += 1
	score_label.text = str(score)
	score_label.pivot_offset = score_label.size / 2.0
	score_label.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(score_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var t := minf(float(score) / RAMP_END_SCORE, 1.0)
	$SpawnTimer.wait_time = lerpf(START_SPAWN_TIME, MIN_SPAWN_TIME, t)
	$ScoreSound.play()

func end_game() -> void:
	if game_over:
		return
	game_over = true
	$HitSound.play()
	game_over_time = Time.get_ticks_msec() / 1000.0
	bird.alive = false
	$SpawnTimer.stop()
	for p in pipes.get_children():
		p.speed = 0.0

	if score > high_score:
		high_score = score
		save_high_score()

	message_label.text = "GAME OVER\nScore: %d\nBest: %d\n\nShout or tap to play again!" % [score, high_score]

	message_label.pivot_offset = message_label.size / 2.0
	message_label.modulate.a = 0.0
	message_label.scale = Vector2(0.6, 0.6)
	var t := create_tween().set_parallel(true)
	t.tween_property(message_label, "modulate:a", 1.0, 0.4)
	t.tween_property(message_label, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func load_high_score() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		high_score = cfg.get_value("game", "high_score", 0)

func save_high_score() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "high_score", high_score)
	cfg.save(SAVE_PATH)

func _unhandled_input(event: InputEvent) -> void:
	var is_click: bool = event is InputEventMouseButton and event.pressed
	var is_touch: bool = event is InputEventScreenTouch and event.pressed
	if not (is_click or is_touch):
		return

	if not mic_enabled:
		mic_enabled = true
		bird.start_mic()
		prompt_label.text = "Make a sound to start!"
	elif game_over:
		get_tree().reload_current_scene()
