# Cambios

## Rendimiento del servidor y perfiles gráficos

- La simulación dedicada evita precargar la vista del cliente y valida una sola vez los fragmentos de red compartidos.
- La vista reutiliza los trazadores, la geometría de zona y los datos de recorte de muros entre cambios. Ultra conserva los parámetros de calidad anteriores.
- THE BASTION incorpora ajustes gráficos persistentes, perfil Extremo y Personalizado, benchmark y monitor de partida. Hay exportaciones compactas para servidores Linux y macOS.

## Apertura de cofres y distribución

- Los cofres abren con pestillo, bisagra, luz interior, partículas y audio 3D. Su loot aparece escalonado y cae con la simulación local existente.
- El servidor empaqueta los objetos con un presupuesto de bytes fijo por entrada. Se conserva el formato y el límite de fragmentación.
- El exportador local puede producir ZIP por plataforma y paquetes macOS nativos, además de conservar el paquete universal.

## Físicas de locomoción, mochila y loot

- La cápsula comparte aceleración y frenado con bots y jugadores y mantiene una velocidad solicitada más uniforme en rampas transitables.
- La mochila acompaña aceleración, giro, caída y aterrizaje con una oscilación amortiguada. THE BASTION utiliza un movimiento de reposo.
- Los objetos generados caen y reposan con gravedad y colisiones 3D locales. El servidor fija su punto de recogida y corrige descartes junto a obstáculos y bordes.

## Recogida de recursos por los bots

- La IA verifica que la ruta termina dentro del alcance real de interacción y conserva el trayecto mientras sigue persiguiendo el mismo recurso.
- El servidor intenta recoger el objeto o abrir el cofre que el bot eligió. Un intento fallido activa una espera para ese recurso. El resumen de partida registra recogidas, aperturas e intentos rechazados.

## Reacciones de bots y físicas de vuelo e impactos

- Los bots conservan durante una maniobra el objetivo visible y el rumbo de combate. La nueva personalidad prudente prioriza recursos y evita investigar sonidos por sí sola. La atenuación de sonido usa volúmenes del distrito.
- El planeo gira y acelera progresivamente. La vela deforma sus celdas centrales, conserva los anclajes y acompaña la carga del giro.
- Los impactos en hormigón desprenden fragmentos con masa, gravedad, rebote y choque con el escenario. El cliente limita los fragmentos a 24 y los retira automáticamente.

## Ajustes de bots y caída libre

- El servidor consume la orden de salto al abandonar el avión y rechaza órdenes de salto terrestre de bots. La caída acelera desde una velocidad de salida hasta el límite y conserva el frenado del paracaídas.
- Los bots siguen las huellas de las colisiones 3D para planificar, ajustan el paso al acercarse a cada punto y mantienen el desvío de recuperación hasta completarlo o quedar bloqueados de nuevo. Giran de forma progresiva y mantienen un error de puntería estable entre decisiones.
- Las decisiones de recogida usan la prueba de alcance 3D de las interacciones. Los bots pueden escuchar contenedores, aterrizajes y la restauración del generador.

## Pantalla de despliegue

- La cuenta atrás antes de embarcar en DROPSHIP-09 muestra un plano de IRON DISTRICT, el tiempo restante y los controles de salto y paracaídas.

## Battle Royale en tercera persona

- Movimiento de combate, salto, rampa, hitboxes y rayos de disparo resueltos con física 3D en servidor.
- Cámara perspectiva sobre el hombro en la sala y el despliegue. Geometría PBR en coberturas y estación de BLACKOUT. Corrección de la pose esquelética base del operador.
- La carga de THE BASTION conserva su pantalla visible y evita la ruta de carga en segundo plano que reproducía el aviso de ObjectDB durante el arranque.

## Inicio en THE BASTION y campo local 3D

