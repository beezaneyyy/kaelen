extends Node
## Estado global da partida (autoload "GameState").
## Guarda a progressao linear, as habilidades desbloqueadas, o checkpoint
## atual e cuida das transicoes (fade) entre cenas.

signal abilities_changed

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const CHOICE_SCENE := "res://scenes/ui/final_choice.tscn"
const ENDING_SCENE := "res://scenes/ui/ending.tscn"

## PLATAFORMA -> BOSS 1 -> PLATAFORMA -> BOSS 2 -> PLATAFORMA -> BOSS 3 -> FINAL
const STAGES := [
	"res://scenes/levels/level_1.tscn",
	"res://scenes/bosses/arena_1.tscn",
	"res://scenes/levels/level_2.tscn",
	"res://scenes/bosses/arena_2.tscn",
	"res://scenes/levels/level_3.tscn",
	"res://scenes/bosses/arena_3.tscn",
	"res://scenes/levels/westminster.tscn",
]

const ABILITY_INFO := {
	"dash": {
		"essence": "Essência da Combustão",
		"power": "Investida de Combustão (Dash)",
		"keys": "K",
		"desc": "O fogo do Mineiro agora queima no seu peito. Uma explosão de brasas lança Kaelen à frente: intangível, ele atravessa grades de vapor e golpes — até no ar.",
	},
	"impact": {
		"essence": "Essência da Pressão",
		"power": "Golpe de Pressão (Impacto)",
		"keys": "↓ + K",
		"desc": "A pressão do Alquimista dobra o peso de cada golpe. A foice desce como um pistão: dano brutal, barreiras em pedaços — e, no ar, Kaelen despenca contra o chão.",
	},
	"shield": {
		"essence": "Essência da Fumaça",
		"power": "Manto de Fumaça (Escudo)",
		"keys": "↑ + K",
		"desc": "A fumaça que sufocou Londres agora obedece a você. Um manto denso envolve Kaelen por alguns segundos: nada o atinge, nem as cortinas tóxicas de Westminster.",
	},
}

const ABILITY_ORDER := ["dash", "impact", "shield"]

var stage_index := 0
var abilities := {"dash": false, "impact": false, "shield": false}
var checkpoint = null  # Vector2 ou null
var deaths := 0
var play_time := 0.0
var timer_running := false
var ending_choice := ""  # "love" ou "sacrifice"

var _fade_rect: ColorRect
var _transitioning := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color.BLACK
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.modulate.a = 0.0
	layer.add_child(_fade_rect)


func _process(delta: float) -> void:
	if timer_running and not get_tree().paused:
		play_time += delta


func _unhandled_input(event: InputEvent) -> void:
	# Atalho de desenvolvimento (apenas em builds de debug): F9 pula a etapa atual.
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_F9 and timer_running:
		_debug_skip()


func _debug_skip() -> void:
	# Ao pular uma arena, concede a habilidade daquele chefe.
	match stage_index:
		1: unlock("dash")
		3: unlock("impact")
		5: unlock("shield")
	next_stage()


func _setup_input() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("move_up", [KEY_W, KEY_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN])
	_add_action("jump", [KEY_SPACE])
	_add_action("attack", [KEY_J])
	_add_action("special", [KEY_K])
	_add_action("pause", [KEY_ESCAPE])


func _add_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------- fluxo

func new_game() -> void:
	abilities = {"dash": false, "impact": false, "shield": false}
	deaths = 0
	play_time = 0.0
	ending_choice = ""
	timer_running = true
	go_to_stage(0)


func go_to_stage(index: int) -> void:
	stage_index = index
	checkpoint = null
	change_scene(STAGES[index])


func next_stage() -> void:
	if stage_index + 1 < STAGES.size():
		go_to_stage(stage_index + 1)
	else:
		go_to_final_choice()


func go_to_final_choice() -> void:
	timer_running = false
	change_scene(CHOICE_SCENE)


func choose_ending(choice: String) -> void:
	ending_choice = choice
	change_scene(ENDING_SCENE)


func retry() -> void:
	change_scene(STAGES[stage_index])


func go_to_menu() -> void:
	timer_running = false
	change_scene(MENU_SCENE)


func unlock(key: String) -> void:
	abilities[key] = true
	abilities_changed.emit()


func is_transitioning() -> bool:
	return _transitioning


func change_scene(path: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.35)
	await tw.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade_rect, "modulate:a", 0.0, 0.4)
	_transitioning = false


func format_time(t: float) -> String:
	var s := int(t)
	return "%02d:%02d" % [floori(t / 60.0), s % 60]
