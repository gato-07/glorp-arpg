# Arquitectura de GLORP ARPG (Godot 4.8)

Action RPG Pixel Art Top-Down 3/4 con estética **medieval, épica, tecnológica y bizarra** (*Risk of Rain 2* × *Diablo 2*) e inventario en grilla 1×1 stackeable estilo *Terraria*. Sin clases fijas: el **Errante de Petrichor** sube sus atributos con la maestra Orvelia en el lobby (`+5` puntos iniciales y `+3` por nivel) y combina habilidades de cualquiera de los **6 árboles extensibles** (`+2` puntos iniciales y `+1` por nivel).

## Estructura de carpetas

```text
glorp-arpg/
├── docs/
│   └── ARCHITECTURE.md
└── glorp/
    ├── project.godot          # 640×360 (escala 1280×720), Nearest filter, autoloads (EventBus, GameState, SoundManager, MusicManager, SaveManager)
    ├── src/
    │   ├── core/
    │   │   ├── enums.gd       # DamageType, WeaponAttackStyle (7), ZoneType (7), ItemRarity, EquipSlot, etc.
    │   │   ├── event_bus.gd   # Autoload EventBus + InputMap por código (R, T, M)
    │   │   ├── game_state.gd  # Autoload GameState (stats, skill_tree, Furia Berserker, inventario, equipo, XP)
    │   │   ├── sound_manager.gd  # Autoload SoundManager (32 SFX procedurales AudioStreamWAV, 12 canales pooled)
    │   │   ├── stats/         # StatBlock, ComputedStats, StatCalculator
    │   │   ├── skills/        # SkillNodeDefinition, SkillTreeDefinition, SkillTreeDatabase (6 árboles), SkillTreeState
    │   │   ├── items/         # ItemData, AffixData, ItemInstance (to_dict/from_dict), ConsumableEffects, BuffState
    │   │   ├── inventory/     # Inventory (8×5 = 40 slots 1×1), Equipment (12 ranuras, 1H/2H atómico), ItemMover (arrastrar y soltar)
    │   │   ├── loot/          # AffixDatabase, ItemDatabase + item_catalog_extra (159 bases con consumibles, encargos y exclusivos; 29 Únicos), LootGenerator (afinidad por árbol)
    │   │   └── world/         # ZoneRegistry (orden, nivel y jefe de cada zona), ZoneData, ZoneGenerator, ZoneBuilder y zones/ (un generador por zona)
    │   │   ├── balance/       # ZoneDifficulty (vida y daño por zona), ProjectileTuning (velocidad y armas de fuego), SkillTuning (espera, maná y daño de cada habilidad)
    │   │   └── codex/         # CodexData (fichas)
    │   ├── render/
    │   │   └── pixel_art_factory.gd  # Sprites, animaciones multi-frame, biomas, 6 bosses, shadow_clone e iconos
    │   ├── entities/          # Player (7 estilos de arma + 12 skills), ShadowCloneEntity, TurretEntity, BossEntity (6 bosses, un cerebro por jefe en bosses/), Enemy, Projectile (boomerang), LootDrop, WorldInteractable
    │   ├── net/               # Cooperativo: Net (autoload), NetWorld, RemotePlayer, NetFx, SkillGhosts, RoomCode, LanDiscovery, PortMapper, NetBridge, RoomBeacon, NetTunnel
    │   ├── world/             # WorldRoot (partículas por bioma + VFX + bosses por zona), ZoneRenderer (props animados + halos aditivos), FloatingText
    │   └── ui/                # UiTheme, TitleScreen, HUD (toggle mute + estilo arma), SkillTreePanel (6 árboles), InventoryPanel, CharacterPanel, MinimapOverlay, WaypointModal (zonas y cavernas), CodexPanel, ZoneTransition, ItemTooltip
    └── tests/
        └── run_tests.gd       # Suite unitaria e integración headless
```

## Los 6 Árboles de Habilidades (76 nodos en total, extensible)

Los 4 nodos base están en `skill_tree_database.gd`; la expansión (4 más por árbol), en `skill_tree_expansion.gd`; la maestría (2 activas y 1 pasiva más), en `skill_tree_mastery.gd`; la segunda culminante de cada árbol (nivel 4, 10 puntos) y cuatro bufos activos (4 puntos), en `skill_tree_ultimate.gd`. Se equipan hasta **6 activas** (`SkillTreeState.ACTIVE_SLOT_COUNT`: X, Q, R, F, G, V). El jugador los desbloquea y mejora en cualquier lugar con `T`.

| Árbol | Base | Expansión | Maestría |
| --- | --- | --- | --- |
| Clérigo | Égida del Alba, Voto de Luz, Martillo Sagrado, Consagración | Juicio del Cénit, Suelo Sacrosanto, Vidriera Quebrada, Reliquia del Mártir | Voto de Represalia, Cadenas de Penitencia, Cáliz Rebosante |
| Mago | Descarga Arcana, Mente Cristalina, Nova Astral, Eco de Maná | Ventisca Cronal, Meteoro del Astrolabio, Satélites Arcanos, Lucidez Prismática | Reflejo Quebrado, Singularidad del Astrolabio, Escarcha Quebradiza |
| Brujo | Lanza del Vacío, Pacto Sanguíneo, Maldición de Entropía, Cosecha Abisal | Estigma Voraz, Tentáculo del Umbral, Contrato de Hemorragia, Siega Final | Pagaré del Abismo, Avatar del Umbral, Miseria Compuesta |
| Ingeniero | Descarga Tesla, Bobinado Sobrecargado, Torreta Viscosa, Enjambre Biomecánico | Minas Percutoras, Dron Avispón, Blindaje Reactivo, Reloj Desbocado | Arpón Magnético, Valla Tesla, Protocolo Colmena |
| Ninja | Clones de Sombra, Paso Fantasma, Abanico de Shurikens, Emboscada Letal | Bomba de Hollín, Senda de Cuchillas, Filo de Cicuta, Reflejo de Humo | Permuta Sombría, Danza de las Mil Sombras, Primer Filo |
| Orco | Torbellino de Sangre, Piel de Hierro, Grito de Guerra, Furia Berserker | Salto Demoledor, Tótem de Guerra, Hacha Carnicera, Festín de Cráneos | Grieta Sísmica, Negarse a Morir, Rencor |

Segunda culminante y bufo: Clérigo, Campana del Gozo y Coro del Gozo; Mago, Rayo Prismático y Proyección del Espíritu; Brujo, Fauces del Vertedero (sus maldiciones Mal de Ojo, Costura Abierta y Diezmo de Sangre están en `skill_tree_curses.gd`); Ingeniero, Expreso Errante y Batería Glórpica de Campo (potencia torretas, drones, minas y vallas); Ninja, Corte Dimensional y Paso de la Muerte; Orco, Roca Madre.

La lógica de las habilidades vive en `src/entities/skills/`; las que dejan algo en el mundo son una entidad con su copia para la sala en `SkillGhosts`. Iconos en `src/render/skill_icon_*.gd`.

