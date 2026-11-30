# Ashes of Science — Encomenda de Sprites (Pixel Art)

Jogo 2D de plataforma / boss rush em **Godot 4**. Ambientação: Londres vitoriana industrial e sombria, com subida das minas até o Palácio de Westminster.

Hoje o jogo está **100% jogável com arte provisória gerada por código**. Esta lista descreve tudo o que precisa ser desenhado para substituí-la. Os tamanhos abaixo batem com as hitboxes e a física do jogo: se forem respeitados, os sprites entram no código sem ajustes de jogabilidade.

---

## 1. Regras gerais (leia antes de começar)

| Item | Especificação |
|---|---|
| Resolução do jogo | **640×360** (ampliada para 1280×720 com pixels nítidos) |
| Escala | 1 pixel da arte = 1 pixel em 640×360. Não usar subpixel nem escalas diferentes entre assets |
| Grid dos cenários | **16×16 px** |
| Contorno | 1 px escuro (`#0d0907`) em personagens, inimigos e objetos interativos. Cenário de fundo **sem** contorno |
| Luz | Vem de cima/esquerda. Sombra embaixo/direita |
| Anti-aliasing | **Nenhum** (sem pixels semitransparentes, exceto em efeitos de fumaça/brilho) |
| Formato | PNG com fundo transparente |
| Animações | **Faixa horizontal** (todos os quadros lado a lado, mesmo tamanho de quadro) |
| Âncora (pivô) | Centro horizontal, **na base dos pés** (último pixel de baixo do quadro), salvo indicação |
| Direção | Personagens desenhados **virados para a DIREITA** (o jogo espelha) |
| Nome dos arquivos | `categoria_nome_animacao.png`, ex.: `kaelen_run.png`, `boss1_attack_charge.png` |

### Paleta base (pode expandir, mas mantenha o clima)

| Uso | Cor |
|---|---|
| Contorno / preto carvão | `#0d0907` |
| Carvão / cinza-escuro | `#2e2b29` |
| Ferro | `#525054` |
| Aço (destaques) | `#a8abb3` |
| Ferrugem | `#73381a` |
| Marrom enferrujado escuro | `#47240f` |
| Laranja de combustão | `#ff731a` |
| Chama | `#ffa633` |
| Amarelo industrial | `#f2bf26` |
| Latão | `#d9a040` |
| Verde alquímico (Chefe 2) | `#73ff73` |
| Roxo da fumaça (Chefe 3) | `#d973ff` |

**Contraste é prioridade.** O jogador precisa enxergar Kaelen, os inimigos e as plataformas sobre qualquer fundo. Kaelen usa tons **frios** (casaco azul-ardósia) com um **cachecol vermelho**, para se destacar dos cenários quentes.

---

## 2. Kaelen (protagonista)

Ex-mineiro e caçador de ratos. Veste casaco longo azul-ardósia, cachecol vermelho, gorro escuro, óculos de latão e respirador de ferro com filtro que brilha em laranja. Carrega uma **foice mecânica** com anéis de latão e uma engrenagem no cabo; a lâmina tem o fio incandescente.

- **Quadro:** 48×48 px. O corpo ocupa ~12×24 px no centro; o resto é espaço para a foice.
- **Hitbox no jogo:** 10×22 px.

| Animação | Quadros | FPS | Loop | Observações |
|---|---|---|---|---|
| `idle` | 4 | 6 | sim | respiração; cachecol balançando |
| `run` | 6 | 12 | sim | casaco e cachecol esvoaçando |
| `jump` | 2 | 10 | não | subida |
| `fall` | 2 | 10 | sim | queda |
| `attack` | 5 | 18 | não | golpe de foice de trás para frente (o dano sai no 2º quadro) |
| `dash` | 3 | 16 | não | corpo inclinado, rastro de brasas |
| `impact` | 5 | 14 | não | foice cravada no chão (o dano sai no 3º quadro) |
| `plunge` | 2 | 12 | sim | caindo com a foice para baixo (impacto no ar) |
| `shield` | 4 | 10 | sim | camada a ser desenhada **por cima** de qualquer pose: bolha de fumaça cinza-arroxeada, ~40 px de diâmetro |
| `hurt` | 2 | 10 | não | recuo |
| `death` | 6 | 8 | não | cai de joelhos e tomba |

**Extras:**
- `kaelen_slash_fx.png`: arco do golpe da foice, 64×64, 4 quadros, laranja → branco.
- `kaelen_portrait.png`: retrato 64×64 para telas de história (opcional).

