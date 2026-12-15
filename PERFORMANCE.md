# Rendimiento

## Medición de referencia 2.5D

Una ejecución de `tests/modern_25d_reference_test.gd` con Godot 4.7.2, macOS y Apple M5 midió intervalos entre `process_frame` en 1280×720, ocho combatientes de prueba y renderer GL Compatibility. La muestra por preset es de 120 frames después de 30 frames de calentamiento:

| Preset | p50 | p99 |
|---|---:|---:|
| Bajo | 10.18 ms | 12.68 ms |
| Medio | 9.12 ms | 10.87 ms |
| Alto | 8.86 ms | 11.17 ms |
| Ultra | 8.68 ms | 12.30 ms |

Estos son los valores de una ejecución con la iteración modular y cámara inclinada; una ejecución previa con Forward Mobile dio p50 de 16.65–16.68 ms y p99 de 16.95–17.23 ms, limitada por sincronización de pantalla. Son resultados de una máquina y una escena de referencia, no un benchmark de capacidad máxima ni una garantía de FPS. El test no mide por separado CPU, GPU, memoria o tráfico de red, y los tiempos de `process_frame` no certifican rendimiento en otras configuraciones.

La captura real 1280×720 ya no presenta el corte vertical anterior; el test valida el viewport, los siete juegos PBR, vidrio y la fachada modular. Los mapas PBR importados generan mipmaps y se filtran anisotrópicamente. La captura de referencia detiene la simulación y oculta temporalmente zona segura/trazadores para evaluar el escenario. Al cerrar Godot siguen apareciendo RIDs/recursos y objetos vivos; la limpieza de la escena de prueba queda pendiente.

Siguiente validación: corregir el teardown, evaluar operadores y escenario con arte final y perfilar partidas reales. Para certificar rendimiento comercial, registrar además configuración, equipo, duración, entidades/clientes, FPS y tiempo de frame, CPU/GPU/memoria y tráfico de red; medir entrenamiento y partidas reales por separado. El objetivo de 60 FPS y las resoluciones 1080p/1440p/4K siguen sin verificarse.


## Primer paso de física 3D en la sala

Una ejecución de la matriz ENet de 2/4/8/16 procesos en loopback, con simulación a 4× y servidor headless, muestreó el proceso servidor 640 veces. En esa ejecución el pico RSS observado fue 294848 KB y el pico de CPU muestreado fue 22,7 %. Es una observación local de un proceso durante la matriz, sin extrapolación a hardware modesto, GPU, VRAM o redes remotas. La importación de los dos props reutiliza mallas y texturas entre instancias. Los disparos del cliente reciclan hasta ocho fuentes audio posicionales.

## Iteración de despliegue y puente grúa

Una ejecución de la escena de referencia con Godot 4.7.2, Apple M5, macOS y GL Compatibility a 1280 × 720, con ocho participantes, registró los siguientes intervalos entre frames.

| Preset | p50 | p99 |
|---|---:|---:|
| Bajo | 8,37 ms | 11,68 ms |
| Medio | 8,65 ms | 22,16 ms |
| Alto | 8,55 ms | 12,87 ms |
| Ultra | 9,29 ms | 19,42 ms |

La muestra combina el nuevo puente grúa con la carga de la escena de referencia. Los resultados incluyen variación de temporización y no aíslan el coste de cada recurso. La grabación de partida usa Movie Maker con un reloj de captura a 30 FPS. No se usa esa frecuencia como medición de rendimiento.

## Cofres y distribución local

Se preservó una copia de la configuración, escenas y scripts de referencia antes de cambiar el código. Para la comparación se usó Godot 4.7.2, Apple M5, OpenGL Compatibility, 1280 × 720, la misma configuración gráfica, cámara fija y VSync desactivado. La prueba congela el combate y mide 160 intervalos de render tras 45 fotogramas de adaptación. La tasa de 1 % bajo es la inversa del promedio de los dos intervalos más lentos. Las tasas representan el ritmo de render solicitado por el arnés.

