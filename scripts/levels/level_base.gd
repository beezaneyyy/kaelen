class_name LevelBase
extends Node2D
## Base para todas as fases e arenas. Constroi o cenario a partir de um mapa
## em texto (ASCII), cria o jogador, o HUD, o fundo e os objetos.
##
## O mundo e desenhado dentro de um PixelView (640x360 ampliado 2x),
## enquanto o HUD fica em resolucao cheia.
##
## Legenda do mapa:
##   #  bloco solido            =  plataforma atravessavel por baixo
##   ^  espinhos                |  grade de vapor (atravessar com DASH)
##   B  barreira reforcada (destruir com IMPACTO)
##   M  cortina de fumaca toxica (atravessar com ESCUDO)
##   S  respiradouro de vapor (perigo temporizado)
##   r  inimigo terrestre (rato, minerador, operario, infectado)
##   w  inimigo flutuante (mulher contaminada, cultista)
##   t  atirador (fanatico, soldado da nobreza)
##   C  checkpoint              X  saida                  P  inicio do jogador
##   ?  placa com dica          l  lampiao (luz)          K  posicao do chefe

const TILE := 32
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const GAME_OVER_SCENE := preload("res://scenes/ui/game_over.tscn")
const RAT_SCENE := preload("res://scenes/enemies/rat.tscn")
const WISP_SCENE := preload("res://scenes/enemies/wisp.tscn")
const TURRET_SCENE := preload("res://scenes/enemies/furnace_turret.tscn")

## Dados configurados pelas subclasses em _configure()
var map: Array = []
var stage_title := ""
var stage_subtitle := ""
var stage_chapter := ""
var theme_id := 0  # 0 minas, 1 fundicao, 2 telhados, 3 westminster
## Fundo pintado (assets/backgrounds); -1 usa o do tema. 4 = laboratorio do Alquimista.
var background_id := -1
var music := "ambient"
var hints := {}  # "x,y" -> texto
var darkness := Color(0.62, 0.58, 0.55)

var width := 0
var height := 0
var player: Player
var hud: HUD
var view: PixelView
var world: Node2D
var boss_spawn := Vector2.ZERO


func _configure() -> void:
	pass


func _post_build() -> void:
	pass


func _ready() -> void:
	_configure()
	height = map.size()
	for row in map:
		width = maxi(width, row.length())
	var start := Vector2(64, 64)

	view = PixelView.new()
	add_child(view)
	world = view.world

	var bg := preload("res://scripts/levels/background.gd").new()
	bg.theme_id = theme_id if background_id < 0 else background_id
	world.add_child(bg)
	var modulate_node := CanvasModulate.new()
	modulate_node.color = darkness
	world.add_child(modulate_node)
	var fx := preload("res://scripts/levels/ambient_particles.gd").new()
	fx.theme_id = theme_id
	world.add_child(fx)

	var tiles := preload("res://scripts/levels/tile_layer.gd").new()
	tiles.setup(map, theme_id)
	world.add_child(tiles)
	_build_solids()

	var merged_specials := {}
	for y in height:
		var row: String = map[y]
		for x in row.length():
			var c := row[x]
			var cell_pos := Vector2(x * TILE + TILE / 2.0, (y + 1) * TILE)  # pe no chao da celula
			match c:
				"P":
					start = cell_pos
				"K":
					boss_spawn = cell_pos
				"^":
					_add_object("spikes", cell_pos)
				"S":
					_add_object("vent", cell_pos)
				"C":
					_add_object("checkpoint", cell_pos)
				"X":
					_add_object("exit", cell_pos)
				"l":
					_add_object("lamp", Vector2(x * TILE + TILE / 2.0, y * TILE + TILE / 2.0))
				"?":
					var sign_node := preload("res://scripts/levels/sign_post.gd").new()
					sign_node.text = hints.get("%d,%d" % [x, y], "...")
					sign_node.position = cell_pos
					world.add_child(sign_node)
				"r":
					_spawn(RAT_SCENE, cell_pos, _skin("r", x))
				"w":
					_spawn(WISP_SCENE, cell_pos + Vector2(0, -16), _skin("w", x))
				"t":
					_spawn(TURRET_SCENE, cell_pos, _skin("t", x))
				"|", "B", "M":
					if not merged_specials.has(Vector2i(x, y)):
						_build_column(x, y, c, merged_specials)

	player = PLAYER_SCENE.instantiate()
	if GameState.checkpoint != null:
		start = GameState.checkpoint
	player.position = start
	player.kill_y = height * TILE + 200
	world.add_child(player)
	player.respawn_point = start
	player.camera.limit_left = 0
	player.camera.limit_top = 0
	player.camera.limit_right = width * TILE
	player.camera.limit_bottom = height * TILE
	player.camera.reset_smoothing()
	player.died.connect(_on_player_died)

	hud = HUD_SCENE.instantiate()
	add_child(hud)
	hud.bind_player(player)
	hud.show_title(stage_title, stage_subtitle, stage_chapter, self is BossArena)

	Sfx.play_music(music)
	_post_build()


