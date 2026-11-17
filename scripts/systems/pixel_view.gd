class_name PixelView
extends SubViewportContainer
## Renderiza o mundo em baixa resolucao (640x360) e amplia 2x com pixels
## nitidos. Todo o conteudo do jogo deve ser adicionado em `world`.

const SHRINK := 2

var viewport: SubViewport
var world: Node2D


func _init() -> void:
	stretch = true
	stretch_shrink = SHRINK
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	viewport = SubViewport.new()
	viewport.snap_2d_transforms_to_pixel = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.handle_input_locally = false
	add_child(viewport)
	world = Node2D.new()
	world.name = "World"
	viewport.add_child(world)


## Camera fixa para telas sem jogador (menu, finais): mostra 1280x720 unidades.
func add_static_camera(center := Vector2(640, 360)) -> Camera2D:
	var cam := Camera2D.new()
	cam.zoom = Vector2.ONE / SHRINK
	cam.position = center
	world.add_child(cam)
	return cam