| Escena del cofre cerrado | Anterior | Revisada |
|---|---:|---:|
| Tiempo medio de fotograma | 4,11 ms | 4,33 ms |
| FPS medios calculados | 243,14 | 231,19 |
| FPS mínimos calculados | 169,32 | 147,10 |
| 1 % bajo | 170,24 | 152,82 |
| p99 de tiempo de fotograma | 5,84 ms | 6,29 ms |
| Llamadas de dibujo en el fotograma muestreado | 390 | 391 |
| Primitivas enviadas en el fotograma muestreado | 413 808 | 414 840 |
| Pico RSS del proceso | 820,12 MiB | 821,56 MiB |
| Memoria de vídeo informada por Godot | 452,66 MiB | 452,68 MiB |
| Desde el inicio del arnés al primer fotograma de escena | 2,294 s | 2,298 s |

La media y la cola de la repetición emparejada empeoraron. En la primera pareja, la media también empeoró (3,89 a 4,27 ms), mientras el p99 bajó (7,07 a 6,00 ms). La variación impide atribuir una mejora estable de FPS o tirones. Agrupar las piezas inmóviles por material y política de sombras redujo las llamadas del prototipo nuevo de 410 a 391 en esta vista. La tapa y el pestillo conservan sus pivotes. Faltan medidas separadas de CPU y GPU por sistema, un perfil del servidor en partidos completos y un seguimiento de memoria de larga duración. [Antes](docs/capturas/cofre-antes.png) · [Después](docs/capturas/cofre-despues.png).

La prueba sintética de empaquetado usa 120 objetos y 400 observaciones tras 20 iteraciones de adaptación. La mediana bajó de 131 a 49 µs (62,6 %) y el p99 de 158 a 70 µs. Los fragmentos sumaron 4680 bytes en ambas versiones y conservaron el límite por fragmento. Es una medición de ese método en un solo equipo. No mide tráfico ENet ni reducción total de CPU del servidor.

Reproducción desde la raíz con Godot 4.7.2:

```sh
godot --path . --disable-vsync --script res://tests/chest_performance_benchmark.gd
godot --headless --path . --script res://tests/loot_packet_benchmark.gd
sh scripts/export_local.sh /ruta/Godot --archives
```

### Almacenamiento

| Espacio asignado en desarrollo, mayor a menor | Anterior | Revisado |
|---|---:|---:|
| Proyecto completo | 18,81 GiB | 20,47 GiB |
| Builds y descargas locales | 18,51 GiB | 20,16 GiB |
| Caché regenerable de Godot | 118,84 MiB | 118,84 MiB |
| Documentación, imágenes y vídeos de evidencia | 91,96 MiB | 97,95 MiB |
| Recursos originales de arte y audio | 80,03 MiB | 80,03 MiB |
| Extensión SQLite y dependencias locales | 19,37 MiB | 19,37 MiB |

Dentro de `assets/`, los bytes lógicos corresponden a 51,06 MiB de texturas e imágenes, 27,51 MiB de modelos con animaciones embebidas, 0,60 MiB de audio y 0,31 MiB de fuentes y metadatos. No se midieron las pistas de animación por separado del modelo que las contiene. Entre los directorios de recursos destacan Poly Haven (68 MiB asignados) y Quaternius (10 MiB). Las builds antiguas son el principal candidato de limpieza y se conservaron. Los dos intentos intermedios de exportación de esta fase quedaron fuera del proyecto en almacenamiento temporal. El repositorio de trabajo aumentó por conservar versiones y por incluir copias nativas y ZIP.

| Plataforma | Instalación anterior | Instalación revisada | ZIP anterior comparable | ZIP revisado |
|---|---:|---:|---:|---:|
| macOS Apple Silicon | 282,29 MiB universal | 197,78 MiB | 170,85 MiB universal | 139,76 MiB |
| macOS Intel | 282,29 MiB universal | 202,30 MiB | 170,85 MiB universal | 143,04 MiB |
| Windows x64 | 223,64 MiB | 223,64 MiB | 149,17 MiB | 149,18 MiB |
| Linux x64 | 190,16 MiB | 190,17 MiB | 140,16 MiB | 140,17 MiB |

