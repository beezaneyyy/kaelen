class_name CharSprite
extends Sprite2D
## Sprite pixel art de personagem (assets/sprites), ancorado na base dos pes.
## A animacao e feita por transformacoes (balanco, inclinacao, achatamento)
## controladas pelo dono; `flash` deixa o sprite branco ao levar dano.

const DIR := "res://assets/sprites/"
## Sprites cujo conceito olha para a esquerda (o resto olha para a direita).
const FACES_LEFT := ["enemy_mulher", "enemy_cultista"]

static var _shader: Shader

var native_dir := 1
var flash := 0.0:
	set(v):
		flash = v
		(material as ShaderMaterial).set_shader_parameter("flash", clampf(v, 0.0, 1.0))


static func make(sprite_name: String) -> CharSprite:
	var s := CharSprite.new()
	s.texture = load(DIR + sprite_name + ".png")
	s.centered = true
	s.offset = Vector2(0, -floorf(s.texture.get_height() / 2.0))
	s.scale = Vector2(Art.PX, Art.PX)
	s.native_dir = -1 if sprite_name in FACES_LEFT else 1
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# O dono desenha efeitos (golpes, escudo, avisos) por cima do sprite.
	s.show_behind_parent = true
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type canvas_item;
uniform float flash = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	COLOR = vec4(mix(c.rgb, vec3(1.0, 0.97, 0.9), flash), c.a);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _shader
	s.material = m
	return s


## Altura do sprite em unidades do mundo.
func height() -> float:
	return texture.get_height() * Art.PX


## Aplica a pose: direcao, deslocamento, inclinacao e achatamento (squash/stretch).
func pose(dir: int, pos := Vector2.ZERO, rot := 0.0, squash := Vector2.ONE) -> void:
	position = pos
	rotation = rot
	scale = Vector2(Art.PX * squash.x * dir * native_dir, Art.PX * squash.y)
