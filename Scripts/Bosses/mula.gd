class_name MulaSemCabeca
extends Boss
## A Mula sem Cabeça — chefe da Fase 3 (A Capela da Vila).
##
## A luta anda no ritmo do SINO da capela (SinoCapela): a cada badalada ela
## decide o próximo ataque. Tudo o que ela faz mexe com o cenário:
##   - GALOPE: avança em linha reta (com aviso: cava o chão e mostra a linha).
##     Atropela e acende fardos e bancos, derruba as colunas do alpendre e só
##     para no muro. Durante o galope ela não leva dano, mas o golpe pode ser
##     APARADO: ela tropeça, cai e o freio de ferro fica em brasa (dano em dobro).
##   - VOLTA DE FOGO (a cada 3 badaladas): corre em círculo em volta do jogador
##     soltando fogo pelo pescoço, deixando um anel de chamas com uma saída.
##   - COICE: se o jogador ficar atrás dela, ela dá um coice (derruba colunas).
## Fase 2 (50% da vida): o sino despenca e badala mais rápido (quem controla
## isso é a fase), o aviso do galope fica mais curto, o galope deixa rastro de
## fogo e ricocheteia uma vez no muro.
##
## Estados: INATIVO -> RONDAR -> PREPARAR -> GALOPE -> DERRAPAR -> RONDAR
##          GALOPE --aparado--> TROPECAR (vulnerável x2) -> LEVANTAR -> RONDAR
##          RONDAR --3ª badalada--> SOPRO -> DERRAPAR
##          RONDAR --jogador atrás--> COICE -> RONDAR

const GRUPO_APARAVEL := &"ataque_aparavel"
const SOM_GALOPE := preload("res://Sounds/galope.ogg")
const SOM_SOPRO := preload("res://Sounds/sopro_fogo.ogg")

enum Estado { INATIVO, RONDAR, PREPARAR, GALOPE, DERRAPAR, TROPECAR, LEVANTAR, SOPRO, COICE, MORTO }

## O sino que dita o ritmo (a fase liga isto).
@export var sino: SinoCapela

@export_group("Movimento")
@export var velocidade_rondar: float = 210.0
@export var aceleracao: float = 1000.0
@export var distancia_rondar: float = 420.0
@export var tolerancia_distancia: float = 90.0

@export_group("Galope")
@export var velocidade_galope: float = 1250.0
## Tempo máximo galopando (se não bater no muro antes).
@export var duracao_max_galope: float = 1.0
@export var tempo_preparo: float = 0.8
@export var tempo_preparo_fase_2: float = 0.55
## A direção trava este tempo antes de arrancar.
@export var tempo_trava_direcao: float = 0.2
@export var atrito_derrapagem: float = 2800.0
@export var forma_hitbox_galope: Shape2D
@export var centro_corpo: Vector2 = Vector2(0, -80)
## Ricochetes no muro na fase 2.
@export var ricochetes_fase_2: int = 1
## Distância (dos cascos) em que ela atropela fardos/bancos e derruba colunas.
## Ela não colide com o cenário (só com o muro), então passa por cima de tudo.
@export var raio_atropelar: float = 90.0

@export_group("Fraqueza (aparo)")
@export var tempo_caida: float = 3.0
@export var tempo_levantar: float = 0.6
## Dano extra enquanto ela está caída com o freio exposto.
@export var multiplicador_caida: float = 2.0

@export_group("Volta de fogo")
## A cada quantas badaladas ela faz a volta de fogo.
@export var badaladas_por_sopro: int = 3
@export var raio_volta: float = 300.0
@export var velocidade_volta: float = 1000.0
## Quanto do círculo ela percorre (o resto é a saída do anel).
@export var arco_volta_graus: float = 290.0
@export var cena_rastro_fogo: PackedScene
@export var stats_fogo: Stats
@export var distancia_entre_chamas: float = 46.0
@export var duracao_chamas_volta: float = 3.2
@export var duracao_chamas_galope: float = 2.0