- El ejecutable presenta la marca, muestra la carga y abre JUGAR en THE BASTION. Navegación superior, operador centrado y resumen del último perfil sincronizado.
- Mejoras de previsualización de equipamiento y paracaídas 3D compartido con el cliente de Battle Royale.
- Campo local de la fábrica con físicas 3D, rampa, blancos y comparación entre cámara de hombro y cenital.
- Presets de exportación reproducible para macOS, Windows x64 y Linux x64.

## Sala local y tienda SCRAP

- El servidor solo enlaza a loopback. La autoridad de anfitrión se asigna al autenticar el perfil y se transfiere entre perfiles autenticados. Las conexiones pendientes quedan fuera del mínimo y se retiran antes del despliegue.
- Los controles de compra, taquilla, vista previa y conjuntos ya se añaden al árbol de la escena. Su ausencia también provocaba fugas al cerrar la tienda.
- La cámara 2.5D espera a que el cliente esté conectado antes de consultar el ID local de ENet.

## Loot avanzado e inventario autoritativo

- Añadidas once clases distintas de contenedor con estado abierto sincronizado, contenido generado en servidor una sola vez, efectos de proximidad en contenedores de alto valor y apertura audiovisual procedural.
- Ampliado el botín con armas, munición categorizada, placas, botiquines, humo y accesorios; las representaciones usan siluetas geométricas con volumen y rareza en lugar de marcadores circulares.
- Añadidos cinco accesos rápidos, mochila de ocho espacios, recogida automática configurable, ordenamiento, intercambio, división y soltar objetos. El servidor valida cada acción y capacidad.
- Las eliminaciones dejan caer equipo, reservas y objetos de mochila con IDs únicos; la rutina de eliminación impide crear los drops dos veces. El blindaje absorbe daño de armas antes de salud y el humo temporal oculta visualmente operadores.
- Extendido el protocolo para fragmentar loot en lotes, sincronizar contenedores/humo y enviar el inventario propio como un fragmento autenticado; cada paquete se comprueba contra el límite de 1100 bytes.
- Añadidas pruebas de reglas, UI y sincronización ENet de los once contenedores y del inventario. Las envolturas de red siguen mostrando los `PASS` internos pero fallan en teardown por fugas RID/texto conocidas de Godot headless.
- Limitaciones: distribución fija de un contenedor por clase, solo dos armas, accesorios no equipables, humo que no bloquea impactos, sin mando físico probado y recursos visuales/sonoros procedurales provisionales.

## Tienda SCRAP y taquilla inicial

- Añadido catálogo de 20 cosméticos visuales de las colecciones BASTION ISSUE, GHOST SIGNAL, IRON RECON y HAZARD CONTROL, con precios definidos solo en el catálogo del servidor.
- Añadida UI integrada de tienda/taquilla con filtros, propiedad, favoritos, conjuntos, acciones validadas y vista previa 3D; el perfil autenticado muestra inmediatamente las compras y el equipo sincronizados.
- SQLite procesa compras con transacción y restricción única por jugador/artículo; el servidor calcula el cobro, evita dobles cargos y mantiene propiedad/equipamiento persistentes.
- Añadida primera representación cosmética en operador del lobby, combate y resultados. Las partes y materiales son procedurales provisionales; no se incorporaron modelos externos.
- Añadidas pruebas de DB, UI y flujo autenticado de compra duplicada/equipamiento entre dos clientes. No se han probado redes públicas ni economía comercial.

## Lobby 3D THE BASTION

- Sustituido el menú plano por una escena 3D procedural en SubViewport con hangar, DROPSHIP-09, equipo industrial, operador, luces, sombras y partículas ambientales.
- Añadidas nueve secciones navegables, transiciones de cámara, controles de teclado y previsualización local de arma y accesorios; las secciones sin servicio funcional se identifican como pendientes.
- Recolocado el atrezzo para despejar la línea visual del operador y la nave. Captura real generada y validada con `tests/bastion_lobby_test.gd`.
- No se añadieron recursos externos. El operador sigue modelado con primitivas geométricas y no es un personaje humanoide final; el lobby no acredita calidad comercial ni servicios online.

