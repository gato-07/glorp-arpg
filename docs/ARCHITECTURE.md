# Arquitectura de GLORP ARPG (Godot 4.8)

Action RPG Pixel Art Top-Down 3/4 con estética **medieval, épica, tecnológica y bizarra** (*Risk of Rain 2* × *Diablo 2*) e inventario en grilla 1×1 stackeable estilo *Terraria*. Sin clases fijas: el **Errante de Petrichor** sube sus atributos con la maestra Orvelia en el lobby (`+5` puntos iniciales y `+5` por nivel) y combina habilidades de cualquiera de los **6 árboles extensibles** (`+2` puntos iniciales y `+1` por nivel).

## Estructura de carpetas

```text
glorp-arpg/
├── docs/
│   └── ARCHITECTURE.md
└── glorp/
    ├── project.godot          # 640×360 (escala 1280×720), Nearest filter, autoloads (EventBus, GameState, SoundManager, MusicManager)
    ├── src/
    │   ├── core/
    │   │   ├── enums.gd       # DamageType, WeaponAttackStyle (7), ZoneType (5), ItemRarity, EquipSlot, etc.
    │   │   ├── event_bus.gd   # Autoload EventBus + InputMap por código (R, T, M)
    │   │   ├── game_state.gd  # Autoload GameState (stats, skill_tree, Furia Berserker, inventario, equipo, XP)
    │   │   ├── sound_manager.gd  # Autoload SoundManager (32 SFX procedurales AudioStreamWAV, 12 canales pooled)
    │   │   ├── stats/         # StatBlock, ComputedStats, StatCalculator
    │   │   ├── skills/        # SkillNodeDefinition, SkillTreeDefinition, SkillTreeDatabase (6 árboles), SkillTreeState
    │   │   ├── items/         # ItemData (attack_style, affinity_tree), AffixData, ItemInstance
    │   │   ├── inventory/     # Inventory (8×5 = 40 slots 1×1), Equipment (10 ranuras, 1H/2H atómico)
    │   │   ├── loot/          # AffixDatabase, ItemDatabase (22 armas, ítems RoR2, 12 Únicos), LootGenerator (afinidad por árbol)
    │   │   └── world/         # ZoneData (boss_type), ZoneGenerator (5 zonas grandes + BFS)
    │   ├── render/
    │   │   └── pixel_art_factory.gd  # Sprites, animaciones multi-frame, biomas, 4 bosses, shadow_clone e iconos
    │   ├── entities/          # Player (7 estilos de arma + 12 skills), ShadowCloneEntity, TurretEntity, BossEntity (4 bosses), Enemy, Projectile (boomerang), LootDrop, WorldInteractable
    │   ├── world/             # WorldRoot (partículas por bioma + VFX + bosses por zona), ZoneRenderer (props animados + halos aditivos), FloatingText
    │   └── ui/                # UiTheme, TitleScreen, HUD (toggle mute + estilo arma), SkillTreePanel (6 árboles), InventoryPanel, CharacterPanel, MinimapOverlay, WaypointModal (5 zonas), ItemTooltip
    └── tests/
        └── run_tests.gd       # Suite unitaria e integración headless
```

## Los 6 Árboles de Habilidades (8 nodos cada uno, 48 en total, extensible)

Los 4 nodos base están en `skill_tree_database.gd`; la expansión (4 más por árbol), en `skill_tree_expansion.gd`. El jugador los desbloquea y mejora en cualquier lugar con `T`.

| Árbol | Base | Expansión |
| --- | --- | --- |
| Clérigo | Égida del Alba, Voto de Luz, Martillo Sagrado, Consagración | Juicio del Cénit, Suelo Sacrosanto, Vidriera Quebrada, Reliquia del Mártir |
| Mago | Descarga Arcana, Mente Cristalina, Nova Astral, Eco de Maná | Ventisca Cronal, Meteoro del Astrolabio, Satélites Arcanos, Lucidez Prismática |
| Brujo | Lanza del Vacío, Pacto Sanguíneo, Maldición de Entropía, Cosecha Abisal | Estigma Voraz, Tentáculo del Umbral, Contrato de Hemorragia, Siega Final |
| Ingeniero | Descarga Tesla, Bobinado Sobrecargado, Torreta Viscosa, Enjambre Biomecánico | Minas Percutoras, Dron Avispón, Blindaje Reactivo, Reloj Desbocado |
| Ninja | Clones de Sombra, Paso Fantasma, Abanico de Shurikens, Emboscada Letal | Bomba de Hollín, Senda de Cuchillas, Filo de Cicuta, Reflejo de Humo |
| Orco | Torbellino de Sangre, Piel de Hierro, Grito de Guerra, Furia Berserker | Salto Demoledor, Tótem de Guerra, Hacha Carnicera, Festín de Cráneos |

