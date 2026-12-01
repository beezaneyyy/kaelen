# Ashes of Science — Das Minas a Westminster

Jogo 2D de plataforma com estrutura *Boss Rush*, feito em **Godot 4** com **GDScript** (projeto acadêmico).

Kaelen, ex-operário das minas e caçador de ratos com leve imunidade à fumaça, sobe das favelas subterrâneas até o Palácio de Westminster com uma foice mecânica e um respirador de ferro. A cada chefe derrotado, ele absorve uma essência de carvão e ganha um novo poder.

## Integrantes

| Nome | RA |
|---|---|
| Caique de Souza Ferreira | 82519421 |
| Matheus Simões Biz | 82511077 |
| Gabriel Vinicius Fernandes da Silva | 826167676 |

## Capturas de tela

![Fase 1 — As Minas de Whitechapel](docs/screenshots/fase.png)

![Luta contra o chefe Tobias Carvão](docs/screenshots/chefe.png)

## Uso de IA

Este projeto foi desenvolvido com o auxílio de ferramentas de inteligência artificial.

## Como executar

1. Abra o Godot 4 (testado na 4.7; compatível com 4.3+).
2. *Importar* → selecione o arquivo `project.godot` desta pasta.
3. Pressione **F5**.

Não há dependências externas. Personagens e fundos são sprites pixel art em `assets/` (convertidos da Direção de Arte); tiles, objetos e efeitos são gerados por código, e todos os sons são sintetizados em código.

## Direção de arte

- **Sprites (`assets/sprites/`):** Kaelen, Brittany, os chefes (Minerador → Tobias, O Alquimista → Corvin, Lorde Whitmore → Ashworth) e os inimigos (Rato Gigante, Minerador, Operário, Infectado, Mulher Contaminada, Cultista, Fanático, Soldado da Nobreza) foram reduzidos para pixel art a partir do concept art (`tools/art/source/elenco.png`) com `tools/art/pixelize.py`. São animados por pose em `CharSprite` (`scripts/systems/char_sprite.gd`).
- **Fundos (`assets/backgrounds/`):** os cinco mapas da Direção de Arte (Favelas, Distrito Industrial, Londres Sufocada, Westminster e Laboratório do Alquimista) em pixel art, com parallax (`tools/art/maps.py`).
- **Inimigos por fase:** a letra do mapa define o comportamento e a fase define o visual (`SKINS` em `level_base.gd`).

- **Pixel art em baixa resolução:** o mundo é renderizado em 640×360 (`PixelView`) e ampliado 2× com pixels nítidos. O HUD fica em resolução cheia.
- **Paleta:** ambientes quentes (carvão, ferrugem, laranja de combustão) e Kaelen em tons frios de ardósia, com o cachecol vermelho como destaque.
- **Iluminação:** `CanvasModulate` escurece a cena, `PointLight2D` cria luz quente e há brilhos aditivos no fogo, nos lampiões, nos olhos e nos núcleos dos chefes. Uma vinheta escurece as bordas.
- **Subida visual:** minas escuras → fundição em chamas → telhados ao entardecer → Westminster ao amanhecer.
- **Tiles 16×16 gerados em código** (rocha com veios de carvão, chapas rebitadas, tijolos com fuligem, pedra lavrada), com sombreamento por profundidade.
- Tudo é desenhado com contorno escuro de 1 pixel e sombreamento (`scripts/systems/art.gd`).

## Controles

| Tecla | Ação |
|---|---|
| A / D ou ← / → | Mover |
| Espaço | Pular (segure para pular mais alto) |
| J | Atacar com a foice |
| K | Dash (após o Chefe 1) |
| ↓ + K (S + K) | Impacto (após o Chefe 2). No ar, Kaelen despenca contra o chão |
| ↑ + K (W + K) | Escudo de fumaça (após o Chefe 3) |
| ESC | Pausar |

## Estrutura do jogo

```
Fase 1 (Minas) → Chefe 1 → Fase 2 (Fundição) → Chefe 2 → Fase 3 (Telhados) → Chefe 3 → Westminster → Escolha final
```

