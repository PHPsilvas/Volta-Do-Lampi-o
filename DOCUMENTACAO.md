# Documentação Técnica e Auditoria de Bugs — Volta do Lampião

> **Projeto:** `Disciplina Jogos` (Universidade Federal do Maranhão — Ciência da Computação, Jogos Digitais 2026.2)  
> **Engine:** Godot (`config/features=PackedStringArray("4.8", "Forward Plus")` em `project.godot`)  
> **Última revisão:** 18/12/2026

---

## Parte 1 — Documentação do Projeto

### 1. Visão Geral

**Volta do Lampião** é um jogo 2D *top-down* de ação / *boss rush* com estética pixel art e temática nordestina. O jogador controla Lampião usando movimentação em 8 direções, rolagem com invencibilidade (*dash*), tiro com revólver/carregador de 6 balas e aparo (*parry*) com peixeira contra dois chefes: **O Encourado** (Fase 1) e **O Boitatá** (Fase 2).

Configurações globais principais em `project.godot`:
- **Cena principal (`run/main_scene`):** `uid://ddugmpsshujc3` (`Scenes/Menu/main_menu.tscn`).
- **Display:** `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`.
- **Renderização:** `textures/canvas_textures/default_texture_filter=0` (pixel art nítida).
- **Plugin ativo:** `res://addons/collision_presets/plugin.cfg` com autoload `CollisionPresetRuntime`.

---

### 2. Estrutura de Diretórios

| Pasta / Arquivo | Função |
|---|---|
| `Scenes/Menu/` | Menu principal (`main_menu.tscn`), tema, controles e créditos. |
| `Scenes/Levels/` | Arenas de boss (`fase1_boss.tscn`, `fase2_boss.tscn`), mapa `Tilemap1.tscn` e cenas de teste (`test_level.tscn`, `node.tscn`). |
| `Scenes/UI/` | Interfaces de HUD (`boss_health_bar.tscn`, `player_health_bar.tscn`). |
| `Scenes/Bosses/Encourado/` | Cena, `SpriteFrames`, `Stats` e recursos `.tres` de ataques do 1º boss. |
| `Scenes/Bosses/Boitata/` | Cena, `SpriteFrames`, `Stats`, investidas e cuspes `.tres` do 2º boss. |
| `Scenes/Projectiles/` | Projéteis dos bosses (`bala_boss.tscn`, `bola_fogo.tscn`). |
| `Scenes/projetil/` | Projétil do jogador (`BulletPlayer.tscn`, `bullet_player.gd`, `ShaderBallet.gdshader`). |
| `Scenes/Hazards/` | Perigos de arena (`rastro_fogo.tscn`). |
| `Scenes/player_character.tscn` | Cena principal do jogador (`Player`). |
| `Scenes/Enemy.tscn` | Inimigo de teste genérico. |
| `Scripts/Components/` | Sistema de combate: `Stats.gd`, `StatBuffs.gd`, `HitBox.gd`, `Hurtbox.gd`, `HitLog.gd` e curvas em `Resources/`. |
| `Scripts/Player/` | Lógica e máquina de estados do jogador (`player_character.gd`). |
| `Scripts/Bosses/` | Classe base `Boss` (`boss.gd`), `Encourado` (`encourado.gd`), `Boitata` (`boitata.gd`) e recursos de ataque. |
| `Scripts/Levels/` | Controlador genérico de arena (`arena_boss.gd`). |
| `Scripts/UI/` | Scripts das barras de vida (`boss_health_bar.gd`, `player_health_bar.gd`). |
| `Scripts/Menu/` | Navegação e animações do menu (`main_menu.gd`). |
| `Scripts/Projectiles/` e `Scripts/Hazards/` | Scripts compartilhados de projétil (`projetil.gd`) e fogo (`rastro_fogo.gd`). |
| `collision_presets/` e `addons/collision_presets/` | Definições de camadas/máscaras de colisão (`presets.tres`, `preset_names.gd`). |
| `tools/` | Scripts Python geradores de *sprite sheets* em pixel art (`pixel_art.py`, `gerar_sprites_encourado.py`, `gerar_sprites_boitata.py`). |

---

### 3. Fluxo do Jogo e Cenas Principais

```text
Scenes/Menu/main_menu.tscn (MainMenu)
   └─ Botão JOGAR ──► Scenes/Levels/fase1_boss.tscn (Fase1Boss / Encourado)
                         ├─ Jogador morre ──► reload_current_scene()
                         └─ Boss morre ──► fade out ──► Scenes/Levels/fase2_boss.tscn (Fase2Boss / Boitata)
                                                           ├─ Jogador morre ──► reload_current_scene()
                                                           └─ Boss morre ──► exibe "INIMIGO ABATIDO" (fim atual)
```

Cenas auxiliares/protótipo existentes no repositório:
- `Scenes/Levels/test_level.tscn`: tilemap usado como base de arena na Fase 2 e em `node.tscn`.
- `Scenes/Levels/node.tscn`: cena de teste com jogador, câmera e Encourado (sem HUD nem `arena_boss.gd`).
- `Scenes/Enemy.tscn`: inimigo de teste com `ProgressBar` e `Scripts/EnemyTest/enemy.gd`.

---

### 4. Controles Configurados (`project.godot` + scripts)