La lógica de las nuevas habilidades vive en `src/entities/skills/`. Iconos en `src/render/skill_icon_art.gd`.

## Lobby, comercio y maestra

- `hub` (48×32): bazar de **Bibb Tresbolsas** (`Kind.MERCHANT` → `EventBus.shop_requested` → `ShopPanel`) y patio de **Orvelia, la Séptima Mano** (`Kind.TRAINER` → `trainer_requested` → `TrainerPanel`, único lugar donde se gastan puntos de atributo).
- `src/core/shop/merchant_stock.gd`: precios, ofertas y reposición (al subir de nivel o derrotar un jefe).
- NPCs y mobiliario del lobby: `src/render/npc_art.gd`.
- Efectos de muerte: `src/world/death_fx.gd` (partículas limitadas, hit-stop en campeones y jefes).

## Audio

- `SoundManager`: buses `Master`/`Music`/`SFX`, `set_bus_volume(bus, 0..1)`, `get_bus_volume(bus)`, silencio y guardado en `user://settings.cfg`. Síntesis de SFX en `src/core/audio/sfx_synth.gd`.
- `MusicManager.play_theme(id)`: compone en segundo plano. Las partituras (tempo, compás, acordes, timbres) son datos en `src/core/audio/music_themes.gd`; el motor está en `music_composer.gd`.
- `SettingsPanel`: sliders General / Música / Efectos, desde el título y la pausa.

## Los 7 Estilos de Ataque de Arma

`Corte (SWING)`, `Estocada (THRUST)`, `Proyectil (PROJECTILE)`, `Escopeta (BURST_SHOT)`, `Rayo (BEAM)`, `Búmeran (BOOMERANG)` e `Impacto Sísmico (NOVA_SLAM)`. Los drops y afijos se ponderan según los puntos invertidos en cada árbol de habilidad.

## Las 5 Zonas y sus 4 Jefes

| Zona | Tamaño | Jefe |
| --- | --- | --- |
| Bastión de Petrichor (`hub`) | `48×32` | — (Lobby) |
| Páramo de Esporas (`overworld`) | `66×50` | **Matriarca Fúngica** (`boss_matriarch`) |
| Forja Cenicienta (`ashen_foundry`) | `72×56` | **Coloso de Escoria** (`boss_colossus`) |
| Páramo Cristalino (`crystal_glacier`) | `74×56` | **Serafín Criogénico** (`boss_seraph`) |
| Catedral de la Bobina Oscura (`dungeon_boss`) | `64×50` | **Arconte Crono-Viscoso** (`boss_archon`) |

## Cómo ejecutar el juego y los tests

```powershell
# Jugar directamente
& 'E:\T3\Godot_v4.8-stable_win64.exe' --path 'E:\T3\arpg\glorp-arpg\glorp'

# Abrir en el editor y pulsar F5
& 'E:\T3\Godot_v4.8-stable_win64.exe' --path 'E:\T3\arpg\glorp-arpg\glorp' -e

# Reimportar caché de clases e imports
& 'E:\T3\Godot_v4.8-stable_win64_console.exe' --headless --path 'E:\T3\arpg\glorp-arpg\glorp' --import

# Correr todas las suites en paralelo (~30 s, no toca tus ajustes)
powershell -ExecutionPolicy Bypass -File E:\T3\arpg\glorp-arpg\glorp\tests\run_parallel.ps1

# Correr toda la suite en un solo proceso
& 'E:\T3\Godot_v4.8-stable_win64_console.exe' --headless --path 'E:\T3\arpg\glorp-arpg\glorp' --script res://tests/run_tests.gd
```