---

## 3. Inimigos comuns

| Inimigo | Quadro | Animações (quadros) | Descrição |
|---|---|---|---|
| **Rato de mina** | 24×16 | `walk` (4), `hurt` (1), `death` (4) | Rato sarnento, cauda rosada, olho vermelho brilhante. Hitbox 16×10 |
| **Espectro de fuligem** | 32×32 | `float` (4), `chase` (4, olhos vermelhos), `death` (5, se dissolve) | Fantasma de fumaça com olhos de brasa e tentáculos. Pivô no **centro** |
| **Caldeira sentinela** | 24×32 | `idle` (4, fumaça na chaminé), `charge` (3, boca brilhando), `fire` (2), `death` (5) | Caldeira enferrujada com perninhas, canhão-fornalha e manômetro. Hitbox 17×20 |

---

## 4. Chefes

Os três chefes precisam dos estados: **intro, idle, ataque(s), vulnerável, dano (hurt) e morte.**

> Os chefes ficam **blindados** enquanto atacam. Depois de certos ataques ficam **vulneráveis** (levam dano dobrado). Isso precisa ser **visualmente óbvio**: núcleo exposto, brilho, atordoamento.

### Chefe 1 — Tobias Carvão, o Mineiro Incandescente (Minas)

Capataz das minas que respirou carvão por tanto tempo que passou a queimar por dentro. Enorme e corpulento, com capacete amarelo de lanterna acesa e barba negra de fuligem. Usa camisa encardida, suspensórios de couro e saco de carvão nas costas. **Veias de brasa** atravessam peito e braços. Arma: **picareta** com as pontas incandescentes.

- **Quadro:** 96×96. Corpo ~36×58. Hitbox 32×43.

| Animação | Quadros | Notas |
|---|---|---|
| `intro` | 6 | ergue a picareta e ruge; as veias acendem |
| `idle` | 4 | respiração pesada, fagulhas |
| `walk` | 6 | |
| `charge_windup` | 3 | raspa o pé no chão e brilha mais (0,75 s) |
| `charge` | 4 | investida de ombro (loop) |
| `stunned` (vulnerável) | 4 | bateu na parede: atordoado, capacete torto, fumaça. Loop |
| `throw` | 5 | arremessa pedaços de carvão em brasa |
| `slam` | 5 | crava a picareta no chão (abre a erupção) |
| `hurt` | 2 | |
| `death` | 8 | as brasas se apagam e ele desaba |

**Projéteis e efeitos:**
- `coal_ember.png`: carvão em brasa, 12×12, 4 quadros.
- `fire_pillar.png`: coluna de fogo 28×110, 6 quadros (loop).
- `eruption_warning.png`: rachadura brilhando no chão 28×6, 3 quadros.
- `falling_rock.png`: pedra caindo do teto, 12×12.

### Chefe 2 — Mestre Corvin, o Alquimista da Pressão (Fundição)

Destilou a fumaça das fábricas em elixires e prendeu o próprio corpo num traje de pressão. Alto e magro, com casaco longo verde-escuro e capuz de couro. Usa **máscara de gás** de lentes redondas verdes e uma cartola baixa com óculos de latão. Leva um **tanque de pressão** de latão nas costas, ligado à máscara por um tubo, e uma **bandoleira de frascos** brilhantes (verde, roxo e laranja). Calça botas de pressão. Um dos braços é um **braço-pistão** de aço com manopla de latão.

- **Quadro:** 96×96 (o soco vai além do quadro; ver abaixo). Hitbox 32×54.

| Animação | Quadros | Notas |
|---|---|---|
| `intro` | 6 | ajusta a válvula, o manômetro sobe ao vermelho |
| `idle` | 4 | vapor verde escapando |
| `jump_crouch` | 3 | agacha, as botas comprimem |
| `jump_air` | 2 | |
| `land` | 3 | aterrissagem pesada (gera ondas de choque) |
| `vulnerable` | 4 | frasco do tanque rachado, vapor vazando, manômetro zerado. Loop |
| `steam_high` / `steam_low` | 3 cada | bico aponta para cima ou para baixo antes do jato |
| `punch_windup` | 3 | |
| `punch` | 2 | **braço em 3 peças**: ombro + haste (`boss2_piston_rod.png`, 16×10, repetível na horizontal) + manopla (`boss2_fist.png`, 24×24). O código estica a haste até ~100 px |
| `arm_stuck` | 2 | braço preso no chão (vulnerável) |
| `hurt` | 2 | |
| `death` | 8 | o tanque estoura em nuvem verde |