@export_group("Coice")
@export var distancia_coice: float = 190.0
@export var tempo_aviso_coice: float = 0.4
@export var recarga_coice: float = 2.5
@export var multiplicador_coice: float = 1.2

## Lido pela Hurtbox: dano em dobro com o freio exposto.
var multiplicador_dano_recebido: float = 1.0

var estado: Estado = Estado.INATIVO
var direcao_galope: Vector2 = Vector2.RIGHT
var _hitbox_galope: Hitbox
var _stats_coice: Stats
var _sentido_rondar: float = 1.0
var _ricochetes_restantes: int = 0
var _bateu_muro: bool = false
var _distancia_desde_chama: float = 0.0
var _badaladas_desde_sopro: int = 0
var _recarga_coice: float = 0.0
var _volta_centro: Vector2
var _volta_angulo: float = 0.0
var _volta_percorrido: float = 0.0
var _volta_sentido: float = 1.0
var _coice_feito: bool = false
var _som_galope: AudioStreamPlayer
var _som_sopro: AudioStreamPlayer
var _luz_freio: PointLight2D

@onready var linha_aviso: Line2D = $LinhaAviso
@onready var freio: Marker2D = $Visual/Freio


func _ready() -> void:
	super()
	linha_aviso.visible = false
	if forma_hitbox_galope == null:
		var c := CircleShape2D.new()
		c.radius = 80.0
		forma_hitbox_galope = c
	_stats_coice = stats.duplicate()
	_stats_coice.base_ataque = stats.base_ataque * multiplicador_coice
	_stats_coice.faction = Stats.Factions.BOSS
	_som_galope = AudioStreamPlayer.new()
	var galope := SOM_GALOPE.duplicate() as AudioStreamOggVorbis
	galope.loop = true
	_som_galope.stream = galope
	_som_galope.volume_db = -4.0
	add_child(_som_galope)
	_som_sopro = AudioStreamPlayer.new()
	_som_sopro.stream = SOM_SOPRO
	add_child(_som_sopro)
	_luz_freio = _criar_luz(Color(1.0, 0.45, 0.15), 0.0, 1.2)
	freio.add_child(_luz_freio)
	if sino:
		sino.badalou.connect(_on_badalada)
	_sentido_rondar = 1.0 if randf() < 0.5 else -1.0


func _criar_luz(cor: Color, energia: float, escala: float) -> PointLight2D:
	var luz := PointLight2D.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	luz.texture = tex
	luz.color = cor
	luz.energy = energia
	luz.texture_scale = escala
	return luz


#------------------------------------------------------------------
#                      CONTRATO DO APARO
#-----------------------------------------------------------------

## Chamado pelo aparo do jogador. Só vale durante o galope.
func aparado() -> bool:
	if morto or estado != Estado.GALOPE:
		return false
	_mudar_estado(Estado.TROPECAR)
	pediu_tremor.emit(12.0)
	return true


#------------------------------------------------------------------
#                      CICLO DA LUTA
#-----------------------------------------------------------------

func _ao_iniciar_luta() -> void:
	_mudar_estado(Estado.RONDAR)


## A cada badalada do sino ela decide o próximo ataque.
func _on_badalada(_numero: int) -> void:
	if not luta_ativa or morto or estado != Estado.RONDAR:
		return
	_badaladas_desde_sopro += 1
	if _badaladas_desde_sopro >= badaladas_por_sopro:
		_badaladas_desde_sopro = 0
		_mudar_estado(Estado.SOPRO)
	else:
		_mudar_estado(Estado.PREPARAR)


