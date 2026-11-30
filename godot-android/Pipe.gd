extends Node2D

signal hit
signal scored

const GAP := 230.0
const PIPE_H := 455.0       # on-screen height of the pipe sprite
const PIPE_W := 72.0        # hitbox width
const CAP_MARGIN := 16.0    # empty margin at the cap end of the image

var speed := 200.0
var gap_y := 400.0
var screen_h := 800.0       # set by Main.gd before the pipe is added

func _ready() -> void:
	$TopPipe.position.y = gap_y - GAP / 2.0 - PIPE_H / 2.0
	$BottomPipe.position.y = gap_y + GAP / 2.0 + PIPE_H / 2.0

	# How far each pipe must be extended to reach the screen edges
	var bottom_ext := maxf(0.0, screen_h + 50.0 - (gap_y + GAP / 2.0 + PIPE_H))
	var top_ext := maxf(0.0, (gap_y - GAP / 2.0 - PIPE_H) + 50.0)
	_extend($BottomPipe, 1.0, bottom_ext)
	_extend($TopPipe, -1.0, top_ext)

	# Score zone spans the full screen height
	var zone := RectangleShape2D.new()
	zone.size = Vector2(10.0, screen_h + 200.0)
	$ScoreZone/CollisionShape2D.shape = zone
	$ScoreZone.position.y = screen_h / 2.0

	$TopPipe.body_entered.connect(_on_hit)
	$BottomPipe.body_entered.connect(_on_hit)
	$ScoreZone.body_entered.connect(_on_score)

# dir = 1 for the bottom pipe (extends downward), -1 for the top pipe (extends upward)
func _extend(pipe: Node2D, dir: float, ext: float) -> void:
	var sprite := pipe.get_node("Sprite2D") as Sprite2D

	# Hitbox: from the visible cap edge to the far end, including the extension
	var near := -dir * (PIPE_H / 2.0 - CAP_MARGIN)
	var far := dir * (PIPE_H / 2.0 + ext)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(PIPE_W, absf(far - near))
	var col := pipe.get_node("CollisionShape2D") as CollisionShape2D
	col.shape = shape
	col.position = Vector2(0.0, (near + far) / 2.0)

	# Visual: a stretched strip of plain pipe body continuing past the sprite
	if ext > 0.0:
		var strip := Sprite2D.new()
		strip.texture = sprite.texture
		strip.region_enabled = true
		strip.region_rect = Rect2(0.0, 800.0, sprite.texture.get_width(), 100.0)
		strip.scale = Vector2(sprite.scale.x, (ext + 2.0) / 100.0)
		strip.position = Vector2(0.0, dir * (PIPE_H / 2.0 + ext / 2.0 - 1.0))
		pipe.add_child(strip)

func _process(delta: float) -> void:
	position.x -= speed * delta
	if position.x < -150:
		queue_free()

func _on_hit(_body: Node) -> void:
	hit.emit()

func _on_score(_body: Node) -> void:
	scored.emit()
	$ScoreZone.set_deferred("monitoring", false)