| Ação (`InputMap`) | Tecla | Comportamento |
|---|---|---|
| `up` / `down` / `left` / `right` | `W` / `S` / `A` / `D` | Movimentação em 8 direções (`player_character.gd:109`). |
| `roll` | `Shift` (era `R`) | Rolagem/esquiva com invencibilidade (`start_dash()`). |
| `Parry` | `Espaço` | Aparo com peixeira (`Parry()`), com cooldown de `3.0s` via `$Timer`. |
| `Shoot` | `Enter` | Dispara `BulletPlayer` na direção de `Gun` (`_shoot()`). |
| `ui_cancel` | `Esc` | Volta dos painéis de Controles/Créditos no menu (`main_menu.gd:691`). |
| *(Debug)* `tecla_debug_aparo` | `P` | Simula aparo bem-sucedido no Boitatá em builds debug (`boitata.gd:110-114`). |

---

### 5. Arquitetura dos Sistemas

#### 5.1. Camadas de Física e Sistema de Dano (`Scripts/Components/`)

Camadas configuradas em `project.godot:191-194`:
- **Layer 1 (`1`):** `"Inalterado"`
- **Layer 2 (`2`):** `"HurtboxPlayer"`
- **Layer 3 (`4`):** `"HurtBox Enemy"`
- **Layer 4 (`8`):** `"TileMapObjects"`

Presets configurados em `collision_presets/presets.tres`:
- `PlayerHurtbox`: `layer = 2`, `mask = 0`
- `PlayerHitbox`: `layer = 0`, `mask = 4`
- `EnemyHitbox`: `layer = 0`, `mask = 2`
- `EnemyHurtbox`: `layer = 4`, `mask = 0`

Fluxo de componentes:
- **`Stats` (`Stats.gd`):** `Resource` com `faction` (`PLAYER` ou `BOSS`), `vida_maxima_atual`, `defesa_atual`, `ataque_atual`, `vida`, lista `stat_buffs` e sinais `vida_mudou(vida_atual, vida_maxima)` e `vida_zerada`.
- **`Hitbox` (`HitBox.gd`):** `Area2D` criada dinamicamente via `Hitbox.new(stats, lifetime, shape, hit_log, is_aparar)`. Registra alvos atingidos em `HitLog` para evitar múltiplos acertos por golpe e chama `area.has_hit(attacker_stats.ataque_atual, is_aparar)`.
- **`Hurtbox` (`Hurtbox.gd`):** `Area2D` que lê `owner.stats`, aplica o preset da facção no `_ready()`, ignora dano quando `owner.get("invulneravel") == true` (acionando `dano_bloqueado` e `aparado` se aplicável) e subtrai `damage` de `owner_stats.vida`.

#### 5.2. Jogador (`Scripts/Player/player_character.gd` e `Scenes/player_character.tscn`)

- **Estados (`enum State`):** `MOVE`, `ROLL`, `ATTACK` *(não utilizado)*, `PARRY`.
- **Animações:** `AnimationTree` (`AnimationNodeStateMachine`) com `BlendSpace2D` para `Idle`, `Running`, `Roll` e `Parry`.
- **Tiro e Carregador:** Possui 6 sprites de bala em `$carregador` (`Bala1`..`Bala6`), que escurecem a cada disparo (`balaAtirada()`) e recarregam sequencialmente em `carregar()` após zerar a munição.
- **Invencibilidade:** Controlada por `set_invencivel(valor)` via `hurtbox.set_deferred("monitorable", not valor)`.

#### 5.3. Bosses (`Scripts/Bosses/`)

- **`Boss` (`boss.gd`):** Classe base (`CharacterBody2D`) que gerencia:
  - Registro no grupo `"boss"` e busca automática do alvo no grupo `"jogador"`.
  - Ativação por proximidade (`raio_ativacao = 650.0`) ou ao receber dano.
  - Transição para fase 2 quando `vida_atual / vida_maxima <= limiar_fase_2` (`0.5`).
  - Disparo assíncrono de `BossAttackPattern` (`_disparar_padrao()`), controle de `projeteis_ativos` e `perigos_ativos`, telégrafo visual, feedback `IMUNE` quando invulnerável e tremor de câmera (`pediu_tremor`).
- **`Encourado` (`encourado.gd`):** Boss da Fase 1 (`INATIVO -> PERSEGUIR -> TELEGRAFAR -> ATACAR -> RECUPERAR`). Mantém distância preferida, faz *strafe* lateral e alterna entre os ataques `tiro_bacamarte.tres`, `leque_chumbo.tres` e `rajada_encourado.tres` (fase 2).
- **`Boitata` (`boitata.gd`):** Boss da Fase 2 (`INATIVO -> RODEAR -> PREPARAR -> INVESTIDA -> DERRAPAR`, e `ATORDOADO -> ENFURECER` ao ser aparado). Começa com `invulneravel = true`; só fica vulnerável quando aparado durante `INVESTIDA`. Na fase 2, solta `RastroFogo` (`rastro_fogo.tscn`) nas investidas e cospe `bola_fogo.tscn` enquanto rodeia.

#### 5.4. Arenas e Interface (`Scripts/Levels/` e `Scripts/UI/`)

- **`arena_boss.gd`:** Conecta `jogador.stats.vida_zerada` (exibe `"VOCÊ MORREU"` e reinicia a cena após `tempo_para_reiniciar`) e `boss.boss_derrotado` (exibe `"INIMIGO ABATIDO"`, emite `fase_concluida` e, se `proxima_cena` estiver preenchida, realiza fade-out e troca de cena via `change_scene_to_file()`). Também cria o overlay de fade-in no `_ready()`.
- **`BossHealthBar` (`boss_health_bar.gd`):** `CanvasLayer` no rodapé (`Painel`), oculta até `boss.luta_iniciada` e muda para cinza quando `boss.vulnerabilidade_mudou(false)` é emitido.
- **`PlayerHealthBar` (`player_health_bar.gd`):** `CanvasLayer` no canto superior esquerdo (`Painel`), visível desde o início e conectada a `jogador.stats.vida_mudou` (com auto-vínculo opcional pelo pai ou grupo `"jogador"`).