func _processar_estado(delta: float) -> void:
	_recarga_coice = maxf(0.0, _recarga_coice - delta)
	match estado:
		Estado.RONDAR:
			_processar_rondar(delta)
		Estado.PREPARAR:
			_processar_preparar(delta)
		Estado.GALOPE:
			velocity = direcao_galope * velocidade_galope
			if tempo_estado >= duracao_max_galope:
				_mudar_estado(Estado.DERRAPAR)
		Estado.DERRAPAR:
			_frear(delta, atrito_derrapagem)
			var pausa := 0.35 + (0.5 if _bateu_muro else 0.0)
			if velocity.length() < 10.0 and tempo_estado >= pausa:
				_mudar_estado(Estado.RONDAR)
		Estado.TROPECAR:
			_frear(delta, aceleracao * 2.0)
			if tempo_estado >= tempo_caida:
				_mudar_estado(Estado.LEVANTAR)
		Estado.LEVANTAR:
			_frear(delta, aceleracao)
			if tempo_estado >= tempo_levantar:
				_mudar_estado(Estado.RONDAR)
		Estado.SOPRO:
			_processar_sopro(delta)
		Estado.COICE:
			_processar_coice(delta)


func _depois_de_mover(delta: float) -> void:
	match estado:
		Estado.GALOPE:
			_galope_e_cenario()
			_soltar_chamas(delta, duracao_chamas_galope, fase >= 2)
		Estado.SOPRO:
			_soltar_chamas(delta, duracao_chamas_volta, true)
			_atropelar_perto()
		Estado.RONDAR:
			if get_slide_collision_count() > 0:
				_sentido_rondar *= -1.0
			var rapidez := velocity.length()
			if rapidez > 12.0:
				_tocar(&"trotar")
				sprite.speed_scale = clampf(rapidez / velocidade_rondar, 0.6, 1.3)
			else:
				_tocar(&"parado")
				sprite.speed_scale = 1.0


func _mudar_estado(novo: Estado) -> void:
	estado = novo
	tempo_estado = 0.0
	sprite.speed_scale = 1.0
	match novo:
		Estado.RONDAR:
			invulneravel = false
			multiplicador_dano_recebido = 1.0
			_parar_telegrafo()
			linha_aviso.visible = false
			_remover_hitbox()
			_som_galope.stop()
			_luz_freio.energy = 0.0
		Estado.PREPARAR:
			direcao_galope = _direcao_ate_alvo(global_position + centro_corpo)
			_olhar_para_direcao(direcao_galope)
			linha_aviso.visible = true
			_iniciar_telegrafo()
			sprite.play(&"preparar")
		Estado.GALOPE:
			_parar_telegrafo()
			linha_aviso.visible = false
			invulneravel = true
			_bateu_muro = false
			_distancia_desde_chama = 0.0
			_ricochetes_restantes = ricochetes_fase_2 if fase >= 2 else 0
			velocity = direcao_galope * velocidade_galope
			_olhar_para_direcao(direcao_galope)
			_criar_hitbox_galope()
			sprite.play(&"galopar")
			_som_galope.play()
		Estado.DERRAPAR:
			invulneravel = false
			_remover_hitbox()
			_som_galope.stop()
			sprite.play(&"parado")
		Estado.TROPECAR:
			_remover_hitbox()
			_parar_telegrafo()
			linha_aviso.visible = false
			_som_galope.stop()
			invulneravel = false
			multiplicador_dano_recebido = multiplicador_caida
			velocity = direcao_galope * 380.0 # ainda escorrega um pouco
			sprite.play(&"tropecar")
			var t := create_tween()
			t.tween_property(_luz_freio, "energy", 1.6, 0.3)
		Estado.LEVANTAR:
			multiplicador_dano_recebido = 1.0
			sprite.play(&"levantar")
			create_tween().tween_property(_luz_freio, "energy", 0.0, 0.4)
		Estado.SOPRO:
			invulneravel = true
			_iniciar_volta()
			sprite.play(&"soprar")
			_som_sopro.play()
			_som_galope.play()
		Estado.COICE:
			_coice_feito = false
			_iniciar_telegrafo()
			sprite.play(&"parado")


#------------------------------------------------------------------
#                      RONDAR E COICE
#-----------------------------------------------------------------

