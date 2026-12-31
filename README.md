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

**Actualizar:** el juego avisa en la pantalla de título cuando sale una versión nueva y se actualiza solo desde ahí, sin perder tus personajes. Si tienes la 0.1.1 o anterior, descarga la nueva a mano esta última vez.

Es un prototipo en desarrollo: puede haber errores y cambios de equilibrio entre versiones.

## Qué hay en el juego

- **Sin clases fijas:** reparte tus atributos y combina 6 árboles de habilidades (Clérigo, Mago, Brujo, Ingeniero, Ninja y Orco) con 79 habilidades. Puedes reiniciar ambos a cambio de Esquirlas.
- **11 zonas de combate, 15 cavernas y 9 jefes**, cada jefe con sus ataques y su propia música. Cada zona tiene sus propias criaturas. En las cavernas y las zonas de paso manda un guardián.
- **Expediciones:** cada salida del Bastión trae de vuelta a los jefes y cambia de sitio cofres y lugares de interés; tu personaje recuerda lo que ya exploró, también entre sesiones. Abre un portal para volver a casa y seguir donde lo dejaste.
- **Botín:** más de 100 objetos base, afijos aleatorios, legendarios, armas de fuego y 13 tipos de ataque con animación propia. Cada arma tiene su estela, sus partículas y su impacto. Cada ficha dice si la pieza te sirve.
- **El Bastión:** el lobby, con tienda (compra, venta, mercado bizarro), el salón de juego de Bibb (tragaperras, blackjack y ruleta), los encargos de Juan, maestra de atributos, códice, sala cooperativa, cocina y una sala con muñecos para probar armas y medir el daño por segundo.
- **Un mundo que responde:** hierba, nieve y barro que reaccionan al pasar y golpear, objetos que se rompen y proyectiles que iluminan el camino.
- **La cocina de Moraga:** un gato mágico y serio que cocina. Siéntate a la mesa redonda, combina hasta 3 ingredientes y sal con una mejora de 15 minutos. Se paga en Esquirlas, algunos platos dan más experiencia y se desbloquean más al subir de nivel.
- **Cooperativo** de hasta 4 jugadores, por internet o en red local. El ordenador del anfitrión hace de servidor. Incluye chat, comercio entre jugadores y flechas que señalan a los compañeros fuera de pantalla.

| El Bastión y la cocina | La carta de Moraga |
| --- | --- |
| ![Lobby con la cocina de Moraga](docs/img/bastion.png) | ![Menú de ingredientes y platos](docs/img/carta.png) |

![Combate contra la Matriarca Fúngica](docs/img/jefe.png)

## Controles

| Acción | Tecla |
| --- | --- |
| Moverse | WASD o flechas |
| Arma 1 | Clic izquierdo o J |
| Arma 2 (o habilidad 1 si no llevas) | Clic derecho o K |
| Habilidades | X, Q, R, F, G, V (se cambian en Ajustes) |
| Barra extra de habilidades (se activa en Ajustes) | Z, H, N, Y, U, 5 (se cambian en Ajustes) |
| Impulso | Mayús o Espacio |
| Interactuar | E |
| Objetos del cinturón | 1 a 4 |
| Inventario / Personaje / Habilidades | I / C / T |
| Mapa | Tab |
| Portal al Bastión | B |
| Encargos | L |
| Ver nombres del botín y detalle de un objeto | Alt |
| Silenciar | M |
| Chat de la sala | Intro (Enter) |
| Pausa | Esc |

## Jugar en cooperativo

1. En el Bastión, ve a la **Sala cooperativa** (al noreste) y crea una sala.
2. Copia el código y pásaselo a tus amigos.
3. Ellos van al mismo sitio, pegan el código y pulsan **Unirse**. En la misma red también verán la sala en la lista.

- Funciona por internet **sin abrir puertos ni instalar nada más**.
- Todos deben tener la **misma versión** del juego.
- El ordenador del anfitrión lleva la partida: si cierra la sala, se acaba para todos.
- Los jugadores se conectan directamente entre sí, así que pueden ver la dirección IP de los demás. Comparte el código solo con gente de confianza.
- Para encontrarse, el juego usa servicios públicos gratuitos (MQTT y STUN). Por ahí solo pasa el saludo inicial, cifrado; la partida va directa.
- Si dos jugadores tienen redes muy cerradas (por ejemplo, ambos con datos móviles), puede que no logren conectarse. Prueben a que otra persona cree la sala.

## Para desarrolladores

Hecho con [Godot 4.8](https://godotengine.org/) y GDScript. Clona el repositorio y abre la carpeta `glorp/` como proyecto.

- [Arquitectura, pruebas y cómo publicar una versión](docs/ARCHITECTURE.md)
- [Historia del mundo](docs/LORE.md)