---

## Parte 2 — Pontos de Análise e Potenciais Bugs

Os itens abaixo foram levantados por inspeção estática de todos os scripts, cenas e recursos do projeto, ordenados por impacto no funcionamento do jogo.

### Severidade Crítica (Bugs Ativos)

#### 1. `Stats` dos bosses ignoram os atributos salvos nos `.tres`
- **Arquivos:**
  - `Scripts/Components/Stats.gd:30-32`
  - `Scenes/Bosses/Encourado/encourado_stats.tres:8-10`
  - `Scenes/Bosses/Boitata/boitata_stats.tres:8-10`
  - `Scenes/Bosses/Boitata/fogo_stats.tres:8-10`
- **Causa:** Os arquivos `.tres` gravam `base_vida_maxima`, `base_defesa` e `base_ataque` (ex.: `120` HP e `12` ATK para o Encourado; `200` HP e `25` ATK para o Boitatá; `1` HP e `8` ATK para o fogo), mas `Stats.gd` declara apenas `vida_maxima_atual = 100`, `defesa_atual = 10` e `ataque_atual = 10`.
- **Impacto:** Ao carregar o recurso, a Godot ignora propriedades inexistentes. Na prática, **Encourado, Boitatá e Rastro/Bola de Fogo estão todos rodando com os valores padrão (`100` de vida e `10` de ataque)** em vez dos valores balanceados nos `.tres`. Além disso, `boss_health_bar.tscn:58-59` tem `max_value = 120.0` estático, mas é sobrescrito por `100.0` em runtime.
- **Como corrigir:** Declarar `base_vida_maxima`, `base_defesa` e `base_ataque` como `@export` em `Stats.gd` (além de resolver o item 7 abaixo) ou atualizar os `.tres` para usar os nomes reais das propriedades.

#### 2. Projéteis dos bosses não se destroem ao atingir o jogador
- **Arquivos:** `Scripts/Projectiles/projetil.gd:51-53` e `Scripts/Components/Hurtbox.gd:21`
- **Causa:** Em `projetil.gd:52`, o callback `_on_hitbox_area_entered(area)` verifica:
  ```gdscript
  if area.has_method("dano_recebido"):
      queue_free()
  ```
  Porém, `Hurtbox` não possui método `dano_recebido` — o método existente em `Hurtbox.gd:21` chama-se `has_hit`.
- **Impacto:** Balas do Encourado e bolas de fogo do Boitatá **atravessam o jogador sem desaparecer** após acertar (embora o `HitLog` impeça dano repetido no mesmo jogador). Visualmente parece falha de colisão e pode confundir o jogador.
- **Como corrigir:** Trocar a checagem para `area.has_method("has_hit")` (ou conectar no sinal `hitbox.has_hit`, garantindo primeiro a correção do item 3).

#### 3. Contrato de Parry com o Boitatá está quebrado (e `Hitbox` emite `has_hit` cedo demais)
- **Arquivos:**
  - `Scripts/Player/player_character.gd:51, 181-186, 211-220`
  - `Scripts/Bosses/boitata.gd:13-20, 122-127, 338-341`
  - `Scripts/Components/HitBox.gd:50-62`
  - `Scripts/Components/Hurtbox.gd:21-29`
- **Causa (múltiplos desencontros):**
  1. Em `boitata.gd:14-18`, o Boitatá cria uma `Hitbox` da investida no grupo `"ataque_aparavel"` com `get_meta("origem")` apontando para o Boitatá e espera que a janela de aparo do jogador encoste nessa área e chame `origem.aparado()`. Porém, em `HitBox.gd:23`, toda `Hitbox` tem `monitorable = false` (e `mask = 4`, que só enxerga `EnemyHurtbox`), e o jogador em `player_character.gd:182-186` só instancia 3 `Hitbox` que buscam a `Hurtbox` do inimigo — que só chama `owner.aparado()` se o golpe do jogador acertar a `Hurtbox` do Boitatá enquanto ele estiver `invulneravel == true` e em `Estado.INVESTIDA`.
  2. Em `HitBox.gd:52`, `has_hit.emit()` é disparado **antes** de verificar `area.has_method("has_hit")` e **antes** de checar `hit_log.has_hit(hurtbox_owner)`. Se o `Parry` gerar 3 hitboxes sobrepostas (`player_character.gd:182`), qualquer `Area2D` na camada 4 dispara `_has_hit()` múltiplas vezes (ou até sem validar hit).
  3. Em `player_character.gd:51`, `@onready var hitbox: Area2D = $Hitbox` aponta para um nó `$Hitbox` que **não existe** em `Scenes/player_character.tscn` (causa erro de `@onready`/nulo ao entrar na cena e mistura a variável com as hitboxes criadas em `Parry()`).
- **Impacto:** O parry do jogador e a mecânica principal do Boitatá não seguem o mesmo contrato: o jogador pode até atordoar o Boitatá por acidente se a `Hurtbox` corporal colidir durante a investida, mas a `Hitbox` da investida (`grupo_aparavel`, raio `70`) nunca é detectada pelo jogador, e o nó `$Hitbox` inexistente gera erro em tempo de execução.
- **Como corrigir:**
  - Remover `@onready var hitbox: Area2D = $Hitbox` de `player_character.gd:51` e usar variável local em `Parry()`.
  - Mover `has_hit.emit()` em `HitBox.gd` para **após** a validação de `has_method("has_hit")` e `hit_log`.
  - Alinhar o contrato de parry entre `player_character.gd` e `boitata.gd` (ou o jogador detecta áreas em `"ataque_aparavel"` durante `State.PARRY` e chama `origem.aparado()`, ou o Boitatá confia apenas na `Hurtbox` + `is_aparar` sem exigir área separada).