## Perfiles persistentes y recompensas del servidor

- Incorporado almacenamiento SQLite versionado para perfiles, estadísticas acumuladas, historial, cosméticos iniciales/equipados, configuración inicial, insignias, desafíos y maestría.
- El servidor genera UUID y token de perfil; guarda el hash del token, impide sesiones simultáneas de la misma identidad y calcula las recompensas solo a partir de sus estadísticas autoritativas.
- Las partidas usan UUID, ledger único por perfil/partida y transacciones; un diario local durable permite recuperar pagos tras reiniciar. Se crean copias SQLite rotativas y operaciones auditables.
- Conectado el panel de perfil al lobby y a resultados: progreso XP/nivel, SCRAP, estadísticas, historial, insignias, desafíos, maestría y equipo. El resultado diferencia recompensas confirmadas y pendientes.
- Añadidas pruebas de perfiles distintos, pagos duplicados, historial/backup, recuperación del diario, reconexión después de reiniciar cliente/servidor y handshake autenticado con 4, 8 y 16 clientes.
- Limitación: implementación local de desarrollo; loopback, ENet sin cifrar y sin cuentas comerciales. El catálogo cosmético inicial ahora permite compras con SCRAP del juego; faltan packs, recompensas de desafíos y PostgreSQL.

## Presentación de victoria y derrota

- Añadida una pantalla animada propia con frase de victoria, operador y arma equipados, posición, eliminaciones, daño, precisión calculada, supervivencia, BLACKOUT y progreso/recompensas de sesión.
- Al ser eliminado antes del cierre, el jugador ve la posición provisional, quién lo eliminó, cuántos quedan y puede ocultar la tarjeta para seguir la partida. El anfitrión puede iniciar la revancha desde el botón; el menú sigue disponible.
- El servidor genera los resultados y asigna XP/SCRAP en memoria; no hay persistencia, cosméticos, cofres, contratos ni poses seleccionables. Esos sistemas se indican como pendientes.
- Añadida una señal musical sintetizada como recurso provisional y se separó el resultado personalizado en su propio fragmento de snapshot para respetar el presupuesto de paquetes.
- Verificado con prueba de presentación, partida de dos clientes y partida de un cliente contra siete bots hasta resultado y revancha. No se ha evaluado la calidad audiovisual ni conexiones fuera de loopback.

## Rarezas y munición de suelo

- Seis niveles de rareza con probabilidades ponderadas y presentación visual diferenciada; pistolas y reservas de munición comparten el loot fijo del mapa.
- Recogidas validadas por el servidor, con cantidades por rareza y límite de reserva; la rareza no modifica el daño.
- Metadatos de loot compactados en snapshots para respetar el presupuesto de paquetes a 16 participantes. Cofres, posiciones dinámicas e inventario completo siguen pendientes.

## Despliegue cenital con DROPSHIP-09

- Cada ronda selecciona una de cuatro rutas; el jugador permanece a bordo hasta saltar con Espacio, puede guiar la caída con WASD y abrir el paracaídas con F.
- El servidor valida por jugador el salto y la apertura, limita posiciones a IRON DISTRICT, busca una zona de aterrizaje libre y abre el paracaídas automáticamente como seguridad.
- Quienes sigan a bordo son expulsados al acabar la ruta; el combate y la zona empiezan una vez que todos aterrizan. Los bots saltan escalonadamente.
- Añadidas pruebas unitarias del despliegue y verificación del salto y paracaídas manual por ENet. Sin secuencia cinematográfica, modelo de aeronave detallado, audio de vuelo ni isla de espera.

## IRON DISTRICT y partida con bots