- **Cámara:** `WorldRoot.play_camera(pasos)` la mueve con `CameraDirector`: acercamiento en píxeles enteros, desplazamiento, temblor y cámara lenta. Se cancela al morir, cambiar de zona, salir del combate o abrir un panel. Solo afecta a quien lanza, y en sala nunca toca `Engine.time_scale`.
- **Bonos temporales sin ficha:** `BuffState.mark(id, valor, duración, nombre, icono)` guarda un porcentaje que sale en la tira del HUD sin recalcular estadísticas; quien lo aplica lo lee con `value_of(id)`. Se renueva, no se acumula. Lo usa Campana del Gozo: `PlayerPassives.modify_hit` sube con él el daño blanco. El apoyo a aliados (Campana y Coro) lo aplica cada equipo a su jugador desde el fantasma, con tope en `SkillGhosts.LIMITS`.
- **Ayudas del HUD:** `BuffTooltip` muestra nombre, bonos y tiempo de cada mejora (`BuffState.get_active()`), los efectos que no caben (`+N`) y la experiencia que falta (`HUD.xp_hover_rect()`). El HUD mira la posición del ratón y todo queda en `MOUSE_FILTER_IGNORE`, así que no intercepta ataques. Una mejora nueva creada con `BuffState.mark` necesita su texto en `BuffTooltip.describe_lines`.
- **Montar en una entidad:** `Player.board(entidad)` le cede la posición; ella llama a `ride_along(punto, altura, en_marcha)` en cada paso y `leave_ride()` baja al jugador en un hueco con sitio (`footing`). `force_move`, `teleport`, Impulso, la muerte y el cambio de zona lo sueltan solos. En sala, el fantasma del Expreso se coloca bajo su pasajero, no según su propio reloj. La velocidad de la Batería sale de `FieldBattery.haste_at` y cuenta también las de los compañeros. El Corte Dimensional guarda el daño y lo aplica a los 0,8 s aunque su nodo ya no exista.
- **Panel:** en `SkillTreePanel` las zonas son fijas y el texto se ajusta dentro; `cell_pos` y `route` dibujan cualquier celda (tier 0 a 4, columna 0 a 2).

## Lobby, comercio y maestra

- `hub` (66×32; `ZoneGenerator.CASINO_WIDTH` columnas al oeste son el salón de juego): bazar de **Bibb Tresbolsas** (`Kind.MERCHANT` → `ShopPanel`) y patio de **Orvelia, la Séptima Mano** (`Kind.TRAINER` → `TrainerPanel`, único lugar donde se gastan puntos de atributo).
- **Reinicios por Esquirlas:** atributos en `TrainerPanel` y habilidades en `SkillTreePanel` (`GameState.respec_attributes` y `respec_skills`). El primero de cada uno es gratis hasta el nivel 5. **Una habilidad con estado propio debe limpiarse en `respec_skills`.**
- Cámara de la **Sala cooperativa** al noreste (`Kind.ROOM` → `RoomPanel`, arte en `room_art.gd`): crear, buscar en la red local o entrar con código.
- Cocina de **Moraga** al suroeste (`Kind.COOK` y la mesa redonda, `Kind.TABLE`). Ver «Cocina».
- **Alijo:** `GameState.stash` (`Stash`, `src/core/inventory/stash.gd`) son 3 pestañas con la misma rejilla que `Inventory`, guardadas en la partida (`stash`). Todo movimiento entre bolsa y alijo pasa por `Stash.move/send/sort`, que validan antes de tocar nada y respetan `GameState.reserved`; los objetos de encargo no entran. Las fichas que no se pueden colocar se conservan en `aside` y se reintentan al cargar. El cofre es `Kind.STASH` en `ZoneData.stash_tile` (arte en `stash_art.gd`): emite `EventBus.stash_requested`, y `StashPanel` avisa con `stash_toggled` para mover la tapa. Es local: no viaja por la red.
- **Sala de prácticas** al sureste: `ZoneData.dummy_tiles` coloca un `TrainingDummy` por baldosa (también los tres del patio). Está en el grupo `enemies` para que todo ataque lo alcance, pero no es `Enemy`: no muere, no da experiencia, no viaja por la red y vive a media vida para no activar ejecuciones. Quien recorra `enemies` buscando peleas debe saltárselo.
- Diálogo: hablar con un NPC emite `EventBus.dialog_requested(id)` → viñeta `DialogBox`, cuyas opciones emiten `shop_requested` / `trainer_requested`. Textos según contexto en `src/core/npc/npc_dialogue.gd`; voces en `npc_voice.gd`.
- **Precios:** todo sale de `Economy.price(base, nivel)`, salvo los consumibles (`MerchantStock.CONSUMABLE_STEP`) y los reinicios (por punto gastado). `RARITY_PRICE` es lo que cobra Bibb y `SELL_BASE` lo que paga: tablas separadas. Los precios no se leen de la partida: si cambian el género o las reglas, sube `VERSION` en `MerchantStock` o `BizarreMarket`.
- **Bibb** (`src/core/shop/merchant_stock.gd`): vende a `stock_gear_level()` (un nivel menos que la zona más avanzada), sin únicos y con un raro como mucho. La tienda tapa huecos; mejorar es cosa de la élite. Se repone al subir de nivel, derrotar un jefe o salir de expedición, pero el raro no se puede volver a tirar entrando y saliendo.
- **Mercado bizarro** (`bizarre_market.gd`): se abre tras el primer jefe. Tres ofertas, la exclusiva y dos distintas, al nivel del jugador; si sube, `_relevel` rehace las mismas piezas con su semilla. Un bono propio del mercado tiene que conocerlo `TradeItem`, o la pieza no se podrá comerciar. Cambian cada `RESTOCK` (30 min) de `GameState.play_time`, no por expedición; `_round` y la semilla deciden qué sale, así que recargar no lo altera. Al cargar, `play_time` se lee antes que el mercado; en pruebas, adelántalo para renovar.
- **Tragaperras de Bibb** (`Kind.SLOT` → `SlotMachinePanel`, casilla `ZoneData.slot_tile`): reglas en `slot_machine.gd`, tres tiras de 60 paradas y pagos en `TRIPLES` y `PAIRS`. `SlotMachine.odds(apuesta)` enumera todas las combinaciones y el panel enseña esas cifras; `slot_machine_suite` exige un retorno del 80 % ± 2. `spin()` cobra, decide, entrega y guarda antes de volver: el panel solo anima. Nada viaja por la red.
- **Salón de juego** (`ZoneData.casino_rect`, arte en `casino_room_art.gd`): `ZoneGenerator._add_casino` corre el Bastión hacia el este y añade la sala con la tragaperras y las mesas (`Kind.BLACKJACK`, `Kind.ROULETTE`). Mientras el jugador está dentro, `WorldRoot._place_bibb` esconde a Bibb del puesto y lo muestra tras la mesa; es solo dibujo, cada jugador ve el suyo.
- **Caja común** (`casino.gd`): fichas y tope por nivel. `charge` y `pay` guardan al momento; `settle(cobro, premio)` hace las dos cosas con un solo guardado.
- **Blackjack** (`blackjack.gd`): reglas y dinero, sin interfaz. Cada jugada cobra antes de sacar carta; `_finish` pasa a `DONE` antes de pagar, así que no se cobra dos veces. Las seis barajas se mezclan enteras en cada mano (contar cartas no sirve). `simulate()` mide el retorno sin tocar la partida: 99,5 % con estrategia básica. `BlackjackPanel` solo anima `game.events`; `close_panel` y `_exit_tree` plantan y resuelven la mano, y cerrar la ventana la pierde. `BibbDealerArt.warm()` dibuja a Bibb en un hilo y `settle()` lo espera al salir.
- `BibbDealerArt` dibuja a Bibb repartiendo: mangas en curva con el codo detrás del borde de la mesa y una mano por gesto. `BlackjackPanel` suelta cada carta con `DEAL_RELEASE` y `DEAL_RELEASE_DELAY`, y gira la tapada con `FLIP_SYNC_DELAY`; si cambian los fotogramas de `deal` o `flip`, cambian con ellos.
- **Ruleta** (`roulette.gd`): una apuesta es la lista de números que cubre (`Roulette.spots()`) y paga `36 / cuántos - 1`; `roulette_suite` exige 36/37 exactos en todas. `spin()` valida, cobra, sortea, paga y guarda antes de volver. `RouletteWheel` calcula la bola como función del tiempo y hacia atrás desde su casilla: no acumula error. `RouletteTable` traduce ratón y cursor a apuestas y no sabe de dinero. `RouletteArt.warm()` pinta en otro hilo y `roulette_wheel.gdshader` gira el rotor.
- `SlotMachineArt` no puede nombrar a `SlotMachine`: `PixelArtFactory` se carga en las pruebas antes que los autoloads.
- `MoragaLoungeArt`: Moraga recostado en la esquina del panel de la tragaperras. Usa `MoragaArt.draw_face`, la misma cara que su retrato. `ANIMS` lista sus animaciones: pasatiempos cuando nadie juega (beber, bostezar, lavarse) y reacciones a la tirada, que elige `SlotMachinePanel._Moraga`. No recibe clics y `slot_machine_suite` exige que no pise nada.
- Un `WorldInteractable` solo enseña su rótulo si es el que respondería a [E] (el más cercano).
- **Juan** (`Kind.JUAN`): encargos en `src/core/quests/` (`QuestCatalog` los datos, `QuestLog` las reglas). El jefe suelta lo que diga `GameState.quests.boss_drop()`. Diario con la tecla L.
- NPCs y mobiliario del lobby: `src/render/npc_art.gd`.
- Efectos de muerte: `src/world/death_fx.gd` (partículas limitadas, hit-stop en campeones y jefes).