func _processar_rondar(delta: float) -> void:
	var para_alvo := alvo.global_position - global_position
	var distancia := para_alvo.length()
	var dir := para_alvo / maxf(distancia, 0.001)
	var radial := 0.0
	if distancia > distancia_rondar + tolerancia_distancia:
		radial = 1.0
	elif distancia < distancia_rondar - tolerancia_distancia:
		radial = -0.7
	var movimento := (dir * radial + dir.orthogonal() * _sentido_rondar).normalized()
	velocity = velocity.move_toward(movimento * velocidade_rondar, aceleracao * delta)
	# Jogador colado atrás dela: coice (checa antes de ela se virar pro jogador)
	if distancia < distancia_coice and _recarga_coice <= 0.0 and _jogador_atras():
		_mudar_estado(Estado.COICE)
		return
	_olhar_para_alvo()


func _jogador_atras() -> bool:
	var frente := Vector2(signf(visual.scale.x), 0.0)
	return (alvo.global_position - global_position).dot(frente) < 0.0


func _processar_coice(delta: float) -> void:
	_frear(delta, aceleracao * 3.0)
	if not _coice_feito and tempo_estado >= tempo_aviso_coice:
		_coice_feito = true
		_parar_telegrafo()
		sprite.play(&"coice")
		var atras := Vector2(-signf(visual.scale.x), 0.0)
		var forma := CircleShape2D.new()
		forma.radius = 85.0
		var golpe := Hitbox.new(_stats_coice, 0.2, forma, HitLog.new(), false)
		golpe.position = centro_corpo + atras * 120.0 + Vector2(0, 30)
		add_child(golpe)
		Derrubavel.derrubar_perto(get_tree(), global_position + atras * 120.0, 150.0)
		pediu_tremor.emit(6.0)
		_recarga_coice = recarga_coice
	if tempo_estado >= tempo_aviso_coice + 0.45:
		_mudar_estado(Estado.RONDAR)


#------------------------------------------------------------------
#                      GALOPE
#-----------------------------------------------------------------

func _processar_preparar(delta: float) -> void:
	_frear(delta, aceleracao * 3.0)
	var preparo := tempo_preparo_fase_2 if fase >= 2 else tempo_preparo
	var travada := tempo_estado >= preparo - tempo_trava_direcao
	if not travada:
		direcao_galope = _direcao_ate_alvo(global_position + centro_corpo)
		_olhar_para_direcao(direcao_galope)
	var alcance := velocidade_galope * minf(duracao_max_galope, 0.9)
	linha_aviso.points = PackedVector2Array([centro_corpo, centro_corpo + direcao_galope * alcance])
	linha_aviso.default_color = Color(1.0, 0.85, 0.6, 0.55) if travada else Color(1.0, 0.25, 0.1, 0.3)
	if tempo_estado >= preparo:
		_mudar_estado(Estado.GALOPE)


## O que o galope faz com o cenário: atropela fardos e bancos (acende e tira
## do caminho), derruba colunas e para (ou ricocheteia) no muro.
func _galope_e_cenario() -> void:
	_atropelar_perto()
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var obj := col.get_collider()
		if _atropelar(obj):
			continue
		if col.get_normal().dot(direcao_galope) < -0.5:
			if _ricochetes_restantes > 0:
				_ricochetes_restantes -= 1
				direcao_galope = direcao_galope.bounce(col.get_normal()).normalized()
				_olhar_para_direcao(direcao_galope)
				tempo_estado = 0.0
				pediu_tremor.emit(10.0)
				# Novo HitLog: o ricochete pode acertar de novo
				_criar_hitbox_galope()
			else:
				_bateu_muro = true
				pediu_tremor.emit(14.0)
				_mudar_estado(Estado.DERRAPAR)
			return


## Atropela/derruba tudo que estiver perto dos cascos (não depende de colisão).
func _atropelar_perto() -> void:
	for grupo in [Derrubavel.GRUPO, Queimavel.GRUPO]:
		for obj in get_tree().get_nodes_in_group(grupo):
			if obj.global_position.distance_to(global_position) < raio_atropelar:
				_atropelar(obj)


