class_name BiomeArtVariants
extends RefCounted
## Alta de las variantes de props de bioma: superficie (ciénaga, cumbre, glaciar, osario, vías) y
## lejanas y subterráneas (dunas, colmena, archivo, fábrica, cavernas).


static func register_variants() -> void:
	BiomeArtSurface.register_variants()
	BiomeArtDeep.register_variants()