## Personajes y guardado

- `SaveManager`: un JSON por personaje en `user://characters/`, con escritura atómica y copia `.bak`. Solo guarda si hay personaje activo (`current_id`). Autoguardado al cambiar de zona, subir de nivel, gastar puntos, cada 60 s, al volver al título y al cerrar.
- `GameState.to_dict()` / `load_dict()`: todo dato nuevo de progreso debe añadirse en ambos. No se guardan mejoras temporales, mapa explorado ni botín en el suelo.
- Flujo: `TitleScreen` → `CharacterSelectScreen` → `CharacterCreateScreen` → lobby.
- Al morir, el jugador emite `EventBus.player_died`, cae 1,25 s y resurge en el lobby.

## Arte procedural

- `HeroArt`: héroe por capas según `GameState.appearance`. Una opción nueva en `HeroArt` aparece sola en la pantalla de creación. Poses en `hero_pose.gd` / `hero_motion.gd`.
- `CreatureArt` (`minion_art.gd`, `boss_art.gd`): enemigos y jefes. `NpcArt`: NPC y mobiliario.
- `FoeLooks` y `src/render/foes/`: aspecto de cada enemigo según su zona. Ver «Enemigos».
- `ItemArt` (`item_art_recipes.gd`): un icono por objeto base; `PixelArtFactory.get_instance_icon(item)` añade variaciones por rareza, afijos y `visual_seed`.
- Un consumible nuevo se define con `ItemData.use_effect` / `use_params`, que interpreta `ConsumableEffects`.

### Variantes de props

- `PropVariants` reparte los dibujos de cada prop: `prop_x#n` es la variante n y `prop_x` a secas, la 0. `assign(zone)` depende solo de la zona y las casillas: es igual en todos los equipos y no toca `ZoneData`. Evita vecinos iguales y dibujos altos que tapen cofres, portales, bocas o personajes.
- Para añadir: `PropVariants.register(id, cantidad, dibujar, opciones)` desde un archivo de `PROVIDERS` (`tree_art.gd`, `common_prop_art.gd`, `biome_art_variants.gd` → `biome_art_surface.gd` y `biome_art_deep.gd`). `dibujar` se llama desde varios hilos: nada de variables estáticas. Una entrada de `zone.props` puede fijar `variant` y `flip`.
- Con `tall` y `size`, `ZoneRenderer` vuelve translúcido lo que tapa a un jugador, un enemigo o botín. `PropSculpt` es el taller de los dibujos grandes: ramas, hojas, bloques y cristales con una sola luz, arriba a la izquierda.
- Los dibujos se adelantan en segundo plano desde el Bastión (`warm_rest`) y los proveedores se compilan desde la portada (`prepare`).

### Marcos y botones de los paneles

- Los paneles no dibujan marcos: pasan por `UiTheme`, que usa `PanelFrameArt` (cajas de nueve trozos hermanas de `MenuFrameArt`). La textura se dibuja una vez y se comparte; cada llamada devuelve su propia caja. El marco grande sobresale 4 px con `expand_margin`.
- **Tres niveles de botón** (`UiTheme.skin_button`): IMPORTANT, uno o dos por panel, con destello y chispas solo al pulsar; NORMAL, con clic; QUIET (cerrar, +/−, filas), solo color. Las pestañas usan `skin_tab`. Nada se anima en bucle.
- `make_slot_style` es compartida: no se modifica. Para animar color, `make_flat_slot`.
- `FolkPanelKit` aplica lo anterior a los paneles de los vecinos, teñidos con el color de cada personaje. `DialogFrameArt` compone la placa del diálogo y `DialogBox._place()` elige el lado que no tape ni a quien habla ni al héroe.

## Historia y textos

- La historia del mundo vive en `docs/LORE.md`: canon, tono y lo que sigue abierto. Los textos del juego no pueden contradecirla ni cerrar lo abierto.
- Códice, categoría «Mundo»: fichas con `always_discovered` en `codex_data.gd`; sus dibujos están en `src/render/lore_art.gd`.
- Historia de origen: `GameState.origin_story` (hasta `SaveManager.STORY_MAX` caracteres), saneada con `SaveManager.clean_story()`. Se escribe en `OriginStoryPanel`, al crear el personaje o desde su hoja.

## Audio