- Mapa de red separado con cuatro áreas transitables, más ubicaciones de loot y colisiones compartidas entre servidor y cliente; el entrenamiento permanece intacto.
- Opción del anfitrión de completar hasta ocho participantes con bots autoritativos identificados; navegación A*, visión bloqueada por muros, zona y reglas compartidas de combate.
- Cuenta atrás autoritativa para iniciar y repetir; cancelación si la sala queda por debajo del mínimo.
- BLACKOUT inicial: apagón temporizado de fábrica, cierre seguro de una puerta, restauración por generador y sincronización. No es el sistema completo.
- Snapshots divididos y ensamblados por secuencia para evitar superar el MTU observado con ocho participantes; no se ha probado pérdida de red.

## Patio y audio iniciales

- Textura CC0 de hormigón y señalización propia en el escenario compartido, sin modificar sus colisiones. Capturas comparativas en `docs/capturas`.
- Sonidos CC0 posicionales para disparos y recarga del entrenamiento, con eliminación de reproductores al finalizar. Sin audio de red ni opciones de mezcla; pendiente escucha y ajuste.
- Instrucciones locales en AGENTS.md y pruebas de inicio, bloqueo y limpieza de sonidos.

## Investigación y entrenamiento

- Investigación parcial documentada; incorporada Barlow Condensed bajo OFL 1.1.
- Límites de cámara, aceleración y frenado del entrenamiento, recuperación de sprint y señales visuales provisionales de disparo e impacto.
- Silueta y ciclo de paso provisionales, sin cambiar autoridad ni reglas de red.

## Sala experimental

- Añadidos menú provisional, servidor dedicado local y dos clientes reales con simulación autoritativa.
- Añadidos sala, inicio, armas, recogida, munición, zona, eliminaciones y revanchas; no aptos para producción.
- Añadidas pruebas de navegación, reglas y comunicación entre procesos.

## Desarrollo inicial

- Creado un campo local provisional con controles, disparos, recarga, cobertura, tres bots y condiciones de finalización.
- Añadidas pruebas automatizadas iniciales y documentación de alcance.

## Modelos importados y HUD de combate

- Añadidos modelos glTF de operadores, rifle, pistola y camioneta, con animaciones nativas, colisión autoritativa del vehículo aparcado y asfalto PBR en IRON DISTRICT.
- THE BASTION abre con el modelo Soldier en el atuendo estándar. ARSENAL permite inspeccionar los modelos importados. Los cosméticos existentes conservan sus representaciones personalizadas.
- Añadidos HUD con estado de combate, minimapa orientable, mapa táctico con zoom y marcadores, acceso con Tab al inventario y cambio de arma por rueda. El servidor y la indicación local usan la misma comprobación de visibilidad para cofres, loot y generador.

## Animación de combate y evaluación de render

- El operador importado cambia de clips al andar, correr, despegar, aterrizar, recibir un impacto, saludar y morir. Las poses de apuntado, retroceso, recarga y cambio de arma se mezclan sobre el rig nativo.
- Añadidos el tiempo de recarga, la fase vertical y la identidad del operador al estado visual replicado. La confirmación de daño, munición y movimiento sigue en la simulación del servidor.
- La apertura y el balanceo del paracaídas conservan el cosmético. THE BASTION alterna los dos reposos del operador importado y puede previsualizar su saludo.
- Hormigón PBR de Poly Haven y apliques industriales importados con cambios de emisión en BLACKOUT. Comparativa local entre Compatibility y Forward+.

## Operador compartido, bots y combate

- Unificado el rig del operador en THE BASTION, vistas de cosméticos, campo 3D, despliegue, combate y resultados. Se mantiene la autoridad del perfil sobre el equipo.
- Los bots incorporan visión con obstáculos y humo, oído localizado, memoria, seis perfiles, dificultad, navegación con recuperación, coberturas, gestión de recursos y objetivo BLACKOUT.
- El disparo confirmado activa luz, destello y partículas diferenciadas por superficie. Se añadieron el generador portátil y la chapa PBR de Poly Haven.
