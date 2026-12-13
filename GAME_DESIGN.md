# Diseño inicial

Juego objetivo: battle royale cenital táctico original, individual y por equipos. BLACKOUT PROTOCOL se plantea como un evento telegrafiado por sectores con riesgo y recompensa; existe una primera versión limitada a la fábrica. La competencia debe ser justa, sin ventajas pagadas y con bots identificados.

El entrenamiento local valida movimiento, sprint, disparo, coberturas, recarga, salud, bots y fin de partida. La sala de prueba tiene rifle y pistola, recogida, zona decreciente, eliminación y revancha, con bots opcionales hasta ocho participantes. El loot del suelo tiene seis rarezas que cambian la cantidad de munición, no el daño. IRON DISTRICT tiene cuatro áreas con entradas alternativas; la fábrica pierde energía a los 30 segundos y su generador permite restaurarla. Las rondas comienzan a bordo del DROPSHIP-09 con ruta variable, salto voluntario, dirección en caída libre y paracaídas. La duración y el equilibrio siguen siendo provisionales.

## Loot e inventario — primer sistema autoritativo

El servidor coloca once clases distintas de contenedor (cofres estándar, militar, legendario, experimental y BLACKOUT; cajas de munición, médicas y de equipamiento; mochila abandonada, caja fuerte y suministro aéreo). Abrir un contenedor cambia su estado antes de generar contenido; la interacción se procesa en el ciclo autoritativo y cada objeto recibe un ID único. El mismo estado y contenido se distribuyen en snapshots acotados. Los objetos generados tienen siluetas volumétricas dibujadas por capas, rareza, cantidad, proximidad/interacción, apertura animada y tonos sintetizados por clase.

Cada operador tiene cinco accesos rápidos, ocho espacios de mochila, munición de rifle/pistola, placas de blindaje, botiquines, granadas de humo y accesorios de inventario. Se puede recoger, ordenar con arrastre o selección/foco, intercambiar, dividir stacks y soltar objetos; las eliminaciones sueltan el equipo una sola vez. Las placas absorben daño de armas antes de la salud; el humo produce una nube temporal. La recogida automática es una preferencia local y todas las recogidas siguen comprobando distancia/capacidad en el servidor.

Este corte no equivale a un inventario comercial completo: hay dos armas, los accesorios aún no se instalan en armas, el humo es cobertura visual (no bloquea proyectiles), la distribución es una aparición fija de un contenedor por clase y las representaciones/audio son procedurales provisionales. No hay mando probado con hardware, intercambios entre jugadores, persistencia de inventario de partida ni balance probado con personas. El mapa y la duración tampoco cumplen todavía el objetivo de producción.

En entrenamiento el jugador acelera y frena; al agotar la resistencia debe recuperar 20 puntos antes de volver a correr. Un impacto en bot produce una indicación breve, además del trazador y la reacción visual. Valores provisionales sin pruebas de diversión con jugadores.

## Fin de partida — prototipo validado

El servidor calcula el puesto, ganador, eliminaciones, daño, disparos, impactos, supervivencia, eventos BLACKOUT y recompensas de sesión. El resultado muestra al operador equipado, estadísticas, progreso de nivel de sesión y acciones de revancha (solo anfitrión) o menú; una eliminación mientras la ronda continúa permite ocultar la tarjeta y seguir espectadores. «LA ÚLTIMA SEÑAL ES TUYA» identifica la victoria. La señal sonora se sintetiza en runtime y el movimiento del fondo es procedural: ninguno sustituye música, animación o audio final de producción.

XP y SCRAP solo viven en la memoria del servidor durante su proceso; no hay perfil persistente, cuenta, economía publicada ni recompensa cosmética. Cofres, contratos, poses seleccionables y cosméticos se rotulan como pendientes, no como resultados reales. La integración de red y la revancha están probadas en loopback con dos clientes y con un cliente más siete bots; la experiencia de espectador en una partida humana completa, legibilidad en distintas resoluciones y calidad audiovisual siguen pendientes.

## Experimentos de juego para IRON DISTRICT

Hipótesis de diseño. A/M/B indican expectativa alta, media o baja. En equilibrio, la columna expresa riesgo. En coste y rendimiento expresa carga. Diversión, originalidad, rejugabilidad y atractivo comercial requieren observación con personas.

