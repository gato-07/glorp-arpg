class_name HeroLook
extends RefCounted
## Apariencia ya resuelta a rampas de color. Espera un diccionario saneado por HeroArt.sanitize().

var skin: Array[Color]
var hair: Array[Color]
var cloth: Array[Color]
var trim: Array[Color]
var eye: Color
var hair_style: int
var face: int
var headgear: int
var outfit: int
var cape: int


func _init(a: Dictionary) -> void:
	skin = PixelBrush.ramp(HeroArt.option_swatch("skin", a["skin"]), 0.72)
	hair = PixelBrush.ramp(HeroArt.option_swatch("hair_color", a["hair_color"]), 0.95)
	cloth = PixelBrush.ramp(HeroArt.option_swatch("outfit_color", a["outfit_color"]), 0.95)
	trim = PixelBrush.ramp(HeroArt.option_swatch("accent_color", a["accent_color"]))
	eye = HeroArt.option_swatch("eyes", a["eyes"])
	hair_style = a["hair"]
	face = a["face"]
	headgear = a["headgear"]
	outfit = a["outfit"]
	cape = a["cape"]
