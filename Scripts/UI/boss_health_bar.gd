class_name BossHealthBar
extends CanvasLayer
## Barra de vida grande no rodapé da tela, no estilo soulslike.
## Aparece quando a luta começa e some quando o boss é derrotado.

@export var boss: Encourado

@onready var painel: Control = $Painel
@onready var nome_label: Label = $Painel/Nome
@onready var barra: ProgressBar = $Painel/Barra


func _ready() -> void:
	painel.visible = false
	if boss:
		vincular(boss)


func vincular(_boss: Encourado) -> void:
	boss = _boss
	nome_label.text = boss.nome_boss.to_upper()
	boss.stats.vida_mudou.connect(_on_vida_mudou)
	boss.luta_iniciada.connect(func(): painel.visible = true)
	boss.boss_derrotado.connect(func(): painel.visible = false)
	barra.max_value = boss.stats.vida_maxima_atual
	barra.value = boss.stats.vida


func _on_vida_mudou(vida: float, vida_maxima: float) -> void:
	barra.max_value = vida_maxima
	barra.value = vida