**Projéteis e efeitos:**
- `alch_steam.png`: jato de vapor verde, 28×20, 4 quadros.
- `shockwave_green.png`: onda de choque 14×18, 4 quadros.

### Chefe 3 — Lorde Ashworth, o Aristocrata da Fumaça (Telhados)

O nobre que lucrou com cada chaminé de Londres e acabou feito de fumaça. Rosto pálido, **monóculo de ouro** e bigode fino. Usa **cartola alta** soltando fumaça, fraque roxo-escuro com caudas, colete vinho, plastrom branco, corrente de relógio e luvas brancas. **Bengala com cristal roxo** brilhante. **Da cintura para baixo, o corpo se desfaz em fumaça**: ele flutua. Na fase 2 os olhos e o cristal ficam vermelhos.

- **Quadro:** 80×112, pivô na base da fumaça. Hitbox 30×56.

| Animação | Quadros | Notas |
|---|---|---|
| `intro` | 6 | ajeita o monóculo, a fumaça se espalha |
| `idle_float` | 6 | flutuando, caudas do fraque ondulando |
| `cast` | 4 | braços abertos, a bengala brilha (orbes / invocação) |
| `dive_rise` | 2 | sobe |
| `dive` | 2 | mergulho vertical |
| `fallen` (vulnerável) | 4 | caído no chão: cartola tombada, coração de carvão exposto. Loop |
| `hurt` | 2 | |
| `death` | 8 | se dissolve em fumaça; a cartola cai por último |
| *variação fase 2* | — | recolorir olhos e cristal (roxo → vermelho) |

**Projéteis e efeitos:**
- `smoke_orb.png`: orbe teleguiado roxo, 16×16, 4 quadros.
- `soot_drop.png`: gota de fuligem caindo, 10×10, 2 quadros.
- `dive_warning.png`: feixe roxo vertical, 16×1 (esticado pelo código), 2 quadros.

---

## 5. Cenários (tiles 16×16)

Quatro temas, um por etapa da subida. Cada tema precisa de um **tileset** com:
- topo (superfície) — 3 variações;
- interior — 3 variações;
- borda esquerda e borda direita;
- cantos externos (sup. esq./dir.);
- face de baixo (teto);
- bloco isolado.

| Tema | Fases | Material | Clima |
|---|---|---|---|
| **Minas** | Fase 1, Chefe 1 | rocha marrom com veios de carvão, brasas incrustadas; topo de terra batida | escuro, quente, lampiões |
| **Fundição** | Fase 2, Chefe 2 | chapas de ferro rebitadas, ferrugem escorrendo; topo com faixa de perigo amarela/preta | laranja intenso de forno |
| **Telhados** | Fase 3, Chefe 3 | tijolos com fuligem; topo de telhas de ardósia | pôr do sol enfumaçado |
| **Westminster** | Final | pedra lavrada clara; topo com cornija | amanhecer dourado |

**Comuns a todos:**
- `platform_girder.png`: viga de ferro atravessável, 16×6, com extremidade esquerda, meio e direita.
- `chain.png`: corrente de suspensão das vigas, 2×16, repetível.

---

## 6. Fundos (parallax)

Para cada tema: **3 camadas de 640×360**, que se repetem na **horizontal** sem emenda visível.

| Tema | Camada distante | Camada média | Camada próxima |
|---|---|---|---|
| Minas | colunas de rocha no escuro | escoras de madeira com lamparinas | névoa baixa alaranjada |
| Fundição | silhuetas de fábricas com chaminés | **engrenagem gigante** (animação de rotação, 4 quadros) e tubulações | fábricas próximas com janelas acesas |
| Telhados | céu em degradê + sol abafado pela fuligem | telhados distantes com chaminés fumegando | telhados próximos |
| Westminster | céu de amanhecer | **silhueta do palácio** e da torre do relógio | névoa dourada |

**Extra:** `ash_particle.png` (cinza/brasa flutuando), 3×3, 2 quadros.

---

## 7. Objetos de fase

