class_name Casino
extends RefCounted
## Caja común de las mesas del salón de Bibb (blackjack y ruleta). Toda ganancia sale de aquí para
## que ninguna mesa cobre o pague por su cuenta. Se guarda al instante: cerrar el juego no deshace nada.

## Fichas a nivel 1; suben con Economy, como la tragaperras.
const CHIPS: Array[float] = [10.0, 25.0, 60.0, 120.0]
## Tope por jugada, en veces la ficha mayor.
const MAX_CHIPS: int = 5


static func chip(index: int, level: int = -1) -> int:
	return Economy.price(CHIPS[clampi(index, 0, CHIPS.size() - 1)], GameState.level if level < 0 else level)


static func table_max(level: int = -1) -> int:
	return chip(CHIPS.size() - 1, level) * MAX_CHIPS


## Cobra la apuesta. false = no llega; no se cobra nada.
static func charge(amount: int) -> bool:
	if amount <= 0 or not GameState.spend_shards(amount):
		return false
	_save()
	return true


## Cobra y paga una jugada ya decidida con un solo guardado: nunca queda cobrada y sin pagar.
static func settle(amount: int, won: int) -> bool:
	if amount <= 0 or not GameState.spend_shards(amount):
		return false
	if won > 0:
		GameState.add_shards(won)
	_save()
	return true


## Paga al jugador (apuesta devuelta incluida).
static func pay(amount: int) -> void:
	if amount <= 0:
		return
	GameState.add_shards(amount)
	_save()


static func _save() -> void:
	if SaveManager.has_current():
		SaveManager.save_current()