#### 4. `animacao_dano` do jogador (e do `Enemy`) dispara no spawn da fase e também ao curar
- **Arquivos:**
  - `Scripts/Player/player_character.gd:69, 255-281`
  - `Scripts/Components/Stats.gd:39-45, 90-94`
  - `Scripts/EnemyTest/enemy.gd:8, 24-40`
- **Causa:** `Stats._init()` agenda `setup_stats.call_deferred()`, que faz `vida = vida_maxima_atual` no primeiro frame após `_ready()`. Esse setter emite `vida_mudou(vida, vida_maxima_atual)`. Como `player_character.gd:69` conecta `stats.vida_mudou.connect(animacao_dano)` diretamente (sem comparar se a vida diminuiu), `animacao_dano` executa logo ao iniciar a cena — ativando flash vermelho, achatamento e **3 segundos de invencibilidade gratuitos no início da luta**. O mesmo ocorre em `Scripts/EnemyTest/enemy.gd:8`.
- **Impacto:** O jogador pisca vermelho ao começar a fase e inicia invencível; qualquer cura futura também causaria animação de dano e invencibilidade.
- **Como corrigir:** Armazenar `_vida_anterior` no jogador (como já é feito em `Boss._on_vida_mudou` em `boss.gd:325-330`) e só disparar `animacao_dano` quando `vida_atual < _vida_anterior`, ou emitir um sinal separado `dano_recebido` em `Stats`/`Hurtbox`.

#### 5. Propriedades tipadas salvas como `null` em `encourado.tscn`
- **Arquivo:** `Scenes/Bosses/Encourado/encourado.tscn:25-40`
- **Causa:** O nó `Encourado` serializa 13 propriedades tipadas (`float`, `int`, `Vector2`) com `= null` (`raio_ativacao = null`, `velocidade_movimento = null`, `aceleracao = null`, `distancia_preferida = null`, `distancia_minima = null`, `tolerancia_distancia = null`, `forca_strafe = null`, `intervalo_troca_strafe = null`, `limiar_fase_2 = null`, `cooldown_ataque = null`, `tempo_telegrafo = null`, `tempo_vulneravel = null`, `max_projeteis_ativos = null`).
- **Impacto:** Na Godot 4, atribuir `null` a propriedades tipadas (`float`, `int`, `Vector2`) pode falhar ao instanciar a cena ou sobrescrever os valores padrão do script com erros de conversão de tipo / `0.0` silencioso.
- **Como corrigir:** Abrir `encourado.tscn` no editor e limpar/re-salvar essas propriedades (ou remover as linhas `= null` do `.tscn` para usar os valores padrão definidos em `boss.gd` e `encourado.gd`).

#### 6. Múltiplos problemas em `BulletPlayer` (`bullet_player.gd` e `BulletPlayer.tscn`)
- **Arquivos:** `Scenes/projetil/bullet_player.gd:1-25` e `Scenes/projetil/BulletPlayer.tscn:14-50`
- **Causas e impactos:**
  1. **Possui `Hurtbox` própria e `collision_layer = 2`:** `BulletPlayer.tscn:31` define `collision_layer = 2` na raiz e `BulletPlayer.tscn:42-48` adiciona uma `Hurtbox` filha com `Stats` padrão (`faction = PLAYER`). Ataques de inimigos podem colidir e causar dano na própria bala do jogador (que inclusive não faz nada quando morre).
  2. **`Stats` sem `resource_local_to_scene = true`:** em `BulletPlayer.tscn:14-16`, se qualquer código alterar `stats` de uma bala, todas as instâncias compartilham o mesmo recurso.
  3. **Não colide com paredes/objetos:** não conecta `body_entered` e `collision_mask` está com valor padrão `1` (paredes estão na camada `8` / `TileMapObjects`). As balas atravessam obstáculos indefinidamente.
  4. **Vazamento de memória após 20 segundos:** `Hitbox` tem lifetime `20` s (`bullet_player.gd:12`), mas o nó raiz `BulletPlayer` nunca dá `queue_free()` se não acertar nada — depois de 20s a bala continua voando para sempre sem hitbox.
  5. **Movimento em `_process` em vez de `_physics_process`:** `bullet_player.gd:19-20` move `Area2D` fora do passo de física, sujeito a dessincronização e *tunneling* em `speed = 600` (e em `scale = Vector2(2, 2)`).
- **Como corrigir:** Remover a `Hurtbox` da bala, configurar `collision_layer = 0` e `collision_mask = 8`, conectar `body_entered` para `queue_free()`, adicionar timer de vida útil na própria `BulletPlayer` (ex.: `3.0`–`5.0` s) e mover o avanço para `_physics_process(delta)`.

---

### Severidade Alta (Quebram Mecânicas ou Geram Race Conditions)

#### 7. `StatBuff` e `Stats.recalculate_stats()` estão quebrados
- **Arquivos:** `Scripts/Components/StatBuffs.gd:13` e `Scripts/Components/Stats.gd:46-77`
- **Causa:**
  1. Em `StatBuffs.gd:13`, o construtor foi nomeado `func _init_(...)` (com underscore no final) em vez de `func _init(...)`, nunca sendo executado ao chamar `StatBuff.new(...)`.
  2. Em `Stats.gd:47`, o comentário diz *"Sempre parte dos valores base, para que os buffs não se acumulem a cada recálculo"*, mas o código não tem variáveis `base_*` e faz `set(cur_property_name, get(cur_property_name) * mult)` (`Stats.gd:68-73`) diretamente em cima de `*_atual`.
