class_name Derrubavel
extends StaticBody2D
## Coluna do alpendre da Capela. Quando a Mula passa galopando por ela (ou dá
## um coice perto), a coluna tomba para o lado e vira entulho baixo, que ainda
## serve de cobertura. O nó raiz é escalado por 4.

signal caiu(objeto: Derrubavel)

const GRUPO := &"derrubavel"

## Tamanho da colisão depois de caída, em pixels da arte (antes da escala 4).
@export var tamanho_caido: Vector2 = Vector2(30, 7)

var caido: bool = false


func _ready() -> void:
	add_to_group(GRUPO)


## Derruba as colunas a até 'raio' de 'pos' (coice da Mula).
static func derrubar_perto(arvore: SceneTree, pos: Vector2, raio: float) -> void:
	for c in arvore.get_nodes_in_group(GRUPO):
		if c is Derrubavel and c.global_position.distance_to(pos) <= raio:
			c.derrubar(c.global_position - pos)


func derrubar(direcao: Vector2) -> void:
	if caido:
		return
	caido = true
	var lado := 1.0 if direcao.x >= 0.0 else -1.0
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite:
		# O sprite tem a origem no pé: gira em volta da base, como uma coluna caindo
		var t := create_tween()
		t.tween_property(sprite, "rotation", lado * PI / 2.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(sprite, "rotation", lado * (PI / 2.0 - 0.06), 0.06)
		t.tween_property(sprite, "rotation", lado * PI / 2.0, 0.06)
	var colisao := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if colisao:
		var forma := RectangleShape2D.new()
		forma.size = tamanho_caido
		colisao.set_deferred("shape", forma)
		colisao.set_deferred("position", Vector2(lado * tamanho_caido.x / 2.0, -tamanho_caido.y / 2.0))
	_poeira(lado)
	caiu.emit(self)


func _poeira(lado: float) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 18
	p.lifetime = 0.9
	p.position = Vector2(lado * tamanho_caido.x * 0.5, -2)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(tamanho_caido.x * 0.5, 2)
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 22.0
	p.gravity = Vector2(0, 12)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color(0.85, 0.8, 0.72, 0.7)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2, false).timeout.connect(p.queue_free)