| Idea | Decisión del jugador | Diversión | Originalidad | Riesgo | Coste | Carga | Rejugabilidad | Atractivo |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Desvío de corriente | Alimentar una puerta de servicio o un foco del mismo circuito. El desvío se anuncia en campo. | A | A | M | M | B | A | A |
| Parte de mantenimiento | Buscar un plano físico que revela dos circuitos próximos y una ruta de servicio. | M | M | B | B | B | M | M |
| Acceso de emergencia | Abrir desde un cuadro interior y dejar el paso disponible para quienes te siguen. | A | M | M | M | B | A | M |
| Cámara de compensación | Entrar al depósito durante una ventana breve de suministro, con salida manual siempre disponible. | A | M | M | M | B | A | A |
| Baliza de rescate | Encender una baliza visible para pedir una caja de suministros que aterriza en un patio disputable. | A | M | M | M | B | M | M |
| Batería de diagnóstico | Gastar la carga para abrir una caja de herramientas o revelar el estado eléctrico de un sector. | M | A | M | M | B | A | M |
| Registro del operador | Seguir un rastro de terminales para conocer la siguiente incidencia de la red eléctrica. | M | A | M | M | B | M | M |
| Corredor de carga | Mover un carro sobre una guía para cruzar una línea de tiro y variar la cobertura de ambos lados. | A | M | A | A | M | A | A |
| Compromiso de guardia | Mantener un cuadro bajo control unos segundos para ganar SCRAP al finalizar. La actividad es visible para rivales. | A | M | A | M | B | A | M |
| Prueba de sirena | Activar un aviso breve que delata la zona, cubre pasos durante unos segundos y consume energía local. | M | A | A | M | B | M | M |

Primer candidato para probar con personas: desvío de corriente en la fábrica, reutilizando generador y puerta. Comparar número de entradas transitadas, emboscadas, comprensión de la señal y decisiones relatadas tras la ronda.

## SECTOR ZERO — diseño de isla

IRON DISTRICT mide 60 × 45 m en el sistema 3D del servidor, 2700 m². Sus cuatro sectores jugables son Fábrica, Subestación, Almacén y Oficinas. El objetivo orientativo para SECTOR ZERO es un dominio de 8000 × 8000 m contando el litoral y el agua, con origen al centro, X al este y Z al sur. Para 8–16 participantes se plantea empezar con un área terrestre activa de 500–800 m de ancho, con 3–6 enclaves y dos rutas de rotación como mínimo. Estas medidas de isla y área activa son propuestas de diseño.

| Región | Puntos de interés propuestos | Conexiones y decisiones de nivel |
| --- | --- | --- |
| Costa oeste | 01 Puerto del Lastre · 02 Almacenes de Sal · 03 Taller del Dique · 04 Dunas del Cable · 05 Acantilado del Faro | Patios de grúas y almacenes interiores conectados por vías. La costa exterior es una ruta secundaria hacia la subida al faro. |
| Ciudad sur | 06 Ciudad de Aguja · 07 Bolsa de Plomo · 08 Barrio del Horno · 09 Hospital de la Linde · 10 Mercado del Pasaje · 11 Intercambiador Sur · 12 Metro Carbonera | Calles, pasarelas y túneles superpuestos. Recursos médicos en el hospital y equipamiento común en comercios y viviendas. Varias salidas de metro evitan una única trampa de acceso. |
| Meseta oriental | 13 Aeródromo Umbral · 14 Base Cuña · 15 Búnker del Pliegue · 16 Gasolinera Tridente · 17 Cantera Lente · 18 Campamento Escombro | Pista abierta con refugios laterales, cantera en terrazas y carretera de servicio. El túnel de mantenimiento conecta dos cotas. |
| Caldera norte | 19 Cumbre Pizarra · 20 Lago del Ojo · 21 Presa del Cuervo · 22 Central del Aliviadero · 23 Bosque del Viaducto · 24 Repetidor de Niebla | La cumbre domina el lago. El aliviadero alimenta un río, una cascada y el humedal del centro; un puente alto y un paso bajo ofrecen rotaciones distintas. |
| Centro y ribera | 25 IRON DISTRICT · 26 Pueblo del Azud · 27 Granjas de Ceniza · 28 Pantano de la Sonda · 29 Laboratorio Nivel Cero · 30 Instalación Espejo | Los caminos de granja conectan el distrito con la caldera. El humedal separa la carretera de la vía de carga. El laboratorio y la instalación se señalizan mediante indicios físicos. |

La primera ampliación planteada conecta IRON DISTRICT, Pueblo del Azud, Granjas de Ceniza y el borde del Pantano. Un manifiesto versionado en metros deberá describir huellas, navegación, zona, loot y colisiones por región. Las celdas visuales podrían cargarse en un anillo alrededor del cliente, conservando el servidor la simulación y las colisiones de la región activa. La ampliación hasta el objetivo de 8 km exige mediciones de población, distancia de rotación, memoria y servidor. Este mapa de producción aún no es jugable.