| Etapa | Conteúdo | Habilidade exigida |
|---|---|---|
| Fase 1 — Minas de Whitechapel | ratos, espectros, estacas e abismos (**letais**) | — |
| **Chefe 1 — Tobias Carvão, o Mineiro Incandescente** | investida de ombro, carvão em brasa arremessado, erupção com a picareta (fase 2) | concede **Dash** |
| Fase 2 — Fundição de Southwark | grades de vapor, abismos largos, caldeiras, jatos de vapor | Dash |
| **Chefe 2 — Mestre Corvin, o Alquimista da Pressão** | salto com botas de pressão + ondas de choque, jatos de vapor alquímico, soco do braço-pistão | concede **Impacto** |
| Fase 3 — Telhados de Londres | barreiras reforçadas, abismos, grades | Impacto + Dash |
| **Chefe 3 — Lorde Ashworth, o Aristocrata da Fumaça** | orbes teleguiados, mergulho, invocação + chuva de fuligem | concede **Escudo** |
| Westminster | cortinas de fumaça tóxica | Escudo |

### Chefes

Cada chefe é uma máquina de estados simples: `INTRO → IDLE → ATTACK → (VULNERABLE) → IDLE …`, com `HURT` e `DEAD`.

- Em **IDLE** o chefe recebe dano normal.
- Em **ATTACK** ele está blindado: o golpe solta faíscas e não causa dano.
- Após certos ataques ele fica **VULNERÁVEL** e recebe **dano dobrado**. O HUD avisa quando isso acontece.
- Com metade da vida, entra na **fase 2**: fica mais rápido e ganha ataques extras.

### Finais

Ao chegar a Westminster, Kaelen encontra a Cura e precisa escolher:

- **Final 1 — O Amor:** Kaelen salva a irmã. Os dois conseguem escapar, mas a população continua condenada à contaminação. A revolução nunca acontece.
- **Final 2 — O Sacrifício:** Kaelen usa a cura para salvar a população. Sua irmã morre, mas milhares de pessoas finalmente têm uma chance de viver sem a doença.

## Arte final

A lista completa de sprites para encomendar de um artista (tamanhos, quadros, paleta e âncoras) está em [`docs/SPRITES_PARA_ARTISTA.md`](docs/SPRITES_PARA_ARTISTA.md).

## Arquitetura

```
scenes/            cenas (.tscn) — cada uma tem um script raiz
  player/  bosses/  enemies/  levels/  ui/
scripts/
  systems/   game_state.gd (autoload: progressão, habilidades, checkpoint, transições)
             art.gd (texturas, brilhos, fontes, desenho com contorno) · pixel_view.gd (render 640×360)
             sfx.gd        (autoload: sons e músicas sintetizados)
             damage_area.gd, projectile.gd, effects.gd, palette.gd
  player/    player.gd
  enemies/   enemy.gd (base) → rat.gd, wisp.gd, furnace_turret.gd
  bosses/    boss.gd (máquina de estados base) → boss_furnace.gd, boss_pressure.gd, boss_smoke.gd
             boss_arena.gd (base das arenas) → arena_1..3.gd
  levels/    level_base.gd (constrói o cenário a partir de um mapa ASCII) → level_1..3.gd, westminster.gd
             objetos: checkpoint, exit_door, spikes, steam_vent, grate, barrier, smoke_wall, lamp, sign_post, background
  ui/        hud, pause_menu, game_over, boss_victory, main_menu, final_choice, ending, ui_style
tests/       playthrough_test (teste automatizado do fluxo completo)
assets/      reservado para sprites/áudio futuros (o jogo não depende deles)
```

### Mapas em texto

As fases são definidas como mapas ASCII em `scripts/levels/*.gd` (cada caractere = um bloco de 32 px). A legenda completa está no topo de `level_base.gd`: `#` bloco, `=` plataforma, `^` espinhos, `|` grade (dash), `B` barreira (impacto), `M` cortina tóxica (escudo), `S` jato de vapor, `r/w/t` inimigos, `C` checkpoint, `X` saída, `P` início, `?` placa com dica, `l` lampião.

### Camadas de colisão

1 mundo · 2 jogador · 3 inimigos/chefes · 4 grades (desligada durante o dash) · 5 cortina de fumaça (desligada com o escudo) · 6 plataformas atravessáveis

## Testes

Para rodar o teste automatizado, que percorre o jogo inteiro, luta contra os três chefes, valida as três habilidades e os dois finais:

```
godot --headless --fixed-fps 60 --path . res://tests/playthrough_test.tscn
```

Ferramentas visuais (precisam de janela):

```
godot --path . res://tests/art_preview.tscn   # vitrine com personagens, inimigos e chefes
godot --path . res://tests/screenshots.tscn   # capturas de todas as etapas (user://screenshots)
```

Em builds de debug, **F9** pula a etapa atual (atalho de desenvolvimento).
