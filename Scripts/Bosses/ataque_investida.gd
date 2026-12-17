class_name AtaqueInvestida
extends BossAtaque
## Uma sequência de investidas (dashes) do Boitatá.
## Crie arquivos .tres com este recurso para montar novas sequências.

## Quantas investidas seguidas, sem voltar a rodear entre elas.
@export_range(1, 6) var quantidade: int = 1
@export var velocidade: float = 1100.0
## Duração máxima de cada investida, em segundos (alcance = velocidade x duração).
@export var duracao: float = 0.55
## Aviso antes da primeira investida (raspa o casco, linha no chão).
@export var tempo_preparo: float = 0.9
## Multiplica o aviso das investidas seguintes da sequência.
@export_range(0.2, 1.0) var fator_preparo_encadeado: float = 0.7
## Pausa (derrapagem) entre uma investida e a próxima.
@export var pausa_entre: float = 0.35
## Se verdadeiro, mira de novo no jogador antes de cada investida.
@export var mirar_novamente: bool = true
## Na fase 2, deixa um rastro de fogo pelo caminho.
@export var deixa_rastro: bool = true
