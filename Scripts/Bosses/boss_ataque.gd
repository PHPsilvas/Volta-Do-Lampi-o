class_name BossAtaque
extends Resource
## Base de todo ataque de boss. Os ataques concretos (projéteis, investidas...)
## herdam daqui para poderem ser sorteados pelo mesmo código em Boss.

@export var nome: String = "Ataque"
## Chance relativa de este ataque ser escolhido.
@export var peso: float = 1.0