- **Impacto:** Toda vez que `add_buff` ou `remove_buff` chama `recalculate_stats()`, todos os buffs existentes são reaplicados cumulativamente (crescimento exponencial) e remover um buff **nunca desfaz** o bônus anterior.
- **Como corrigir:** Corrigir `_init` em `StatBuffs.gd`, introduzir `@export var base_vida_maxima`, `base_defesa`, `base_ataque` em `Stats.gd` (o que também resolve o item 1) e calcular `*_atual` sempre a partir dos valores `base_*`.

#### 8. Conflito de `tween` e de invencibilidade no `Player`
- **Arquivo:** `Scripts/Player/player_character.gd:15, 162-166, 211-220, 255-281`
- **Causa:**
  1. `animacao_dano` e `_has_hit` (parry) compartilham a mesma variável `tween` (`reset_tween()`). `_has_hit` anima `self:modulate:a`, enquanto `animacao_dano` anima `sprite:modulate` e `sprite:scale`. Se um interromper o outro, `self.modulate.a` ou `sprite.scale`/`sprite.modulate` podem ficar travados em valores intermediários (ex.: jogador permanentemente semi-transparente ou deformado).
  2. Se o jogador tomar dano e começar `ROLL` logo depois (ou rolar durante os `3s` de invencibilidade pós-dano), `handle_dash_state` (`player_character.gd:164`) chama `set_invencivel(false)` ao final da rolagem, **cancelando prematuramente** a invencibilidade do dano/parry.
  3. Durante o `ROLL`, a colisão física com o Boitatá continua ativa? Não há problema porque o Boitatá está na camada 0, mas em `player_character.gd:148` o `print("invencivel")` roda a cada chamada.
- **Como corrigir:** Usar `tween` dedicado ou sempre restaurar `self.modulate`, `sprite.modulate` e `sprite.scale` dentro de `reset_tween()`; substituir o booleano simples de `set_invencivel` por fontes independentes (ex.: `_invencivel_roll`, `_invencivel_dano`, `_invencivel_parry`) e só reativar `hurtbox.monitorable` quando todas forem falsas.

#### 9. Camadas de colisão inconsistentes entre `Tilemap1`, `TestLevel` e personagens
- **Arquivos:**
  - `project.godot:191-194`
  - `Scenes/Levels/level1tilemap/Tilemap1.tscn:227-228`
  - `Scenes/Levels/test_level.tscn:85, 195, 257`
  - `Scenes/Levels/fase2_boss.tscn:25`
  - `Scenes/player_character.tscn:1635`
  - `Scenes/Bosses/Encourado/encourado.tscn:20`
  - `Scenes/Bosses/Boitata/boitata.tscn:27`
- **Causa:**
  - `PlayerCharacter` tem `collision_mask = 8` (layer 4: `TileMapObjects`).
  - `Encourado` e `Boitata` têm `collision_mask = 9` (layers 1 + 4: `Inalterado` + `TileMapObjects`).
  - Em `Tilemap1.tscn`, o `TileSet` tem `collision_layer = 9`, então ambos colidem.
  - Porém, em `test_level.tscn` (usado na `fase2_boss.tscn` e `node.tscn`), a primeira `TileMapLayer` usa `TileSet_jqxq1` (`collision_layer = 1`), enquanto `TileMapLayer3` e `TileMapLayer2` usam layer `8`.
- **Impacto:** Na `test_level.tscn` (e em `node.tscn` / `fase2_boss.tscn`), o **Boitatá colide com obstáculos da layer 1 que o jogador atravessa** (ou vice-versa), gerando comportamentos assimétricos na arena. Em `fase2_boss.tscn`, se houver tiles com colisão na `TileMapLayer` base, o Boitatá trava neles enquanto o jogador passa por cima.
- **Como corrigir:** Padronizar todas as paredes/obstáculos de mapa na Layer 4 (`TileMapObjects`, bit `8`) e alinhar `collision_mask = 8` para jogador, bosses e projéteis.

#### 10. Fragilidades na cena do jogador (`Parry`, direção inicial do tiro e identificador com acento)
- **Arquivo:** `Scripts/Player/player_character.gd:26, 43, 114-116, 182-186`
- **Causas:**
  1. `Parry()` adiciona as hitboxes em `get_child(0).get_child(0)` (`CollisionMarker/CollisionMarker2`). Reordenar qualquer nó filho em `player_character.tscn` quebra a posição do parry silenciosamente. Além disso, `CollisionMarker` **só gira quando `animation_player` está na animação `Reset` ou nunca gira durante `Parry`** (não há track de rotação de `CollisionMarker` nas animações de `Parry` visíveis, e `player_character.gd` não rotaciona `CollisionMarker` como faz com `weapon_pivot`).
  2. `last_direction` começa como `Vector2.DOWN`, mas `$Gun` (`weapon_pivot`) começa com `rotation = 0.0` (apontando para a direita). Se o jogador atirar antes de se mover, a bala sai para a direita enquanto o personagem olha para baixo.
  3. A variável exportada `duração_invencibilidade` (`player_character.gd:26`) contém acento/cedilha (`ç`, `ã`), o que é válido em GDScript 4, mas pode causar atritos com ferramentas externas/UIDs e já forçou aspas no `.tscn` (`"duração_invencibilidade" = 3`).
- **Como corrigir:** Usar `@onready var` para o marcador do parry e rotacioná-lo segundo `parry_direction.angle()`; inicializar `weapon_pivot.rotation = last_direction.angle()` no `_ready()`; renomear `duração_invencibilidade` para `duracao_invencibilidade`.

---

### Severidade Média (UI, Shader, Versionamento e Manutenção)