## Visual de cada inimigo conforme o mapa (Direcao de Arte: cada fase tem
## seu elenco). Alterna variantes pela coluna para misturar os tipos.
const SKINS := {
	"r": [["enemy_rato", "enemy_rato", "enemy_minerador"], ["enemy_operario", "enemy_minerador"], ["enemy_infectado", "enemy_operario"], ["enemy_infectado"]],
	"w": [["enemy_mulher"], ["enemy_mulher"], ["enemy_cultista", "enemy_mulher"], ["enemy_cultista"]],
	"t": [["enemy_fanatico"], ["enemy_fanatico"], ["enemy_soldado"], ["enemy_soldado"]],
}


func _skin(kind: String, x: int) -> String:
	var opts: Array = SKINS[kind][clampi(theme_id, 0, 3)]
	return opts[x % opts.size()]


func _spawn(scene: PackedScene, pos: Vector2, skin := "") -> Node:
	var n := scene.instantiate()
	n.position = pos
	if skin != "":
		n.skin = skin
	world.add_child(n)
	return n


func _add_object(kind: String, pos: Vector2) -> void:
	var script: Script
	match kind:
		"spikes": script = preload("res://scripts/levels/spikes.gd")
		"vent": script = preload("res://scripts/levels/steam_vent.gd")
		"checkpoint": script = preload("res://scripts/levels/checkpoint.gd")
		"exit": script = preload("res://scripts/levels/exit_door.gd")
		"lamp": script = preload("res://scripts/levels/lamp.gd")
	var n: Node2D = script.new()
	n.position = pos
	if "theme_id" in n:
		n.theme_id = theme_id
	world.add_child(n)


func _build_solids() -> void:
	# Junta sequencias horizontais de blocos em um unico retangulo de colisao.
	var body := StaticBody2D.new()
	body.collision_layer = 1
	world.add_child(body)
	var one_way := StaticBody2D.new()
	one_way.collision_layer = 32
	world.add_child(one_way)
	for y in height:
		var row: String = map[y]
		var x := 0
		while x < row.length():
			var c := row[x]
			if c == "#" or c == "=":
				var x2 := x
				while x2 + 1 < row.length() and row[x2 + 1] == c:
					x2 += 1
				var cs := CollisionShape2D.new()
				var shape := RectangleShape2D.new()
				var w := (x2 - x + 1) * TILE
				if c == "#":
					shape.size = Vector2(w, TILE)
					cs.position = Vector2(x * TILE + w / 2.0, y * TILE + TILE / 2.0)
					cs.shape = shape
					body.add_child(cs)
				else:
					shape.size = Vector2(w, 10)
					cs.position = Vector2(x * TILE + w / 2.0, y * TILE + 5)
					cs.shape = shape
					cs.one_way_collision = true
					one_way.add_child(cs)
				x = x2 + 1
			else:
				x += 1


func _build_column(x: int, y: int, c: String, used: Dictionary) -> void:
	# Junta celulas verticais (e horizontais vizinhas) do mesmo tipo em um objeto.
	var y2 := y
	while y2 + 1 < height and _char_at(x, y2 + 1) == c:
		y2 += 1
	var x2 := x
	while _char_at(x2 + 1, y) == c:
		x2 += 1
	for yy in range(y, y2 + 1):
		for xx in range(x, x2 + 1):
			used[Vector2i(xx, yy)] = true
	var rect := Rect2(x * TILE, y * TILE, (x2 - x + 1) * TILE, (y2 - y + 1) * TILE)
	var script: Script
	match c:
		"|": script = preload("res://scripts/levels/grate.gd")
		"B": script = preload("res://scripts/levels/barrier.gd")
		"M": script = preload("res://scripts/levels/smoke_wall.gd")
	var n = script.new()
	n.setup(rect)
	world.add_child(n)


func _char_at(x: int, y: int) -> String:
	if y < 0 or y >= height:
		return ""
	var row: String = map[y]
	if x < 0 or x >= row.length():
		return ""
	return row[x]


func _on_player_died() -> void:
	get_tree().create_timer(1.3).timeout.connect(_show_game_over)


func _show_game_over() -> void:
	var go := GAME_OVER_SCENE.instantiate()
	hud.add_child(go)
