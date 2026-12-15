extends Node2D
# Static CanvasItem draw commands persist until the terrain actually changes.
const FIELD = Rect2(24,108,780,520)
const NativeArt = preload("res://scripts/native_art.gd")
var native_art: NativeArt
var stage: int = -1
var available: bool = false

func configure(art: NativeArt) -> void:
	native_art = art
	queue_redraw()

func sync(next_stage: int, ready_to_draw: bool) -> void:
	if stage == next_stage and available == ready_to_draw:
		return
	stage = next_stage
	available = ready_to_draw
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,1152,768),Color("#10141c"))
	if native_art != null and available:
		native_art.draw_terrain(self)