#### 11. Shader de contorno da bala do jogador está aplicado no nó errado e sem `clamp`
- **Arquivos:** `Scenes/projetil/BulletPlayer.tscn:28-40` e `Scenes/projetil/ShaderBallet.gdshader:19`
- **Causa:** `ShaderMaterial` foi atribuído ao nó raiz `BulletPlayer` (`Area2D`, que não possui textura), em vez de `Sprite2D`. Além disso, `mix(color, line_color, outline - color.a)` pode receber fator negativo (`0.0 - 1.0 = -1.0`) quando `color.a == 1.0` e `outline < 1.0`.
- **Impacto:** O contorno branco não aparece na bala (e, se movido para `Sprite2D` sem `clamp`, pode gerar artefatos de cor no centro do sprite).
- **Como corrigir:** Mover `material = SubResource("ShaderMaterial_2mjqt")` para `Sprite2D` e usar `clamp(outline - color.a, 0.0, 1.0)` em `ShaderBallet.gdshader:19`.

#### 12. Barra de vida antiga duplicada em `player_character.tscn`
- **Arquivo:** `Scenes/player_character.tscn:1735-1741`
- **Causa:** Ainda existe uma `ProgressBar` flutuando acima da cabeça do jogador usando `Scripts/EnemyTest/Healthbar.gd`, agora redundante com `Scenes/UI/player_health_bar.tscn`.
- **Impacto:** Duas barras de vida aparecem simultaneamente na tela durante as lutas de boss.
- **Como corrigir:** Remover o nó `ProgressBar` (e o `ext_resource` `Healthbar.gd`) de `player_character.tscn` quando desejar manter apenas o HUD superior esquerdo.

#### 13. Menu de Controles incompleto e Fase 2 sem conclusão
- **Arquivos:** `Scenes/Menu/main_menu.tscn:218-222` e `Scenes/Levels/fase2_boss.tscn`
- **Causa:**
  1. `ControlsText` lista apenas `W A S D`, `R — Esquiva` e `ESPAÇO — Parry`, omitindo `ENTER — Atirar`.
  2. Ao derrotar O Boitatá em `fase2_boss.tscn`, `arena_boss.gd` exibe `"INIMIGO ABATIDO"`, mas não há transição para tela de vitória nem botão/retorno automático para `main_menu.tscn`.
- **Como corrigir:** Atualizar `ControlsText` no menu e definir fluxo pós-vitória na Fase 2 (ex.: retornar ao menu ou abrir tela de créditos/vitória).

#### 14. Divergência de versão da Godot / formato de cenas
- **Arquivos:** `project.godot:15`, `Scenes/Levels/level1tilemap/Tilemap1.tscn:1`, `Scenes/Levels/test_level.tscn:1`
- **Causa:** `project.godot` declara `4.8` e as cenas de TileMap usam `format=4`, enquanto o restante das cenas usa `format=3`. (Além disso, o projeto mistura arquivos com `uid://` e arquivos recém-criados sem `uid://`, que dependem de abertura no editor da Godot para geração dos `.uid`.)
- **Impacto:** Membros da equipe usando versões diferentes da Godot (ex.: 4.3/4.4 vs 4.6+) podem ter conflitos de merge recorrentes em `.tscn`, `.uid` e `project.godot`.
- **Como corrigir:** Padronizar a versão exata da engine usada pela equipe e abrir/re-salvar todas as cenas no editor escolhido para consolidar os UIDs.

#### 15. Pontos menores de limpeza e código morto
- **Ordem do carregador:** em `Scenes/player_character.tscn:1703-1733`, os filhos de `carregador` estão ordenados como `Bala1, Bala2, Bala3, Bala6, Bala4, Bala5`, fazendo `carregador.get_child(numero_Balas - 1)` apagar fora da sequência visual (`player_character.gd:235`).
- **`AnimationPlayer` com `autoplay = &"Roll_Up"`:** em `player_character.tscn:1654`, roda em paralelo com o `AnimationTree` ao iniciar.
- **Variáveis/constantes não utilizadas:** `tempo_carregamento` (`player_character.gd:21`), `State.ATTACK` (`player_character.gd:4`), `BASE_LEVEL_XP`, `STAT_CURVES` e `defesa_atual` (`Stats.gd:4-31`, defesa não reduz dano em `Hurtbox.gd`).
- **Logs de debug:** `print("invencivel")`, `print("aparou")`, `print(10)` em `player_character.gd:93, 212, 256` poluem o console a cada ação.
- **Cenas de protótipo:** `Scenes/Levels/node.tscn`, `Scenes/Enemy.tscn` e `Scripts/EnemyTest/` permanecem na árvore principal e podem ser movidas para uma pasta `Tests/` ou removidas antes da entrega final.

---

### Checklist Prioritário de Correção

1. **[Crítico]** Adicionar `base_vida_maxima`, `base_defesa` e `base_ataque` em `Stats.gd` e corrigir `recalculate_stats()` + `StatBuff._init` (corrige o balanceamento de Encourado, Boitatá e Fogo).
2. **[Crítico]** Corrigir `area.has_method("has_hit")` em `Scripts/Projectiles/projetil.gd:52` para os projéteis dos bosses sumirem ao atingir o jogador.
3. **[Crítico]** Alinhar o contrato de `Parry` entre `player_character.gd`, `HitBox.gd` e `boitata.gd`, removendo `@onready var hitbox = $Hitbox` e movendo `has_hit.emit()` para depois das validações.
4. **[Crítico]** Evitar `animacao_dano` no spawn em `player_character.gd` (comparar vida anterior antes de animar).
5. **[Crítico]** Corrigir `BulletPlayer` (remover `Hurtbox`, ajustar camadas para `TileMapObjects`, adicionar lifetime e `_physics_process`) e limpar os `= null` de `encourado.tscn`.
6. **[Alto]** Separar tweens/flags de invencibilidade no jogador e padronizar camadas de colisão da `test_level.tscn`.
7. **[Médio]** Remover a `ProgressBar` antiga de `player_character.tscn`, atualizar a tela de Controles no menu e definir o fluxo pós-vitória da Fase 2.

