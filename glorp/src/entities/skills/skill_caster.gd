class_name SkillCaster
extends RefCounted
## Registro id de habilidad -> handler.
## Para añadir una habilidad activa nueva:
##   1. SkillTreeDatabase.register_node("mage", nodo)  con nodo.is_active = true
##   2. SkillCaster.register("mi_habilidad", func(ctx: SkillContext) -> bool: ...; return true)
## Un handler devuelve false si no pudo lanzarse (se reembolsa el maná y no gasta enfriamiento).

static var _handlers: Dictionary = {}
static var _initialized: bool = false


static func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	for group: Dictionary in [
		ClericSkills.handlers(), MageSkills.handlers(), WarlockSkills.handlers(),
		EngineerSkills.handlers(), NinjaSkills.handlers(), OrcSkills.handlers(),
	]:
		_handlers.merge(group, false)


static func register(skill_id: String, handler: Callable) -> void:
	_ensure_initialized()
	_handlers[skill_id] = handler


static func has_handler(skill_id: String) -> bool:
	_ensure_initialized()
	return _handlers.has(skill_id)


static func cast(ctx: SkillContext) -> bool:
	_ensure_initialized()
	if not _handlers.has(ctx.node.id):
		push_warning("Habilidad sin handler: %s" % ctx.node.id)
		return false
	return bool((_handlers[ctx.node.id] as Callable).call(ctx))