| Objeto | Quadro | Animação | Descrição |
|---|---|---|---|
| Espinhos | 16×10 | — | estacas de metal com ponta suja de sangue. **Letais** (precisam parecer mortais) |
| Jato de vapor | 16×8 (base) + jato 14×56 | base: 2 (lâmpada on/off); jato: 4 (loop) | respiradouro no chão com lâmpada de aviso |
| Checkpoint (lampião) | 16×44 | `off` (1), `lighting` (4), `on` (4, loop) | poste de ferro com lanterna; acende ao tocar |
| Saída | 32×48 | 4 (loop) | porta/elevador iluminado com setas para cima; versão Westminster com arco gótico |
| Grade de vapor | 16×16, repetível na vertical | 4 (faíscas subindo) | grades de ferro com brilho laranja. **Só se atravessa com dash**; deve parecer "atravessável com fogo" |
| Barreira reforçada | 16×16, repetível na vertical | `hit` (2), `break` (6, estilhaços) | tábuas com cintas de ferro e **X amarelo de giz**. **Só se quebra com impacto** |
| Cortina tóxica | 32×16, repetível na vertical | 6 (loop) | parede de fumaça verde borbulhante. **Só se atravessa com escudo** |
| Lampião pendurado | 8×24 | 4 (chama) | decoração |
| Placa de dica | 18×24 | 2 (balanço quando o jogador chega perto) | placa de madeira com "!" |

**Props decorativos (1 quadro cada):** pilha de carvão, escora de madeira, cristal de brasa (minas); barril, cano vertical (fundição); chaminé pequena, antena (telhados); balaústre (Westminster).

---

## 8. Efeitos visuais (VFX)

| Efeito | Quadro | Quadros |
|---|---|---|
| Faíscas de acerto | 16×16 | 4 |
| Faísca "blindado" (golpe no chefe que ataca) | 16×16 | 3 (amarelo) |
| Rastro do dash | 32×24 | 4 |
| Onda do impacto no chão | 64×24 | 5 |
| Fumaça (puff) | 24×24 | 6 |
| Explosão de morte de inimigo | 32×32 | 6 |
| Explosões da morte do chefe | 48×48 | 8 |
| Bolha do escudo | 48×48 | 4 (loop) + 3 (sumindo) |
| Absorção de essência (vitória sobre chefe) | 64×64 | 8 (luz entrando em Kaelen; uma cor por chefe: laranja, verde, roxo) |

---

## 9. Interface (resolução cheia, 1280×720)

A interface **não** é pixel art de baixa resolução: é desenhada em 1280×720. O estilo é vitoriano: **ferro com bordas e rebites de latão**.

| Item | Tamanho | Observações |
|---|---|---|
| Painel 9-slice | 48×48 (bordas de 12 px) | ferro escuro, moldura de latão com rebites |
| Moldura da barra de vida | 260×26 | + preenchimento vermelho-brasa, repetível |
| Moldura da barra do chefe | 720×28 | + preenchimento laranja |
| Ícones das habilidades | 56×56 cada | Dash (chamas/setas), Impacto (pistão/martelo), Escudo (redemoinho de fumaça). Versões **bloqueada** (cinza) e **ativa** |
| Ícones de teclas | 32×32 | A, D, ESPAÇO (64×32), J, K, ↑, ↓, ESC |
| Botão 9-slice | 280×48 | normal / foco / pressionado |
| Ornamento divisor | 240×12 | linha com losango central |

---

## 10. Telas e ilustrações

| Tela | Tamanho | Descrição |
|---|---|---|
| **Logo "ASHES OF SCIENCE"** | ~600×160 | letras de ferro forjado com brasas; subtítulo "Das Minas a Westminster" |
| Fundo do menu | 640×360 (pixel) | Kaelen de costas, num beiral de telhado, olhando Londres enfumaçada ao entardecer; cachecol ao vento (animação de 4 quadros desejável) |
| Escolha final | 640×360 | altar de ferro no palácio com o **frasco de luz** (a Cura) |
| **Final 1 — O Amor** | 640×360 | Kaelen e a irmã fugindo de Londres; ao fundo a cidade continua coberta de fumaça |
| **Final 2 — O Sacrifício** | 640×360 | chaminés soltando fumaça clara; pessoas olhando o céu; Kaelen sozinho diante de um túmulo |
| Retrato da irmã | 64×64 | jovem, frágil e doente; o mesmo cachecol vermelho de Kaelen (sugere o laço entre eles) |

---

## 11. Prioridade de entrega

1. **Essencial:** Kaelen (todas as animações), tilesets dos 4 temas, 3 chefes completos, 3 inimigos, espinhos, checkpoint, saída, grade, barreira e cortina tóxica.
2. **Importante:** fundos parallax, projéteis e VFX, ícones de habilidade, logo.
3. **Desejável:** ilustrações dos finais, retratos, props decorativos, fundo animado do menu.

**Volume aproximado:** cerca de 90 animações/folhas de sprite e 4 tilesets.