---

## Parte 3 — Correções feitas na branch `fael-v1`

Base: `fases-fael` + `main` + `soundtrack`. Testado no Godot 4.8 (jogo completo do menu à tela de FIM, sem erros no console).

| Item da auditoria | O que foi feito |
|---|---|
| 1 e 7 — Stats/buffs | `Stats.gd` ganhou `base_vida_maxima`, `base_defesa`, `base_ataque` (exportados); `*_atual` agora são recalculados a partir deles + buffs. `StatBuff._init` corrigido. Encourado 120/12, Boitatá 200/25, fogo 1/8 voltaram a valer. |
| 2 — Balas dos bosses | `projetil.gd` some quando o `Hitbox` confirma o acerto (sinal `has_hit`). |
| 3 — Aparo do Boitatá | `Hitbox` só emite `has_hit` depois de validar o golpe e passa a si mesmo para a `Hurtbox`. A `Hurtbox` pergunta ao dono (`tentar_aparar`) antes de aplicar dano. O jogador apara quando a investida (grupo `ataque_aparavel`) encosta nele nos primeiros `janela_aparo` (0,3 s) do golpe da peixeira: não toma dano e chama `aparado()` no Boitatá. Removido `$Hitbox` inexistente. Recarga da peixeira: 3 s → 1 s. |
| 4 — Dano no spawn | O jogador só anima dano quando a vida diminui. |
| 5 — `= null` no Encourado | Linhas removidas de `encourado.tscn`. |
| 6 e 11 — Bala do jogador | Sem `Hurtbox`; camada 0 / máscara 8 (some em paredes e objetos); vida útil de 2 s; movimento em `_physics_process`; dano vem do ataque do jogador; shader no `Sprite2D` com `clamp`. |
| 8 — Tweens/invencibilidade | Invencibilidade por motivos independentes (rolagem, dano, golpe); tweens separados; `reset_tween` restaura o sprite. |
| 10 e 15 — Jogador | Arma já aponta para a direção inicial; `duracao_invencibilidade` sem acento; carregador apaga as balas na ordem pelo nome; `autoplay` do `AnimationPlayer` removido; `print`s de debug removidos. |
| 12 — Barra duplicada | Já não existia após o merge dos sprites novos. |
| 13 — Controles / fim | Tela de Controles atualizada (Enter atira, Esc pausa). Fase 2 termina na `tela_final.tscn`, que volta ao menu. |
| Trilha sonora | `Boss_fight.flac` convertido para `.ogg` (o Godot não lê FLAC; 20 MB → 1,9 MB) e toca em loop durante a luta. Tiro, recarga e mugido do Boitatá ligados. A branch `soundtrack` tinha marcadores de conflito (`<<<<<<<`) dentro de `player_character.tscn`; removidos. |
| Novo | Menu de pausa (`Scripts/UI/menu_pausa.gd`): Esc → Continuar / Reiniciar fase / Voltar ao menu. |
| Limpeza | Removidos `node.tscn`, `Enemy.tscn`, `Scripts/EnemyTest/` e `test_level.tscn` (não eram usados). `Tilemap1.tscn` foi mantido, mas não é usado: a Fase 1 usa `Mapas/mapa_fase1.tscn`. |

---

## Parte 4 — Branch `v2`: história e a peixeira do Encourado

Base: `fael-v1`.

### História
Muitos anos depois de morto, Lampião descansava em paz debaixo de uma cruz de beira de estrada. Alguém mexeu com as almas dos finados (cruzes arrancadas, velas apagadas, rezas ao contrário) e os mortos acordaram enfurecidos: Lampião e, com ele, o Encourado, o Boitatá e outras lendas. Agora Lampião vai atrás de cada assombração para **caçar o seu descanso**.

### Fluxo
```text
Menu ─ JOGAR ─► introducao.tscn (5 quadros + título; ESC pula)
   └─► Fase 1 (Encourado) — Lampião só tem o revólver
          └─ Encourado morre ─► a peixeira dele cai ─► Lampião pega ─► cartão da peixeira
             ─► "Um forte cheiro de fumaça paira no ar..." — a porteira do norte se abre e a fumaça desce pela estrada ─► Lampião anda até lá
   └─► Fase 2 (Boitatá) — Lampião começa com a peixeira (golpe + aparo)
   └─► tela_final.tscn ("FIM... POR ENQUANTO") ─► Menu
```