- `SoundManager`: buses `Master`/`Music`/`SFX`, `set_bus_volume(bus, 0..1)`, `get_bus_volume(bus)`, silencio y guardado en `user://settings.cfg`. Síntesis de SFX en `src/core/audio/sfx_synth.gd`.
- **Banco de sonidos:** los golpes, disparos, habilidades y enemigos son `.ogg` de `assets/sfx/`, cargados por `SfxBank` (`src/core/audio/sfx_bank.gd`); si un id está en el banco, gana a la síntesis. `AttackSound` elige el id según arma y tipo de ataque. Prefijos: `atk_`, `imp_`, `sk_`, `boss_`, `foe_`, `die_`. Se generan con `tools/sfx/` (`build.py` los crea, `check.py` los revisa); no se editan a mano.
- **Pisadas:** `StepBook` dice qué suena (`step_*` según el suelo de la zona, `walk_*` según el dibujo del enemigo o jefe) y `Footsteps` (`SoundManager.steps`) cuándo y cuánto. Cada cuerpo tiene un `Footsteps.Gait` que mira el cuadro de paso dibujado y avisa cuando apoya; por eso funciona igual en marionetas y compañeros sin enviar nada por la red. Tiene voces propias en el bus SFX: nunca quita una a otro efecto ni cuenta para sus límites. Solo se oye a los `WALKERS` más cercanos, y al héroe siempre. Un enemigo nuevo necesita su fila en `StepBook` y, si pisa, que `beats_of_foe` o `beats_of_boss` lo sepa. Los archivos salen de `tools/sfx/set_steps.py`; si cambia su sonoridad, revisa las constantes `*_DB`.
- **Hilos y cierre:** toda tarea de `WorkerThreadPool` necesita un dueño que la espere en su `_exit_tree` (`WorldRoot` -> `CreatureArt.finish`, `ZoneRenderer` -> `PropVariants.finish`, los paneles de juego con las suyas). Godot 4.8 se cuelga o cae al salir si quedan tareas pendientes. Un temporizador de `SceneTree` sobrevive a la escena: conéctalo a un método del nodo, nunca a una función estática ni a un `bind` de otra clase.
- `MusicManager.play_theme(id)`: compone en segundo plano. Las partituras (tempo, compás, acordes, timbres) son datos en `src/core/audio/music_themes.gd`; el motor está en `music_composer.gd`.
- Música de jefes: cada jefe tiene su tema de 8 bits en `src/core/audio/boss_scores/<id_del_jefe>.gd`, registrado en `boss_scores.gd`. Lo toca `chip_composer.gd` (dos pulsos, triángulo y ruido); el formato de partitura está al principio de ese archivo. Un jefe sin partitura usa el tema `boss` genérico.
- Revisar y grabar una partitura en WAV: `godot --headless --path . --script res://tests/tools/render_score.gd -- <salida.wav> <partitura.gd>`.
- `SettingsPanel`: sliders General / Música / Efectos, desde el título y la pausa.

## Los 7 Estilos de Ataque de Arma

`Corte (SWING)`, `Estocada (THRUST)`, `Proyectil (PROJECTILE)`, `Escopeta (BURST_SHOT)`, `Rayo (BEAM)`, `Búmeran (BOOMERANG)` e `Impacto Sísmico (NOVA_SLAM)`. Los drops y afijos se ponderan según los puntos invertidos en cada árbol de habilidad.

- **Dos armas:** cada mano ataca con su botón (`Equipment.attack_slot`) y su ficha (`GameState.hand_stats`). `computed_stats` sigue siendo la suma de ambas y es lo que usan las habilidades. `StatCalculator.dual_gap` reparte el ritmo para que alternarlas rinda lo de la ficha. Sin arma 2, el clic derecho lanza la habilidad de la X.
- **Animación:** `WeaponFamily` deduce el tipo de ataque de los datos del arma; de él salen el gesto (`HeroMotion`, `_off` para la otra mano), el recorrido (`WeaponMotion`), la estela (`WeaponFx`) y el sonido. La red envía la posición del gesto en `HeroMotion.names()`: cambiar esa lista obliga a subir `PROTOCOL`.
- **Ritmo:** `1 / stats.attack_speed` segundos entre golpes, con tope de 2,3 por segundo. La reducción de espera solo afecta a las habilidades. El daño sale en `HeroMotion.STRIKE_AT` del gesto (`Player._strike`), no al pulsar.
- **Peso:** `StatCalculator.ATTACK_WEIGHT` lleva al golpe de arma lo que suman atributos y bonos; `physical_damage` es la base de las habilidades y no lo lleva.
- **Armas de fuego:** `ItemData.firearm` elige una fila de `ProjectileTuning.FIREARMS` (pistola, rifle, escopeta o cañón); fogonazo, casquillo y balas en `src/world/firearm_fx.gd`.
- **Firma del arma:** `WeaponFlair` (`src/world/weapon_flair.gd`) da a cada arma sus colores, motas, filo, remate, proyectil, fogonazo y tono: una fila en `ROWS` y, si es un Único, otra en `UNIQUES`. El tipo de daño manda en el color; `matter` decide cómo se mueven las motas. Sin fila, `_guess` la saca de su identificador. Los dibujos están en `FlairArt`; `WeaponFx`, `FirearmFx` y `Projectile` solo los piden.
- **Firma en la red:** viaja como un entero (`WeaponFlair.code_of`) en los mensajes `weapon` y `shot`, y `is_valid` descarta lo que no exista. El número del arma es su posición en la lista ordenada: añadir o quitar un arma obliga a subir `PROTOCOL`. El 0 es «sin firma» (puños, habilidades, torretas).
- **Nivel:** solo las armas lo exigen (`ItemInstance.level_block`). Una que ya se llevaba puesta se conserva.

## Zonas, cavernas y jefes

Fuente única: `ZoneRegistry.ZONES`. `tier` (0 a 9) es el progreso; `kind`, el tipo: `main` (con jefe), `mid` (de paso) y `cave` (caverna de su `parent`). Las dos últimas heredan un tier y tienen **guardián** en vez de jefe. Lo decidido sobre cada lugar está en `docs/LORE.md`; los demás nombres siguen siendo **provisionales**.

| Tier | Nivel | Zona | Tamaño | Jefe o guardián | Cavernas |
| --- | --- | --- | --- | --- | --- |
| 0 | — | Bastión de Petrichor (`hub`) | `48×32` | — (Lobby) | — |
| 1 | 1–4 | Páramo de Esporas (`overworld`) | `156×118` | **Matriarca Fúngica** (`boss_matriarch`) | 1 |
| 2 | 3–6 | Forja Cenicienta (`ashen_foundry`) | `172×132` | **Coloso de Escoria** (`boss_colossus`) | 2 |
| 2 | 5–8 | Cumbre de los Refrigeradores (`ashfrost_pass`) | de paso | Vigía de la Escarcha | — |
| 3 | 6–9 | Páramo Cristalino (`crystal_glacier`) | `176×132` | **Serafín Criogénico** (`boss_seraph`) | 1 |
| 4 | 8–11 | Ciénaga Voltaica (`volt_marsh`) | `166×128` | **Anguila Madre** (`boss_eel`) | 2 |
| 4 | 10–13 | Vías Anegadas (`drowned_rails`) | de paso | Guardagujas Hundido | — |
| 5 | 11–14 | Osario Mecánico (`bone_clockwork`) | `166×132` | **Relojero de Hueso** (`boss_bonewright`) | 1 |
| 6 | 13–16 | Catedral de la Bobina Oscura (`dungeon_boss`) | `152×118` | **Arconte Crono-Viscoso** (`boss_archon`) | 2 |
| 7 | 16–19 | Dunas de Vidrio (`glass_dunes`) | diagonal de medias lunas | **Escorpión de Vidrio** (`boss_scorpion`) | 2 |
| 8 | 19–22 | Colmena de Ámbar (`amber_hive`) | panal hexagonal | **Reina de Ámbar** (`boss_queen`) | 2 |
| 9 | 22+ | Archivo sin Fondo (`endless_archive`) | galería alrededor de un foso | **Bibliotecario sin Fondo** (`boss_librarian`) | 2 |

