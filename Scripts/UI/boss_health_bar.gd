class_name BossHealthBar
extends CanvasLayer
## Barra de vida grande no rodapé da tela, no estilo soulslike.
## Aparece quando a luta começa e some quando o boss é derrotado.
## Fica cinza enquanto o boss está invulnerável.

@export var boss: Boss
@export var cor_vulneravel: Color = Color(0.62, 0.08, 0.06)
@export var cor_invulneravel: Color = Color(0.42, 0.42, 0.46)

@onready var painel: Control = $Painel
@onready var nome_label: Label = $Painel/Nome
@onready var barra: ProgressBar = $Painel/Barra

var _estilo_vida: StyleBoxFlat


func _ready() -> void:
	painel.visible = false
	# Cópia própria do estilo, para mudar a cor sem afetar outras barras
	_estilo_vida = (barra.get_theme_stylebox("fill") as StyleBoxFlat).duplicate()
	barra.add_theme_stylebox_override("fill", _estilo_vida)
	if boss:
		vincular(boss)


func vincular(_boss: Boss) -> void:
	boss = _boss
	nome_label.text = boss.nome_boss.to_upper()
	boss.stats.vida_mudou.connect(_on_vida_mudou)
	boss.luta_iniciada.connect(func(): painel.visible = true)
	boss.boss_derrotado.connect(func(): painel.visible = false)
	boss.vulnerabilidade_mudou.connect(_on_vulnerabilidade_mudou)
	barra.max_value = boss.stats.vida_maxima_atual
	barra.value = boss.stats.vida
	_on_vulnerabilidade_mudou(not boss.invulneravel)


func _on_vida_mudou(vida: float, vida_maxima: float) -> void:
	barra.max_value = vida_maxima
	barra.value = vida


func _on_vulnerabilidade_mudou(vulneravel: bool) -> void:
	var cor := cor_vulneravel if vulneravel else cor_invulneravel
	create_tween().tween_property(_estilo_vida, "bg_color", cor, 0.15)
