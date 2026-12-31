class_name Economy
extends RefCounted
## Referencia única de precios en Esquirlas. Todo lo que se paga en el juego (Bibb, mercado bizarro,
## dispensador, tragaperras, reinicios, lugares) sale de una cifra base a nivel 1 y sube con el nivel.
## Medida: una zona limpia a fondo deja unas 250-350 Esquirlas entre botín, ventas y encargos.

const PRICE_STEP: float = 0.12
## Pasada la Catedral lo que se gana apenas crece: los precios frenan para no despegarse.
const LATE_LEVEL: int = 16
const LATE_STEP: float = 0.05


static func price_factor(level: int) -> float:
	return 1.0 + PRICE_STEP * float(clampi(level, 1, LATE_LEVEL) - 1) + LATE_STEP * float(maxi(0, level - LATE_LEVEL))


static func price(base: float, level: int) -> int:
	return maxi(1, roundi(base * price_factor(level)))