- **Nivel:** `ZoneRegistry.level_for` acompaña al jugador solo entre `min_level` y tres más. La última zona y sus cavernas no tienen techo.
- **Última zona:** `ZoneRegistry.is_last()` decide el final abierto; nadie compara con un id. `GameState.open_past_archon()` abre las Dunas a quien ya venció al Arconte en una versión anterior.
- **Elencos:** `ZoneRegistry.CASTS` y `cast_of()` dicen qué tipos de enemigo salen en cada zona y sus cavernas; `new_zones_suite` comprueba que los generadores lo cumplen. Fuera del Páramo de Esporas no hay hongos.
- **Zonas finales:** `FarFloors` pinta sus suelos y `FarProps` su decorado, peligros y bocas de caverna. El ritmo de animación se pide con `BiomeArt.fps_of()`.
- **Portales y bocas:** `ZoneLinks.apply` los enlaza según el orden del registro; un generador no necesita saber cuál es su vecina. Las principales marcan su boca con `ZoneBuilder.cave_site`.
- **Cavernas:** ids `<zona>_cave` y `<zona>_cave2`, un solo generador (`zone_cave.gd`) con un estilo por zona. Solo se entra por su boca o por un portal abierto dentro (`Expedition.can_enter`). No tienen lugares de interés ni punto de control.
- **Guardián:** un campeón con ficha en el registro y un ataque de `Enemy.GUARDIAN_MOVES`. Premio seguro para cada jugador.
- Añadir una zona: entrada en `ZoneRegistry`, generador en `src/core/world/zones/`, suelo en `biome_floors.gd`, decorado en `biome_art.gd` (los refrigeradores y las piezas de fábrica, en `relic_props.gd`), tema en `music_themes.gd`, tema de su jefe en `boss_scores/` y motivo en `zone_transition.gdshader`.
- `TileType.GAP` (agua, lava, foso) no se pisa pero deja pasar disparos. Los peligros del suelo están en `ZoneHazards`.
- Los enemigos a más de 700 px se duermen (`WorldRoot._update_enemy_sleep`). En un test con el jugador lejos, pon `_sleep_timer` alto.
- `ZoneTransition.play(zona, tipo, al_tapar)`: la zona se carga con la pantalla cubierta. En headless no anima salvo `force_animation`.
- **Objetos que se rompen:** `BreakableField.spread(zone)` los coloca con un generador propio sembrado con la zona; no toca `ZoneData`, y `_leaves_way` descarta lo que corte el paso. Están fuera de todos los grupos y su capa de colisión (32) solo frena al jugador. Los rotos se guardan en `ZoneMemory.broken`. En sala el invitado pide, el anfitrión rompe y avisa, y cada equipo tira su botín.
- **`Scenery`:** punto único por el que un ataque del jugador afecta al sitio (`area`, `swing`, `line`, `shot`, `breeze`, `thump`). Un ataque nuevo que no pase por `SkillContext.hit_area` ni por un proyectil debe llamarlo.
- **Follaje:** `FoliageField` dibuja las matas en un MultiMesh por bloque de 16×16 baldosas, creado al asomar por pantalla; un shader las dobla según quién pisa y las ondas recientes. Las huellas son otro MultiMesh circular. Es solo dibujo y no viaja por la red.

## Maná

La rotación completa vacía la barra en 10–18 s y luego la regeneración paga alrededor de un tercio. `StatCalculator.max_mana_for()` y `mana_regen_for()` usan una curva logarítmica: INT, magias y maná del equipo siempre suman, cada vez menos. Los costes están en `SkillTuning.ACTIVES`; `SkillTuning.paid_cost(coste, rango_de_eco)` es lo que se cobra y lo que se enseña. `SkillTuning` no puede nombrar autoloads.

Toda ganancia de maná por golpe o muerte pasa por `PlayerPassives.gain_mana()` (1 % de la barra por segundo). Lucidez tiene espera propia y Contrato cobra Vida en proporción a la barra que falta. Para tocar costes o daño: `run_tree_bench.gd -- <nivel> real mana` mide la duración y el sostenido, `-- <nivel> real seeds=4` el equilibrio y `secs=45` los combates largos. `mana_suite` guarda las reglas.

## Portada, teclas y barra extra

- **Portada:** `TitleScreen` muestra `TitleIntro` una vez por ejecución (`intro_seen`, estática) y luego el menú, la selección y la creación sobre un mismo `TitleBackdrop`. Los cambios pasan por `_go`: `TitleWipe` tapa (`cover` de 0 a 1), se cambia la pantalla y se descubre; pedir otro destino a medias sigue desde el `cover` actual. La pantalla que se va no recibe ratón ni foco. Los paneles modales entran con `TitleHatch`. Las pruebas que abren la portada ponen `TitleScreen.intro_seen = true`.
- **Botones y mando:** `TitleScreen.make_button` crea un `TitleButton`, con marcos de `MenuFrameArt` si mide 90 px o más. El sonido de foco solo se oye tras una navegación real. Godot 4.8 no asigna A y B del mando a `ui_accept` y `ui_cancel`: la portada los añade al entrar y los quita al salir.
- **Sonidos bajo demanda:** `SoundManager.warm(ids)` sintetiza en segundo plano los que una pantalla necesita ya. Los de interfaz van al final de `SfxSynth.IDS` para no retrasar los de combate.
- **Barra extra:** `SkillTreeState` guarda siempre doce huecos (`MAIN_SLOT_COUNT` + 6). `SkillKeys.slot_count()` dice cuántos cuentan ahora: con la barra apagada, `get_equipped_skill_id()` devuelve "" para los extra y `Player` aparca sus esperas en `_parked_cooldowns`, así que apagar y encender no las acorta. Para los huecos en uso, `usable_slots()`; `equipped_active_slots` es el dato en crudo.
- **Teclas:** `SkillKeys` (`user://controls.cfg`) es la única fuente de las teclas de habilidad: `slot_of(evento)` decide qué hueco se lanza, `label()` y `long_label()` lo nombran según el teclado del jugador y `assign()` resuelve los choques. Una acción nueva del juego con tecla propia se apunta en `SkillKeys.GAME_ACTIONS` o se podrá pisar. No nombra autoloads: `run_tests.gd` la compila antes de que existan.
- **Índices:** las casillas del HUD y las esperas de `Player` comparten índice: 0 arma 1, 1 Impulso, desde `FIRST_SKILL` los doce huecos y, al final, `OFF_WAIT_SLOT` para el arma 2.

## Expediciones, portal y lugares de interés