La instalación de macOS ahorra 84,51 MiB (29,9 %) en ARM y 79,98 MiB (28,3 %) en Intel. Los ZIP nativos ahorran 18,2 % y 16,3 % frente al ZIP universal anterior con el mismo método de compresión. El paquete universal sigue disponible. El PCK de juego coincide byte a byte entre las tres variantes de macOS de la revisión. Los ZIP de Windows y Linux permiten distribuir paquetes independientes con su biblioteca SQLite. No hay un ahorro comparativo material en esas dos plataformas. Se mantuvieron las exclusiones de pruebas, documentación y builds anteriores. La caché global de editor queda fuera del export y no se borró. El tamaño de Steam depende de sus depots, que no se crearon ni publicaron.

## Separación del servidor y ajustes de rendimiento

### Servidor headless en macOS

En el mismo Apple M5, Godot 4.7.2 y loopback se midieron tres arranques por versión, con base SQLite temporal nueva. El reloj comienza al crear el proceso y termina al anunciar el puerto. RSS se toma 350 ms después del aviso, sin clientes ni bots activos. El conjunto de reglas, físicas y navegación es el mismo.

| Medición mediana | Antes | Después | Variación |
|---|---:|---:|---:|
| Tiempo hasta escuchar | 1.188,03 ms | 247,24 ms | −79,2 % |
| Memoria residente | 478,77 MiB | 184,69 MiB | −61,4 % |

Antes, el script de sala cargaba la vista 3D, los modelos y los overlays gráficos al compilar sus dependencias. Ahora se cargan al construir el HUD del cliente o la escena de referencia. El servidor también comprueba una sola vez por tick el tamaño de los fragmentos compartidos. Conserva los fragmentos privados por destinatario y la validación del límite de bytes antes de enviar. Las mediciones anteriores cuantifican arranque y reposo. No separan el coste de IA y físicas bajo carga, la CPU de una ronda completa ni los bytes UDP en tránsito.

### Render de Battle Royale

Comparación en el Apple M5, OpenGL Compatibility, 1280 × 720, ocho operadores, cámara de referencia, VSync desactivado y el mismo guion de zona y trazadores. Se cronometran 1.000 intervalos después de 90 fotogramas de adaptación. Se calcula el 1 % bajo de los diez intervalos más lentos. El 0,1 % bajo sólo tiene un intervalo y es sensible a picos aislados. El perfil Extremo se mide aparte y renderiza el mundo 3D a un tercio de resolución por eje.

| Muestra | Ultra anterior | Ultra revisado | Extremo opcional |
|---|---:|---:|---:|
| FPS medios calculados | 187,35 | 193,07 | 273,71 |
| 1 % bajo | 37,25 | 56,25 | 57,43 |
| 0,1 % bajo | 12,98 | 12,61 | 9,84 |
| Tiempo medio de fotograma | 5,3375 ms | 5,1794 ms | 3,6535 ms |
| Tiempo medio de sincronización de vista en CPU | 0,1322 ms | 0,0976 ms | 0,0879 ms |
| CPU de usuario y sistema durante el proceso completo | 5,90 s | 5,93 s | 4,79 s |
| Pico RSS del proceso | 857,84 MiB | 851,33 MiB | 845,70 MiB |
| Memoria de vídeo informada por Godot | 454,19 MiB | 454,19 MiB | 384,36 MiB |
| Llamadas de dibujo en último fotograma | 590 | 591 | 304 |
| Tiempo del arnés al primer fotograma de escena | 2,409 s | 2,463 s | 2,509 s |

Ultra revisado mantiene la configuración de calidad anterior. La sincronización de vista tarda un 26,2 % menos en esta muestra. El 0,1 % bajo empeoró ligeramente y no se redujo el tiempo inicial de la escena. El SSIM de las dos capturas de Ultra fue 0,9968. El benchmark mide un recorrido programado en la fábrica, sin una partida viva ni exposición de latencia de entrada o tiempo separado de GPU. Los valores no certifican 60–240 FPS estables. [Ultra antes](docs/capturas/rendimiento-ultra-antes.png) · [Ultra después](docs/capturas/rendimiento-ultra-despues.png) · [Benchmark en el juego](docs/capturas/benchmark-integrado.png).

Reproducción desde la raíz con Godot 4.7.2 y sin otros procesos de medición gráficos:

```sh
godot --path . --disable-vsync --script res://tests/render_performance_benchmark.gd
DZ_RENDER_PRESET=extreme godot --path . --disable-vsync --script res://tests/render_performance_benchmark.gd
```

