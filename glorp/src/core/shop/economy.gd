class_name Economy
extends RefCounted
## Referencia única de precios en Esquirlas. Todo lo que se paga en el juego (Bibb, mercado bizarro,
## dispensador, tragaperras, reinicios, lugares) sale de una cifra base a nivel 1 y sube con el nivel.
## Medida: una zona limpia a fondo deja unas 250-350 Esquirlas entre botín, ventas y encargos.

const PRICE_STEP: float = 0.12


static func price_factor(level: int) -> float:
	return 1.0 + PRICE_STEP * float(maxi(1, level) - 1)


static func price(base: float, level: int) -> int:
	return maxi(1, roundi(base * price_factor(level)))