- **Expedición:** salir del Bastión a una zona de combate llama a `GameState.begin_expedition()`. El trazado de cada zona es fijo en cada mundo (`run_seed`); `ZoneRestock` y `PoiPlacer` vuelven a sortear cofres, grupos de enemigos y lugares con el número de expedición, y el jefe vuelve. `WorldRoot.expedition` (`Expedition`) guarda una `ZoneMemory` por zona pisada y la suelta entera al empezar otra. No va al guardado: al cargar partida se está en el Bastión.
- **Mapa recordado:** `GameState.atlas` (`MapAtlas`) conserva lo explorado entre expediciones y sesiones, un bit por casilla, comprimido en la partida (`atlas`). Guarda el mundo propio y los de las dos últimas salas ajenas. Si una versión nueva traza distinta una zona, su firma no cuadra y esa página se descarta. `ZoneData.explored` es lo recordado; `ZoneData.seen`, lo visto en esta expedición: úsalo para lo que cambia (cofres). El minimapa dibuja apagado lo recordado y aún no visto. Prueba: `atlas_suite`.
- `GameState.defeated_bosses` significa «alguna vez». Para saber si el jefe de esta expedición vive, `WorldRoot.current_memory().boss_dead`.
- **Portal al Bastión:** `EventBus.town_portal_requested` (tecla B o botón) → `PortalCast` (1,5 s) → `open_town_portal()`. El pergamino llama directo a esto último. Se gasta al volver; morir también lo cierra.
- **Lugares de interés:** `PoiCatalog` (datos), `PoiPlacer` (reparto al generar la zona), `PoiArt` (dibujo por zona) y `PoiDirector` (reglas). Uno nuevo: fila en `PoiCatalog.KINDS`, dibujo y señal en `PoiArt` y su caso en `PoiDirector.resolve`/`_reward`. Sus enemigos llevan la meta `poi` y no sueltan equipo.
- **En sala** el anfitrión decide; `PoiDirector.apply` se ejecuta en cada equipo. `NetWorld._state` pone al día a quien carga la zona. Cada invitado cuenta su propia expedición. Pruebas: `expedition_suite`, `poi_suite` y `net_trip_suite`.

## Jefes

`BossEntity` lleva el cuerpo común (despertar, fases, aturdimiento, muerte), `BossCatalog` la ficha y `src/entities/bosses/*_brain.gd` los ataques. Todo golpe al suelo pasa por `HazardLayer`, que dibuja el aviso y aplica el daño en la misma área.

- **Jefes tardíos:** `LateBrain` (base de `ScorpionBrain`, `QueenBrain` y `LibrarianBrain`) aporta actos de varios golpes, refuerzos con tope y muros (máximo 6). Un muro es un peligro con `solid`: `HazardLayer` levanta el `BossWall` en cada equipo al estallar el aviso, sin mensaje propio, y solo corta el paso al jugador. Una zona con `slow` frena mediante `Player.mire()`; la forma `hex` es una celda de panal. Un peligro con `guide` solo señala un camino.
- **`BossShot`** hereda de `BoneGear` y tiene cuatro vuelos: `glass` (rebota), `sting`, `leaf` y `page` (va y vuelve). Se crea con `WorldRoot.spawn_boss_shot`, que valida los datos, y viaja con el evento `shot`.
- Un jefe no tiene `apply_knockback`: comprueba siempre `has_method`. `boss_skills_suite` lanza todas las habilidades contra un `BossEntity` real y lo vigila.

## Enemigos

- **Tipo y aspecto:** `enemy_type` decide comportamiento y cifras; `look` decide dibujo, nombre, proyectil, luz, sonido y muerte. `FoeLooks.ZONES` da un estilo a cada zona principal y sus cavernas lo heredan. Cada estilo es un archivo de `src/render/foes/` que se carga la primera vez que se pide; `ember` e `ice` usan también `cave_foe_art.gd`. Nada de esto viaja por la red. Los proyectiles con estilo se llaman `proyectil@estilo`.
- **Un estilo nuevo:** archivo de arte, fila en `ZONES` y `CAST`, materiales en `FoeBurst` y fichas en `CodexData`.
- **Precarga:** `CreatureArt.warm_zone()` dibuja en hilos los enemigos de la zona al empezar el viaje; `warm_idles()` prepara las miniaturas del códice.
- **Lógica propia:** `FoeMoves` lleva las cifras, estados y cuadros del escarabajo, la avispa y el tomo. Los estados nuevos van al final de `NET_STATES` (máximo 16). Si cambia `Enemy.net_write`, cambia `NetWorld.SNAP_BYTES`: si no cuadran, el invitado tira las fotos sin avisar. `foes_suite` lo vigila.
- **En guardia:** todo daño llama a `Enemy.provoke(peer)`, que crea un `FoeAlert` (solo en quien simula): a quién busca, dónde lo vio y cuánto le queda. `FoeAlert.steer()` devuelve hacia dónde andar mientras no pueda atacar, o `INF` si manda su especie; una especie nueva necesita su fila en `REACH` y, si dispara, en `SHOOTERS`. `_hunts()` es la única pregunta de «¿va a por él?». `FoePaths` da los rodeos (una rejilla por zona, un camino por fotograma); los cuerpos anchos usan `wide`. Con `_aggro_range` a 0 o menos no responde: úsalo en pruebas que quieran un enemigo quieto. Los jefes lo hacen aparte, en `BossEntity._way_round`.

## Equilibrio

- **Botín:** los raros salen de la élite (constantes al principio de `LootGenerator`): más de cuatro de cada cinco, de campeones, guardianes, jefes y lugares con pelea.
- **Legendarios:** `LegendaryOdds` (probabilidad por fuente y zona, más mala suerte acumulada, que se guarda; la garantía solo la pagan `PITY_PAYS`). `min_tier` de cada único limita desde qué zona cae; sus bonos escalan con el nivel del objeto.
- **Objetos:** `ItemScaling` da el tamaño a daño, armadura y bonos según nivel, ranura y rareza; el catálogo solo marca proporciones. El nivel de lo que cae sale de la **zona** (`LootGenerator.drop_level`), no del jugador. Las piezas guardadas llevan `"v"`; al cargar, `ItemScaling.upgrade` pasa las antiguas a la escala actual conservando la calidad de cada tirada.
- **Fichas de objeto:** `ItemVerdict.of(item)` dice si una pieza le sirve a este personaje comparando su ficha real con la que tendría al ponérsela; se guarda en caché hasta que cambian equipo, nivel, atributos o árbol. `ItemCard` la dibuja en inventario, tienda, comercio y suelo; con Alt enseña todo. `ItemVerdict.TREE_DAMAGE` resume de qué atributos vive cada árbol: revísalo si cambian esas fórmulas.
- **Autoequipar:** al recoger del suelo, `GameState.auto_equip` viste la pieza si su ranura está libre. Lo que tira el jugador lleva la marca `thrown` y no se vuelve a poner.
- **Curación:** todo lo continuo (robo de vida, auras, tótems) pasa por `Player.apply_leech`, con un tope del 3 % de la vida por segundo. En pelea la regeneración queda en el 5 %. Las pociones curan en 3,5 s y comparten 10 s de espera.
- **Velocidad:** ataque y movimiento suman todo en una sola curva (`StatCalculator.attack_rate` y `move_rate`): nunca multipliques la velocidad por fuera.
- **Árboles:** se ajusta solo `SkillTuning.BALANCE`, midiendo con `run_tree_bench.gd -- <nivel> real seeds=4` en varios procesos: uno solo puede variar un 10 %. El Brujo va a propósito por debajo en daño, a cambio de sus maldiciones. `boss` usa un `BossEntity` real, `team` mide lo que aporta un Brujo, `tank` el aguante y `parts` lo que pone cada habilidad.
- **Maldiciones:** `CurseBook` guarda la tabla (fuerza y tiempo máximos, malditos a la vez, parte que sufre un jefe) y `StatusEffects.curses` el estado. Repetir una la renueva. El Estigma sigue siendo daño en el tiempo, pero cuenta como mal. `hit_mult()` rebaja el golpe del enemigo; Costura y Miseria se suman en `PlayerPassives._mastery_mult` con tope `MAX_OPEN`. En red, el invitado la pide con `send_status("curse")`, el anfitrión la valida y la reparte con `foe_event("curse")`.
- **Dureza:** `ZoneDifficulty` tiene un valor por paso del viaje (`ZoneRegistry.step_of`, el nivel mínimo de la zona, cavernas y zonas de paso incluidas) y se aplica después de `setup()`. Es el sitio para ajustar la dificultad; el `tier` solo decide el progreso del botín. Los golpes de jefe se miden en vida de un personaje de su nivel (`boss_hit`). Hay 24 pasos, uno por nivel mínimo, y `late_hp` sigue subiendo la vida desde el 25, porque la última zona no tiene techo. La experiencia por nivel crece más despacio desde `GameState.XP_SOFT` y los precios desde `Economy.LATE_LEVEL`. Los guardianes usan `Enemy.GUARDIAN_HP` y `GUARDIAN_DAMAGE`, iguales para todos los bichos. `catch_up` premia ir por debajo de la zona y recorta la experiencia a partir de tres niveles de más.
- **Proyectiles:** quien dispara da su velocidad base; `ProjectileTuning` la ajusta por tipo, zona y velocidad del jugador, conservando el alcance.
- **Simulador:** `--script res://tests/tools/run_balance_sim.gd -- 9 quick` (unos 10 s; sin `quick` añade las comparaciones; `seed=N` cambia la semilla y `rush` mide al jugador con prisa). Recorre también zonas de paso y cavernas. Es repetible con la misma semilla; para comparar zonas usa 36 partidas, porque con 9 el azar pesa más que la diferencia. Sus tablas de enemigos y jefes son copias: actualízalas si cambian las fórmulas.

