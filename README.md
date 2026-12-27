# GLORP

Action RPG en pixel art con vista cenital 3/4: exploración, botín, jefes y magia bizarra en una Tierra medieval y tecnológica del año 2711. Se juega en solitario o en cooperativo de hasta 4 jugadores.

> Juego ARPG vibe codeado, próximamente arte hecho por humanos.

![Pantalla de título de GLORP](docs/img/titulo.png)

## Descargar y jugar

Descarga la **[última versión](https://github.com/gato-07/glorp-arpg/releases/latest)** para tu sistema (64 bits). No hay que instalar nada, pero los archivos de la carpeta deben seguir juntos.

**Windows:** `GLORP-windows.zip`

1. Descomprime la carpeta entera y abre `GLORP.exe`.
2. El ejecutable no está firmado, así que Windows puede mostrar un aviso la primera vez: **Más información > Ejecutar de todas formas**.

**Linux:** `GLORP-linux.tar.gz`

```bash
tar -xzf GLORP-linux.tar.gz
./GLORP/GLORP.x86_64
```

Es un prototipo en desarrollo: puede haber errores y cambios de equilibrio entre versiones.

## Qué hay en el juego

- **Sin clases fijas:** reparte tus atributos y combina 6 árboles de habilidades (Clérigo, Mago, Brujo, Ingeniero, Ninja y Orco) con 66 habilidades.
- **7 zonas y 6 jefes**, cada jefe con sus ataques y su propia música.
- **Botín:** más de 100 objetos base, afijos aleatorios, legendarios y 7 estilos de ataque.
- **El Bastión:** el lobby, con tienda, maestra de atributos, códice, sala cooperativa y cocina.
- **La cocina de Moraga:** un gato mágico y serio que cocina. Siéntate a la mesa redonda, combina hasta 3 ingredientes y sal con una mejora de 15 minutos. Se desbloquean más al subir de nivel.
- **Cooperativo** de hasta 4 jugadores, sin servidores de por medio.

| El Bastión y la cocina | La carta de Moraga |
| --- | --- |
| ![Lobby con la cocina de Moraga](docs/img/bastion.png) | ![Menú de ingredientes y platos](docs/img/carta.png) |

![Combate contra la Matriarca Fúngica](docs/img/jefe.png)

## Controles

| Acción | Tecla |
| --- | --- |
| Moverse | WASD o flechas |
| Atacar | Clic izquierdo o J |
| Habilidades | Clic derecho (o K), Q, R, F, G, V |
| Impulso | Mayús o Espacio |
| Interactuar | E |
| Objetos del cinturón | 1 a 4 |
| Inventario / Personaje / Habilidades | I / C / T |
| Mapa | Tab |
| Ver nombres del botín | Alt |
| Silenciar | M |
| Pausa | Esc |

## Jugar en cooperativo

1. En el Bastión, ve a la **Sala cooperativa** (al noreste) y crea una sala.
2. Tus amigos entran desde el mismo sitio: buscándola en la red local o con el código de sala.

- Todos deben tener la **misma versión** del juego.
- El código contiene la dirección IP del anfitrión: compártelo solo con gente de confianza.
- Por internet, el juego intenta abrir el puerto del router solo (UPnP). Si no lo consigue, el anfitrión debe abrir el puerto UDP 24847.

## Para desarrolladores

Hecho con [Godot 4.8](https://godotengine.org/) y GDScript. Clona el repositorio y abre la carpeta `glorp/` como proyecto.

- [Arquitectura, pruebas y cómo publicar una versión](docs/ARCHITECTURE.md)
- [Historia del mundo](docs/LORE.md)
