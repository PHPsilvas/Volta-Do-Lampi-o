class_name AmbienteHistoria
extends AudioStreamPlayer
## Som ambiente das telas de história (sertão à noite): vento, grilos e uma
## coruja ao longe. Toca em loop; use tocar() e parar() para os fades.
## Gerado por tools/gerar_ambiente_historia.py.

const SOM := preload("res://Sounds/ambiente_historia.ogg")
const VOLUME := -6.0

var _tween: Tween


func _init() -> void:
	stream = SOM
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	volume_db = -40.0
	# Continua tocando com o jogo pausado (cartões e menus)
	process_mode = Node.PROCESS_MODE_ALWAYS


func tocar(fade: float = 1.2, volume: float = VOLUME) -> void:
	if not playing:
		volume_db = -40.0
		play(randf() * 10.0)  # começa num ponto diferente a cada vez
	_fade_para(volume, fade)


func parar(fade: float = 0.8) -> void:
	if not playing:
		return
	_fade_para(-40.0, fade)
	_tween.tween_callback(stop)


func _fade_para(alvo: float, duracao: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "volume_db", alvo, duracao)