## Luz y partículas

El suelo se pinta en tres pasos. `FloorPainter` compone las baldosas y `FloorDetails` estampa encima menudencias por bioma (matas, grietas, huesos, tuercas), siempre iguales con la misma semilla. `FloorSurface` es el shader del `FloorSprite`: redondea y desgasta los bordes entre terrenos, da volumen a las masas de muro, varía el tono en manchas y mueve agua, lava y bruma. Nada de esto toca `ZoneData` ni las colisiones, que siguen por baldosas. Una zona nueva necesita su entrada en `FloorSurface.LOOKS` y en `FloorDetails.SETS`.

`LightField` (z 17) reúne hasta 48 luces visibles, las suma en un mapa de 656×376 y con él aplica penumbra, color, neblina, sombra de muros y viñeta; en las cavernas es también la oscuridad. Las luces fijas salen de `LightSources`; las breves se piden con `LightField.flash()` y las pegadas a un nodo con `LightField.glow()`. `FlameArt` genera las llamas y su parpadeo, y `FxParticles` (z 18) agrupa brasas, humo, chispas y polvo con tope. El ajuste «Efectos de luz» se guarda en `settings.cfg`, sección `video`, clave `light`.

- **Reparto:** peligros, fogonazos, brasas, móviles y fijas tienen cada una su tope (`MOVING_AT` y `FLASHES_AT` según la calidad). Las móviles se reparten por fuerza y cercanía, con ventaja para las ya encendidas y fundido, para que no parpadeen. Una luz puede ser alargada (`tail`): estela, rayo o corte.
- **Dar luz a algo nuevo.** Proyectil: una fila en `LightSources.SHOTS`. Habilidad: una fila en `SKILLS`. Otro nodo: `LightField.glow(...)`; si cambia de forma o fuerza, que implemente `light_shape()`. Golpe puntual: `LightField.flash(...)`.
- **Partículas con luz:** `FxParticles` agrupa las brasas en puñados (4 como mucho) y cada puñado es una sola luz. Las sueltas nunca crean luces.
- **Subir de nivel:** `LevelUpFx.play(quién, nivel, propio)`. Lo lanzan `WorldRoot` para el jugador y `RemotePlayer.dress` cuando sube el nivel de un compañero; no necesita mensaje propio.

## Maestrías

Al rango máximo cada nodo gana un efecto propio. Texto en `skill_masteries.gd`; se consulta con `GameState.is_mastered(id)`. Lógica: `arcane_masteries.gd` (Clérigo, Mago, Brujo) y `player_passives.gd` (Ingeniero, Ninja, Orco). Efectos visuales en `vfx_arcane.gd` y `vfx_forge.gd`.

## Códice

Altar del lobby (`Kind.CODEX`) → `CodexPanel`. Las fichas son datos en `CodexData.ENTRIES`; se descubren con `GameState.discover_character(id)` al hablar con un NPC, herir a una criatura o despertar a un jefe.

## Cooperativo (hasta 4)

P2P con ENet: uno abre la sala (anfitrión) y los demás se conectan a él; los mensajes entre invitados pasan por el anfitrión. Sin sala, `Net.is_online()` es false y todo funciona como en solitario.

- **Quién manda.** El anfitrión simula zonas, enemigos y jefes. Cada equipo simula a su jugador: golpes, defensas, botín y guardado son suyos (`GameState` y el grupo `player` son siempre el jugador local). Los demás son `RemotePlayer` (grupo `remote_players`).
- `net_manager.gd` (autoload `Net`): sesión, plazas, versión (`PROTOCOL`: súbela al cambiar cualquier mensaje), posturas a 20 Hz y reenvío.
- `net_world.gd` (`Net.world`): viajes en grupo y todo lo de los enemigos. Cada carga de zona sube la *época*; lo que llega con otra época se descarta. En los invitados, `Enemy` y `BossEntity` son marionetas (`puppet`): sus golpes, empujones y estados se mandan al anfitrión.
- `net_fx.gd`: efectos instantáneos. `VfxArcane.play`, `VfxForge.play`, `spawn_burst` y los proyectiles se anuncian solos; lo que cada equipo ya hace por su cuenta va dentro de `NetFx.local(...)`.
- `skill_ghosts.gd`: entidades que perduran. **Una `SkillEntity` nueva necesita su fila en `SkillGhosts.TYPES`** con las variables que usa su dibujo; `net_fx_suite` lanza todas las activas y avisa si falta alguna. Su `_draw` debe usar `owner_node()`, no `player_node()`.
- Todo lo que llega se valida por tipo, tamaño y rango. Nada de rutas ni objetos de Godot por la red; las piezas de un trato viajan como datos y se rehacen con el catálogo (`TradeItem`).
- Reglas: +60 % de vida por compañero (jefes +80 %), experiencia para todos, botín propio de cada uno, quien cae se levanta a los 6 s en la entrada y, si caen todos, vuelven al Bastión. En sala no hay pausa.
- Comercio (`src/core/trade/`, se propone desde el panel de sala o el botón junto al nombre; `net_trade.gd` = `Net.trade`, `trade_panel.gd`): el anfitrión arbitra siempre, también entre dos invitados. Lo ofrecido queda reservado (`GameState.reserved`): quien quite algo del inventario debe mirar `GameState.reserved_of(item)`. Cualquier cambio retira los dos «Aceptar» y obliga a esperar 1,5 s.
- Chat (`net_chat.gd` = `Net.chat`, canal 5; `chat_box.gd`, `chat_bubble.gd`): el anfitrión pone el remitente, limpia el texto y frena a cada persona por separado. Es texto plano, vive en memoria y se borra al entrar en otra sala. Mientras se escribe, `ChatBox.is_busy()` es true y `WorldRoot.is_ui_blocking_attack()` también: quien lea `Input` directamente debe mirar uno de los dos.
- Flechas de compañero (`ally_arrows.gd`): usan la transformación real de la vista y esquivan `HUD.busy_rects()`. Un elemento fijo nuevo del HUD debe añadirse ahí.
- Cierre del trato en dos fases: (1) cada equipo comprueba que ve lo mismo (resumen idéntico) y que le cabe, **aparta** lo suyo, guarda y vota; (2) el anfitrión apunta la decisión, guarda y la comunica; cada uno entrega o recupera y guarda. Un corte antes de la decisión lo cancela todo. Un corte después no cambia nada: lo apartado sigue en la partida (`TradeJournal`) y se resuelve al volver a coincidir con ese anfitrión. Si nunca vuelve, se queda apartado: antes perder que duplicar.
- Red local: puerto UDP 24847 (o 24849, 24851…) y anuncio por UDP 24848.
- Internet (`net_bridge.gd`): el código de sala es un secreto al azar. De él salen un tema y unas claves; anfitrión e invitado se dejan ahí sus direcciones, cifradas, en brókeres MQTT públicos (`room_beacon.gd`). `net_tunnel.gd` averigua la dirección pública por STUN, abre camino desde los dos lados a la vez y lleva los paquetes de ENet por él. El bróker no ve la partida.
- UPnP ayuda si el router lo permite, pero no hace falta. Con un router estricto en un solo lado, el túnel prueba muchos puertos a la vez; con los dos estrictos no hay camino directo y se avisa.
- Si no se llega a los brókeres, el código vuelve a ser la IPv4 y el puerto (`RoomCode.encode`).
- Los servicios están en `RoomBeacon.brokers` y `NetTunnel.stun_servers`. Son gratuitos y sin garantías: hay tres de cada para que baste con uno. Para no depender de ellos, pon ahí uno propio.
- Pruebas: `net_suite` y `net_boss_suite` lanzan invitados en procesos aparte (`tests/tools/net_probe.gd`); `net_link_suite` cubre código, red local y router falso; `net_bridge_suite`, la entrada por internet con servicios de mentira. En una rama `ensayo/**`, GitHub prueba además routers simulados (`nat_test.sh`) y una partida entre dos máquinas por internet.