### Distribución y almacenamiento

El punto de comparación anterior es `build/local.yawwdc/`. Se mantuvieron texturas, modelos, animaciones, audio y PCK de cliente completo. Los ZIP nativos de jugador se crean desde copias temporales y conservan la opción de reinstalar la aplicación nativa. Los paquetes dedicados omiten audio y datos de representación que el proceso headless no utiliza.

| Uso | Anterior | Revisado | Ahorro |
|---|---:|---:|---:|
| Servidor Linux x64 instalado | 190,17 MiB, cliente en headless | 75,88 MiB dedicado | 114,29 MiB (60,1 %) |
| Descarga del servidor Linux | 140,17 MiB | 29,46 MiB | 110,71 MiB (79,0 %) |
| Servidor macOS instalado | 282,29 MiB, cliente universal en headless | 168,00 MiB dedicado | 114,29 MiB (40,5 %) |
| Descarga del servidor macOS | 139,76 MiB, ZIP Apple Silicon | 60,09 MiB, ZIP dedicado universal | 79,67 MiB (57,0 %) |
| Descarga de jugador, por plataforma | 139,76–149,18 MiB | 139,78–149,20 MiB | Variación menor de 0,02 MiB por ZIP |
| Carpeta de exportación, con todos sus paquetes | 1,65 GiB | 1,59 GiB | 0,066 GiB |
| Proyecto local con historial de builds | 20,47 GiB | 22,06 GiB | Creció al conservar la nueva exportación y las anteriores |

En la build dedicada de macOS el PCK pesa unos 1,9 MiB frente a 116 MiB en el cliente universal. Dentro del árbol de trabajo, `build/` pasa de 20,16 a 21,74 GiB, la caché regenerable está en unos 121 MiB y los originales siguen en 80 MiB asignados. Los directorios predominantes y el desglose de modelos, animaciones embebidas, texturas y audio se mantienen en el inventario de la iteración anterior. Se retiraron dos exportaciones intermedias de esta fase del árbol del proyecto a almacenamiento temporal. No se borraron builds históricas ni recursos originales. Los ZIP no representan compresión ni deltas de Steam.

### Cliente en navegador

En navegadores, el perfil inicial es **Bajo**. **Bajo** y **Medio** dibujan la escena 3D a la mitad de ancho y alto, con MSAA desactivado. La interfaz mantiene su resolución y **Alto**, **Ultra** y **Personalizado** conservan sus ajustes. El render 3D se pausa mientras la imagen del lobby lo cubre y vuelve al comenzar el despliegue. Si llegan varias instantáneas de red completas en un cuadro, el cliente aplica la más reciente. Los datos autoritativos, el ritmo del servidor y los eventos de juego conservan su funcionamiento.

En la sala web LAN, el perfil inicial es **Medio** en todos los equipos. El lobby mantiene los gráficos completos, pero actualiza su render 3D a 30 FPS mientras la interfaz continúa a 60 FPS; las acciones de cámara y equipo solicitan una actualización inmediata. El juego 3D conserva la resolución reducida y el MSAA desactivado propios del perfil Medio en navegador. El audio usa HTML5 porque el contexto HTTP local no permite AudioWorklet; empieza con el primer gesto del usuario y conserva los controles de volumen del juego.

Durante la partida, el mundo 3D se sincroniza y renderiza a 30 FPS aunque la interfaz y los snapshots de red continúan a su ritmo normal. Los operadores 2D ocultos dejan de actualizarse por duplicado en el cliente 3D. Esta reducción del trabajo visual conserva el perfil Medio y evita que la llegada de otros jugadores aumente el coste de render por fotograma.

En clientes web, los controles y los snapshots autoritativos se envían a 30 Hz. El personaje local reproduce la aceleración del servidor y cada snapshot corrige suavemente su posición; los rivales mantienen interpolación normal. Si el navegador mantiene frames por encima de 22 ms durante varias muestras, el mundo 3D baja de 30 a 20 FPS y su escala se reduce temporalmente sin cambiar el perfil Medio ni la interfaz. Esto reduce la sensación de retraso en Safari y otros navegadores sin permitir que el cliente cambie las reglas de movimiento.