### Mudanças
| Onde | O quê |
|---|---|
| `Scenes/Levels/introducao.tscn` + `Scripts/Levels/introducao.gd` | Introdução com texto sendo escrito, cruz com chapéu de couro e vela que apaga/fica vermelha. |
| `player_character.gd` | `tem_peixeira`: sem ela, ESPAÇO não faz nada. |
| `arena_boss.gd` | `jogador_comeca_com_peixeira`, `boss_deixa_peixeira` e textos do cartão da peixeira; cartões genéricos (`_mostrar_cartao`). Grupo "Saída depois da vitória" (`seguir_fumaca`, `ponto_saida`, `porteira`, `celulas_porteira`): abre a porteira, cria a fumaça e espera o jogador chegar. |
| `Scripts/Levels/peixeira_item.gd` | Item da peixeira no chão (cai, brilha, é pego ao encostar). |
| `encourado.gd` | Fase 2 (≤ 50% de vida): para um instante, pendura o bacamarte nas costas e saca a peixeira (sem texto na tela) — uma peixeira longa (~14 px), de dar medo. Mistura tiros com **avanços com faca** (linha vermelha de aviso, trava a direção, 1 ou 2 avanços, golpe 1,6× o tiro). Deixa a peixeira cair ao morrer. |
| `tools/gerar_sprites_encourado.py` | Novas animações `sacar`, `faca_parado`, `faca_andar`, `faca_preparar` e `faca_golpe`. A faca segue o modelo da peixeira do jogador (lâmina branca de 2 px, cabo azul-escuro, corte em crescente branco). As 5 animações antigas não mudaram. |
| `encourado.tscn` e `Ataques/*.tres` | Mais rápido e agressivo: velocidade 185, cooldown 1,2 s, aviso 0,55 s, janela vulnerável 0,9 s, até 8 balas; tiros a 400, leque de 7 balas a 330, rajada de 4 tiros a 420. |
| `tools/gerar_peixeira.py` | Gera `Assets/Itens/peixeira.png` (17x4, no mesmo modelo da peixeira do jogador). |
| Textos | Aberturas das fases, Controles e tela final contam a nova história. |
| `Sounds/ambiente_historia.ogg` + `Scripts/Levels/ambiente_historia.gd` | Som ambiente das telas de história (vento, grilos, zumbido grave e pio de coruja ao longe), em loop, com fade. Toca na introdução, nos cartões das fases e da peixeira e na tela final; para quando a luta começa. Gerado por `tools/gerar_ambiente_historia.py`. |
| `project.godot` | Rolagem (`roll`) mudou de `R` para `Shift`. |
| Textos | Depois do Encourado: "Um forte cheiro de fumaça paira no ar..." (export `texto_fumaca`). |
| Encourado, fase 2: **as luzes se apagam** | Ao chegar em 50% de vida, as velas e lamparinas do mapa se apagam uma a uma (das mais perto do Encourado às mais longe) e a noite escurece (`arena_boss.gd`, grupo "Escuridão": `apagar_luzes_na_fase_2`, `cor_escuridao`). Só sobram o lampião do jogador (um pouco mais forte) e os olhos vermelhos do Encourado (`olhos_no_escuro()`); vento e coruja tocam baixinho por baixo da música. Balas, aviso da facada e o "!" usam `material_sem_sombra.tres` (luz "unshaded") para continuarem visíveis no escuro. Quando ele morre, as luzes reacendem. |

---

# Parte 5 — v3: Fase 3, A Mula sem Cabeça

Depois do Boitatá vem a **Fase 3 — A Capela da Vila** (`Scenes/Levels/fase3_boss.tscn`). O fim do jogo passa a ser depois dela.

## A ideia: a luta anda no ritmo do sino
O sino da capela (`Scripts/Levels/Fase3/sino_capela.gd`) começa a badalar quando a luta começa. **Cada badalada é um ataque da Mula**: ela só começa um galope ou uma volta de fogo na badalada (`_on_badalada` em `mula.gd`). O jogador aprende a ouvir o sino e se preparar.

## Ataques (`Scripts/Bosses/mula.gd`)
| Ataque | Quando | Interação com o cenário |
|---|---|---|
| Galope | badaladas 1 e 2 de cada 3 (linha vermelha avisa a direção) | atropela e põe fogo nos fardos/bancos; derruba as colunas |
| Volta de fogo | a cada 3ª badalada | corre em círculo em volta do jogador e deixa um anel de fogo; incendeia o que estiver no caminho |
| Coice | jogador colado atrás dela | derruba colunas perto |

- **Aparar o galope** (espaço na hora certa) faz a Mula **tropeçar**: fica caída 3 s, o freio de ferro brilha e ela leva **dano em dobro** (`multiplicador_dano_recebido`, lido no `Hurtbox.gd`).
- Durante o galope ela é invulnerável: o jeito de abrir a defesa é o aparo.

## Cenário interativo (`Scripts/Levels/Fase3/`)
- `queimavel.gd` — fardos e bancos: pegam fogo, queimam 6 s, dão dano e **espalham o fogo** para os vizinhos; depois viram carvão e deixam de bloquear.
- `derrubavel.gd` — colunas: tombam no chão e viram obstáculo baixo.
- `destroco.gd` — pedaço do telhado: sombra de aviso (0,9 s), cai, dá dano e deixa entulho por 9 s.

## Fase 2 da Mula (50% da vida) — `arena_capela.gd`
- A capela **pega fogo** (focos no telhado e na torre, fumaça) e a noite fica avermelhada.
- O **sino despenca** da torre no meio do largo (vira obstáculo) e passa a badalar **mais rápido** (2,6 s → 1,7 s).
- A cada badalada caem **destroços em chamas** perto do jogador.
- O galope **ricocheteia** uma vez na parede e deixa um rastro de fogo; o preparo do galope fica mais curto.
- Na vitória o sino para.

## Números (onde mudar)
- Vida/ataque/defesa: `Scenes/Bosses/Mula/mula_stats.tres` (260 de vida).
- Ritmo do sino: `intervalo_fase_1` / `intervalo_fase_2` no nó `ArenaCapela` da cena da fase.
- Velocidade do galope, tempo caída, distância do coice etc.: exports do nó `Mula` (`mula.gd`).

## Arquivos gerados por script
- Sprites da Mula: `tools/gerar_sprites_mula.py`
- Mapa, objetos e tileset da Fase 3: `tools/gerar_fase3.py`
- Sons (sino, desabamento, galope, sopro de fogo): `tools/gerar_sons_fase3.py`