## Cocina

Sentarse a la mesa o decirle «Comer» a Moraga emite `EventBus.meal_requested`: `WorldRoot.seat_player()` sienta al héroe en el taburete libre más cercano, el HUD abre `MealPanel`, `MealScene` muestra la comida y, al terminar, `MealCatalog.eat()` aplica la mejora.

- `src/core/meals/meal_catalog.gd`: ingredientes (con su nivel), platos y bonos. **Un ingrediente o plato nuevo es una entrada ahí y su dibujo en `meal_art.gd`.** Se combinan de 1 a 3 ingredientes distintos; los pone la carta, no el inventario.
- La comida dura 15 min, sustituye a la anterior y es la única mejora que se guarda (`MealCatalog.to_save`/`restore`): solo ingredientes, nivel y tiempo restante, y al cargar se vuelve a cocinar con la carta actual. Es independiente de la comida de bolsillo (`"food"`).
- **Precio y experiencia:** ingredientes y platos tienen `cost` (Esquirlas a nivel 1, escalado con `Economy.price`). `MealCatalog.serve()` cobra, aplica y guarda en un solo paso al acabar `MealScene`; `eat()` aplica sin cobrar. `StatBlock.xp_gain_bonus` solo nace en `MealCatalog.bonuses_of`: `from_dict` lo ignora y `recompute_stats` lo lee solo de `buffs`, con tope `XP_CAP`, en `ComputedStats.xp_gain`. `GameState.gain_xp` es el único sitio que lo aplica y arrastra la fracción.
- Moraga y sus muebles: `src/render/moraga_art.gd`. Su diseño es provisional y vive solo ahí.
- Música: `meal_jingle.gd` marca los tiempos (`BEATS`) que sigue la escena. `MusicManager` la compone al entrar en el lobby y `hush()` calla el tema mientras suena.
- En una sala, los compañeros ven a cada uno sentado; la carta y la escena son de cada jugador.

## Cómo ejecutar el juego y los tests

```powershell
# Jugar directamente
& 'E:\T3\Godot_v4.8-stable_win64.exe' --path 'E:\T3\arpg\glorp-arpg\glorp'

# Abrir en el editor y pulsar F5
& 'E:\T3\Godot_v4.8-stable_win64.exe' --path 'E:\T3\arpg\glorp-arpg\glorp' -e

# Reimportar caché de clases e imports
& 'E:\T3\Godot_v4.8-stable_win64_console.exe' --headless --path 'E:\T3\arpg\glorp-arpg\glorp' --import

# Correr todas las suites en paralelo (unos minutos, no toca tus ajustes). Solo algunas: -Only core,save_suite
powershell -ExecutionPolicy Bypass -File E:\T3\arpg\glorp-arpg\glorp\tests\run_parallel.ps1

# Correr toda la suite en un solo proceso
& 'E:\T3\Godot_v4.8-stable_win64_console.exe' --headless --path 'E:\T3\arpg\glorp-arpg\glorp' --script res://tests/run_tests.gd
```

## Actualización desde el juego

- `Updater` (autoload, `src/core/update/updater.gd`) pregunta a GitHub por la última Release al arrancar (se puede apagar) o desde el botón de versión de la portada (`UpdatePanel`). Descarga el paquete de su sistema y comprueba tamaño y SHA-256 contra los que da la API.
- `UpdateInstaller` lo desempaqueta en `user://actualizacion` y arranca esa copia con `--glorp-aplicar`. Ella espera a que el juego se cierre, copia los archivos junto a los viejos, los intercambia (y deshace todo si algo falla) y abre el juego ya actualizado. `UpdateApplyScreen` es su pantalla.
- La versión es `application/config/version`; al publicar la pone la etiqueta. Desde el editor solo se avisa, no se instala.
- **No cambies los nombres `GLORP-windows.zip`, `GLORP-linux.tar.gz` ni lo que llevan dentro** (`GLORP/` con el ejecutable, el `.pck` y `.txt`): los juegos ya instalados rechazarían el paquete. Si hace falta otro archivo, publica antes una versión que lo acepte.
- `tests/tools/update_e2e.sh` exporta dos versiones de prueba y hace el recorrido entero; GitHub lo pasa en Linux antes de publicar.

## Publicar una versión

Subir una etiqueta `v*` lanza `.github/workflows/release.yml`, que exporta el juego para Windows y Linux con los ajustes de `glorp/export_presets.cfg` (sin `tests/`), prueba el resultado en Linux (`tests/tools/smoke_tour.gd` arranque con ventana y actualización completa) y, si todo va bien, crea la Release con `GLORP-windows.zip` y `GLORP-linux.tar.gz`. Las notas son el mensaje de la etiqueta. Para ensayarlo sin publicar, sube una rama `ensayo/<nombre>`.

```powershell
git tag -a v0.2.0 -m "Notas de la versión"
git push origin v0.2.0
```

Si cambia la versión de Godot, actualiza en ese archivo la versión y las dos sumas SHA-256.
