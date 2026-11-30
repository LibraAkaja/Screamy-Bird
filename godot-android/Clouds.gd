extends Node2D

const SPEED := 20.0   # pixels per second, raise for faster clouds

var cloud_width := 480.0

func _ready() -> void:
	cloud_width = $Cloud1.texture.get_width() * $Cloud1.scale.x
	$Cloud2.position.x = $Cloud1.position.x + cloud_width

func _process(delta: float) -> void:
	for cloud in get_children():
		cloud.position.x -= SPEED * delta
		if cloud.position.x <= -cloud_width:
			cloud.position.x += cloud_width * 2.0
