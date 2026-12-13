# DEADZONE: LAST STAND

Estado: **desarrollo temprano**; no es un producto terminado ni un battle royale completo. Instalar [Godot 4.7.2 estable](https://github.com/godotengine/godot/releases/tag/4.7.2-stable), abrir `project.godot` en el editor y pulsar F5. También: `godot --path .` si el ejecutable está en PATH.

Abre la aplicación para entrar en **THE BASTION**. Pulsa **JUGAR** o **BATTLE ROYALE 3D** para entrar en una partida. Si el puerto local está libre, el juego arranca su servidor en loopback, autentica el perfil e inicia una partida con bots. Si ya hay un servidor experimental compatible, se utiliza la sala existente.

Al arrancar se presenta la marca del juego, se carga el lobby y se entra en **THE BASTION → JUGAR**. El hangar 3D muestra al operador equipado, DROPSHIP-09 y utilería industrial. El perfil del ámbito activo muestra su último equipo sincronizado y, cuando hay una caché reciente, el nivel, XP y SCRAP registrados por el servidor. Las operaciones de perfil, tienda y taquilla se validan en la sala local. Amigos, invitaciones, misiones nuevas, pase y clasificación global siguen pendientes. [Captura del lobby](docs/capturas/the-bastion-lobby.png)

Las escenas de entrenamiento y referencia permanecen en el proyecto para desarrollo y pruebas desde Godot. **BATTLE ROYALE 3D** es el único modo que ofrece el menú.

El Battle Royale local usa cámara de hombro y físicas 3D autoritativas durante el combate en IRON DISTRICT. WASD se orienta con la vista, el ratón apunta horizontal y verticalmente, Q cambia de hombro, clic derecho acerca la cámara y Espacio salta en tierra. El mapa táctico, las rutas de bots y las reglas de zona conservan su proyección horizontal. El paracaídas 3D visible durante el descenso usa la variante equipada que replica el servidor, con la misma representación que la vista previa de la tienda.


La escena de referencia 2.5D conserva la simulación 2D y ahora ensambla una fábrica modular PBR con ventanas acristaladas, cámara inclinada y viewport separado del HUD. La biblioteca de materiales comprueba siete juegos PBR de Poly Haven; la captura real ya no muestra el recorte anterior. Sigue siendo experimental: el suelo no tiene mapas PBR completos, operadores y parte de la utilería son provisionales, y no hay todavía una isla ampliada. Véanse [ART_DIRECTION](ART_DIRECTION.md), [RESEARCH](RESEARCH.md) y [PERFORMANCE](PERFORMANCE.md).

El entrenamiento incorpora aceleración, frenado, recuperación mínima del sprint, siluetas animadas, confirmación visual de impactos y sonidos provisionales de disparo y recarga. El patio utiliza una textura CC0 y marcas propias; todavía no es IRON DISTRICT completo. La sala de red reproduce el disparo en una fuente posicional 3D con el recurso de audio existente. Investigación y límites: [RESEARCH](RESEARCH.md).

## Despliegue e IRON DISTRICT

DROPSHIP-09 usa la misma malla importada y pintura industrial en el hangar y en vuelo. La cámara alta sigue el fuselaje al comenzar el despliegue. Pulsa **Espacio** para saltar, **WASD** para dirigir la caída y **F** para abrir el paracaídas. La dirección gana y pierde velocidad gradualmente y la apertura frena el descenso de forma progresiva en el servidor. El operador mezcla poses esqueléticas distintas en caída y descenso; el paracaídas se abre progresivamente y la sombra queda en el suelo. Son aproximaciones provisionales: no hay simulación de tela, las manos no siguen las cuerdas y faltan animaciones y modelos finales. El HUD muestra la altura en metros visuales. IRON DISTRICT mide **60 × 45 m** en la escena 3D y la isla y la ciudad siguen pendientes.

## Builds locales

Con las plantillas oficiales de Godot 4.7.2 instaladas, ejecuta `sh scripts/export_local.sh "$(command -v godot)"` desde la raíz. El script genera un directorio nuevo en `build/` con la app de macOS, la build Windows x64, la build Linux x64 y los registros. Conserva junto a cada binario la biblioteca SQLite de su carpeta. La app macOS lleva firma ad hoc para pruebas locales. Windows, Linux y Steam Deck requieren pruebas en sus plataformas antes de anunciarlos.

## Sala multijugador experimental

En una terminal, desde la raíz y con Godot en PATH:

```sh
godot --headless --path . res://scenes/network_game.tscn -- --server
```

Tras arrancar el servidor manual, selecciona **BATTLE ROYALE 3D**. El primer jugador autenticado puede pulsar **B** para activar bots y **Enter** para iniciar: tras una cuenta atrás de tres segundos se completa hasta ocho participantes con bots identificados. Sin bots se necesitan al menos dos clientes en el mismo ordenador. Durante el despliegue, **Espacio** salta del avión, **WASD** dirige la caída y **F** abre el paracaídas; se abre automáticamente como seguridad. Tras aterrizar: ratón apunta/dispara, WASD mueve, R recarga, **E** abre el contenedor cercano o recoge el objeto más próximo, **I** abre inventario y **1–5** usan/acceden a las ranuras rápidas. El inventario permite arrastrar o enfocar ranuras, intercambiar, dividir stacks y soltar objetos. La recogida automática configurable y toda acción de inventario se validan en el servidor.

Para abrir dos clientes en el mismo equipo, usa un ámbito de perfil distinto en cada proceso, por ejemplo `godot --path . -- --profile-scope=prueba-a` y `godot --path . -- --profile-scope=prueba-b`. Abre **BATTLE ROYALE 3D** en ambos. El anfitrión se asigna al autenticar el primer perfil.

El mapa separado IRON DISTRICT es una primera distribución jugable con fábrica, subestación, almacén y oficinas provisionales. A los 30 segundos de combate, si la partida sigue activa, BLACKOUT oscurece la fábrica y bloquea una entrada cuando está libre; pulsar E junto al generador la desbloquea. Se restablece automáticamente tras 35 segundos. Es un primer evento, no el sistema completo.

En la vía industrial se han sustituido los arbustos geométricos dispersos por hierba y arbustos de Poly Haven, agrupados en los márgenes y fuera de las huellas de los edificios. Un compresor importado sustituye una de las máquinas geométricas; tres conjuntos de tuberías visten la fábrica y seis bidones el área de carga. Son elementos visuales sin colisión; aún quedan geometría provisional, zonas vacías y mejoras de navegación y arte. [Licencias](LICENSES.md) · [Comparativa y pruebas](TESTING.md).

La zona segura tiene una barrera roja translúcida de 32 m de altura, sincronizada con el radio que envía el servidor. Fuera de ella, el HUD muestra la distancia aproximada hasta el límite y el minimapa indica la dirección hacia el centro. Es una primera mejora visual: faltan ajustes de intensidad, sonido y efectos de peligro, así como una evaluación de accesibilidad y de legibilidad durante partidas reales.

El mapa incluye once clases de contenedor: cinco cofres de rarezas/identidades distintas, cajas de munición, médicas y de equipamiento, mochila abandonada, caja fuerte y suministro aéreo. Su contenido lo genera el servidor solo al abrirlos; los estados y objetos compartidos se sincronizan en fragmentos de menos de 1100 bytes. El botín incluye rifle/pistola, munición por categoría, placas, botiquines, humo y accesorios. Hay cinco ranuras rápidas, ocho espacios de mochila, límites de capacidad, división, intercambio y soltar. Las eliminaciones dejan caer el equipamiento una sola vez. Las seis rarezas afectan a cantidad/calidad visual, no al daño.

Esta es una primera versión funcional, no un inventario comercial completo: hay solo dos armas, los accesorios todavía no se instalan, el humo cubre visualmente pero no bloquea impactos y se coloca un ejemplar de cada clase de contenedor en coordenadas fijas. Los elementos y sus sonidos son dibujos/tonos procedurales provisionales; no son modelos 3D finales. No se ha probado con dispositivos de mando ni con usuarios.

Al finalizar, aparece una presentación original de victoria o derrota con operador, puesto, eliminaciones, daño, precisión, supervivencia y eventos BLACKOUT. El servidor autentica perfiles, calcula XP/SCRAP a partir de estadísticas del servidor y los guarda en SQLite con transacciones e idempotencia por UUID de partida. Un diario local de resultados pendientes permite recuperar pagos tras reiniciar el servidor; hay historial, insignias, desafíos y maestría básica, y el lobby abre el archivo de perfil con **F2** o el botón **PERFIL**.

La tienda/taquilla inicial contiene 20 cosméticos de cuatro colecciones, filtros por categoría y propiedad, vista previa 3D, favoritos y conjuntos guardados. Las compras en SCRAP, propiedad, equipamiento, favoritos y conjuntos se validan y persisten en el servidor; el servidor fija los precios y procesa las compras repetidas sin volver a cobrar. [Captura real de la tienda](docs/capturas/tienda-scrap.png). La prueba automatizada de red también comprueba compra, duplicado, cobro exacto y equipamiento sincronizado. SQLite crea una copia local rotativa.

Esta persistencia y economía son para desarrollo local: el servidor escucha exclusivamente en **127.0.0.1:19090**. La sala privada puede usar un puente UDP de acceso explícito en una red Tailscale. La prueba entre conexiones de Internet distintas queda pendiente. [Cómo jugar con amigos](docs/SALA_PRIVADA.md). ENet no cifra el tráfico y las credenciales se guardan en la configuración local del cliente. No hay cuentas online, protección comercial contra abuso, PostgreSQL, catálogo remoto ni tienda en línea. Las ofertas son cosméticos visuales comprados solo con SCRAP ganado jugando; no hay dinero real, cajas de pago ni ventajas competitivas. Si el servidor pierde su base de datos, el cliente no puede restaurar el progreso; conserva también el archivo `user://profiles.sqlite3` del servidor y su copia `.bak`. Recompensas creadas antes de un fallo se guardan en `user://pending_match_rewards` para reintento.

El audio de resultado y de contenedor usa señales sintetizadas provisionales. Contratos, recompensas cosméticas de resultados, packs, poses seleccionables y música final todavía no existen; se identifican como pendientes. Los cosméticos del catálogo usan variaciones de materiales y geometría procedural provisional, no modelos finales ni assets comerciales.

Se han completado dos rondas automatizadas por cliente con 2, 4, 8 y 16 procesos cliente ENet independientes en loopback, incluyendo lobby, despliegue, botín, BLACKOUT, combate, resultados, recompensas y revancha. La simulación se acelera para desarrollo; no es una prueba de duración normal, usuarios humanos ni rendimiento de lanzamiento. No se han conectado dispositivos físicos ni validado una partida LAN. Consulta [TESTING](TESTING.md) para reproducir las comprobaciones en loopback. No hay matchmaking, isla de espera, inventario comercial completo, audio de combate en red, integración Steam, mando físico probado ni traducciones completas. Véanse [ROADMAP](ROADMAP.md), [TASKS](TASKS.md), [auditoría inicial](docs/AUDITORIA.md) y [preparación de Steam](STEAM_RELEASE.md). No se garantiza rendimiento ni viabilidad comercial.

### HUD y cartografía de combate

En la sala experimental, **M** abre el mapa táctico de IRON DISTRICT. La rueda amplía el mapa y el botón central permite arrastrarlo. Clic marca un lugar y clic derecho lo borra. **N** cambia la orientación del minimapa y **Z** alterna el zoom. **Tab** abre el inventario en vida y cambia de objetivo al espectar. En combate, la rueda cambia entre armas en los accesos rápidos. La zona, las bajas, la salud, el blindaje, la munición y las ranuras proceden de la partida. El distrito jugable mide 60 × 45 m. El diseño de isla está en [GAME_DESIGN.md](GAME_DESIGN.md).

### Render avanzado y animación de combate

La build de escritorio usa Compatibility por defecto. Añade `--rendering-method forward_plus` al iniciar el ejecutable para usar Forward+ en equipos compatibles. En ese renderizador **Alto** activa oclusión ambiental en pantalla y **Ultra** añade iluminación indirecta en pantalla. El mismo Battle Royale reproduce clips nativos de movimiento, salto, aterrizaje, impacto, saludo y muerte. El retroceso y la pose de recarga reciben las señales del servidor, que conserva la autoridad sobre munición, daño y movimiento. [Comparativa y decisión](RESEARCH.md) · [Mediciones y pruebas](TESTING.md)

### Operador compartido y bots

El lobby, la tienda, la taquilla, el campo 3D, la partida y los resultados comparten el operador importado. Las vistas aplican el equipamiento del perfil y la partida mantiene las reglas de armas y botín del servidor. El entrenamiento 2D conserva su escena original.

El servidor local usa dificultad normal y completa hasta ocho participantes cuando se habilitan bots. Las opciones del servidor `--bot-difficulty=0..4` y `--bot-fill=2..16` permiten ajustar dificultad y aforo total. Los bots se identifican como tales, usan la navegación del distrito y pueden priorizar recursos, cobertura, zona o BLACKOUT de acuerdo con su perfil. Pueden devolver el fuego durante una retirada, cambiar a un arma con munición y aplicar varias placas. La IA sigue siendo provisional y necesita pruebas con personas; tampoco hay ragdolls ni destrucción ambiental física.