## Devolve true se o objeto era do cenário e foi atropelado (não é parede).
func _atropelar(obj: Object) -> bool:
	if obj is Derrubavel:
		if not obj.caido:
			obj.derrubar(direcao_galope)
			pediu_tremor.emit(8.0)
		return true
	if obj is Queimavel:
		obj.atropelar()
		return true
	return false


func _criar_hitbox_galope() -> void:
	_remover_hitbox()
	_hitbox_galope = Hitbox.new(stats, 0.0, forma_hitbox_galope, HitLog.new(), false)
	_hitbox_galope.position = centro_corpo
	_hitbox_galope.add_to_group(GRUPO_APARAVEL)
	_hitbox_galope.set_meta("origem", self)
	add_child(_hitbox_galope)


func _remover_hitbox() -> void:
	if _hitbox_galope and is_instance_valid(_hitbox_galope):
		_hitbox_galope.queue_free()
	_hitbox_galope = null


#------------------------------------------------------------------
#                      VOLTA DE FOGO
#-----------------------------------------------------------------

func _iniciar_volta() -> void:
	# Centro: o jogador, afastado das bordas para o anel caber na arena
	var margem := raio_volta + 80.0
	_volta_centro = Vector2(clampf(alvo.global_position.x, margem, 1728.0 - margem),
		clampf(alvo.global_position.y, margem, 1536.0 - margem))
	_volta_angulo = (global_position - _volta_centro).angle()
	_volta_percorrido = 0.0
	_volta_sentido = 1.0 if randf() < 0.5 else -1.0
	_distancia_desde_chama = 0.0


func _processar_sopro(_delta: float) -> void:
	var alvo_pos := _volta_centro + Vector2.from_angle(_volta_angulo) * raio_volta
	var para := alvo_pos - global_position
	if para.length() < 60.0:
		# Avança o ponto alvo ao longo do círculo
		var passo := velocidade_volta / raio_volta * get_physics_process_delta_time()
		_volta_angulo += passo * _volta_sentido
		_volta_percorrido += passo
	velocity = para.normalized() * velocidade_volta if para.length() > 1.0 else Vector2.ZERO
	_olhar_para_direcao(velocity)
	if _volta_percorrido >= deg_to_rad(arco_volta_graus) or tempo_estado > 4.5:
		_mudar_estado(Estado.DERRAPAR)


func _soltar_chamas(delta: float, duracao: float, ligado: bool) -> void:
	if not ligado or cena_rastro_fogo == null:
		return
	_distancia_desde_chama += velocity.length() * delta
	if _distancia_desde_chama < distancia_entre_chamas:
		return
	_distancia_desde_chama = 0.0
	var chama := cena_rastro_fogo.instantiate() as Node2D
	if chama.has_method("configurar"):
		chama.call("configurar", stats_fogo if stats_fogo else stats, duracao)
	get_parent().add_child(chama)
	chama.global_position = global_position
	_registrar_perigo(chama)
	Queimavel.incendiar_perto(get_tree(), global_position, 80.0)


#------------------------------------------------------------------
#                      FASES E MORTE
#-----------------------------------------------------------------

func _ao_mudar_fase(_nova_fase: int) -> void:
	# A fase cuida do sino e da capela; aqui só um relincho de fúria visual
	pediu_tremor.emit(10.0)


func _ao_morrer() -> void:
	estado = Estado.MORTO
	_remover_hitbox()
	linha_aviso.visible = false
	_som_galope.stop()
	multiplicador_dano_recebido = 1.0
	sprite.play(&"caida")
	_luz_freio.energy = 2.0


func _ao_terminar_animacao() -> void:
	match sprite.animation:
		&"tropecar":
			if estado == Estado.TROPECAR:
				sprite.play(&"caida")
		&"levantar":
			if estado == Estado.LEVANTAR or estado == Estado.RONDAR:
				sprite.play(&"parado")
		&"coice":
			if estado == Estado.RONDAR:
				sprite.play(&"parado")
