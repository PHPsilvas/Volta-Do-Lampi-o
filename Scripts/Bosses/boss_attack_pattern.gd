class_name BossAttackPattern
extends BossAtaque
## Descreve um ataque de projéteis do boss. Crie arquivos .tres com este
## recurso para montar novos ataques sem mexer no código.
## (nome e peso vêm de BossAtaque)

## Projéteis disparados de uma vez em cada rajada.
@export_range(1, 15) var quantidade_por_rajada: int = 1
## Abertura total do leque, em graus (0 = todos na mesma direção).
@export_range(0.0, 180.0) var angulo_leque: float = 0.0
## Quantas rajadas o ataque dispara.
@export_range(1, 10) var rajadas: int = 1
## Pausa entre rajadas, em segundos.
@export var intervalo_rajadas: float = 0.4
## Se verdadeiro, mira de novo no jogador a cada rajada.
@export var mirar_cada_rajada: bool = true
## Velocidade dos projéteis deste ataque.
@export var velocidade_projetil: float = 260.0
