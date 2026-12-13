# Dirección artística

## Identidad de trabajo

Sector Zero es una infraestructura civil de comunicaciones y logística reconvertida para emergencias; la organización ficticia **Dirección de Contención Sectorial** utiliza etiquetas técnicas, números de zona y señalización de riesgo. No es todavía una identidad definitiva aprobada por jugadores.

- Paleta: carbón `#171f1d`, superficie `#252e2b`, metal `#4a5650`, marfil `#e5e8d9` y ámbar `#d7a977` reservado para foco/alerta. No depender solo del color.
- Tipografía: Barlow Condensed Semibold para títulos y acciones, Regular para información provisional; la jerarquía, escalado y legibilidad deben validarse a distintas distancias y resoluciones. La marca actual no es un logotipo final.
- Composición: información esencial en bordes, zonas de combate despejadas. El menú actual sigue siendo abstracto y requiere escenario e identidad específicos.
- Personajes: casco, armas, mochila y extremidades visibles; priorizar siluetas y contraste sin revelar facciones únicamente mediante color. El dibujo y el ciclo de paso son provisionales.
- Escenario: hormigón, señalización, metal y vegetación funcional; diseñar rutas, coberturas y líneas de visión antes de decorar. Las geometrías existentes no son arte final.
- Luz y efectos: iluminación ambiental moderada; señales de disparo breves y legibles. Incorporar controles de movimiento y flashes antes de añadir efectos intensos.
- Iconografía y animación: símbolos consistentes, estados distinguibles sin depender del color; evitar acciones o movimientos que oculten daño o apuntado. Sistema definitivo pendiente.

Faltan biblioteca de materiales, arte de escenarios y personajes, audio completo y pruebas con jugadores. Recursos externos deben tener procedencia y licencia verificadas.

## Patio industrial inicial

El campo de entrenamiento usa hormigón fotográfico teñido y un trazado propio de carriles, plataformas de carga y drenajes. Son marcas de suelo, no edificios ni nuevas colisiones. La revisión de capturas muestra una superficie más reconocible, pero las coberturas rectangulares y la escala de los operadores siguen siendo provisionales.

La sala de red usa ahora otro mapa, con cuatro espacios abiertos al jugador y colisiones propias. Las capturas muestran que siguen pareciendo planos rectangulares vacíos; faltan arquitectura, maquinaria, vehículos, vegetación, iluminación y personajes finales. BLACKOUT oscurece provisionalmente la fábrica e identifica una puerta y el generador; no es una iluminación cinematográfica.

El cielo y la luz ambiental de IRON DISTRICT usan ahora el HDRI industrial nublado de Poly Haven, con licencia CC0 verificada. Esto da una referencia de iluminación y reflejos más coherente que el color ambiental plano anterior; no sustituye el modelado del perímetro, los acabados de suelo ni el arte final de los edificios.

## Referencia 2.5D — ensamblaje modular inicial

La escena conserva simulación y colisiones 2D, representa posiciones en XZ y usa una cámara ortográfica inclinada para seguir al jugador y anticipar ligeramente su orientación. El viewport táctico separa sus mundos 2D/3D del HUD. La biblioteca [world_material_library.gd](scripts/world_material_library.gd) construye siete materiales reutilizables con albedo, normal y mapa ARM; asigna AO desde R, rugosidad desde G y metalicidad desde B, con mipmaps y filtrado anisotrópico. La fábrica ensambla módulos de muro, ventana, vidrio y cornisa del modelo `Modular Factory Facade` de Poly Haven, y también se instancian `Industrial Storage Cart` y `Ammo Box`. La licencia CC0 de estos recursos está verificada.

La captura real a 1280×720, [deadzone-25d-reference.png](docs/capturas/deadzone-25d-reference.png), ya no muestra el corte vertical ni el margen sin suelo de la iteración anterior. Comprueba renderizado, composición, vidrio y materiales, no calidad comercial. El suelo de hormigón solo tiene mapa diffuse y un normal procedural: todavía necesita un conjunto PBR completo. No hay mezcla natural de biomas, mapa de 4×4 km ni los 25 puntos de interés; la isla no se ha ampliado para no fingir una escala de juego que la simulación actual no tiene. Operadores, vehículos, parte de la utilería y el resto de edificios aún son procedurales; faltan un operador humanoide riggeado, animaciones esqueléticas completas y evaluación artística independiente.

## THE BASTION — lobby 3D provisional

El menú muestra una escena 3D en tiempo real separada del HUD: hangar, DROPSHIP-09, contenedores, consolas, equipo, luces con sombras, humo y un operador procedural con casco, máscara, mochila, arma y animación de espera. Las secciones desplazan la cámara; taquilla y arsenal actualizan la previsualización local del operador. La captura comprobada está en [docs/capturas/the-bastion-lobby.png](docs/capturas/the-bastion-lobby.png).

La escena y el operador se construyen con primitivas de Godot, no con modelos humanoides articulados ni animaciones de calidad final; el estilo aún es geométrico y no cumple la meta de fidelidad comercial. Las variaciones de atuendo son previsualizaciones, no desbloqueos. No se incorporaron modelos nuevos de terceros. Tienda, clasificación global y amigos se señalan como pendientes; no hay servicios online ni matchmaking. La captura demuestra renderizado y composición, no calidad de producción, rendimiento en todas las GPU ni evaluación con jugadores.


## Dirección 3D — diciembre de 2026

THE BASTION sitúa al operador completo en el eje central, con el DROPSHIP-09 al fondo y los controles principales en el borde superior. El equipo y los paneles de estado mantienen la composición durante la navegación. Carro y caja de Poly Haven reutilizan modelos y materiales PBR ya registrados. La siguiente revisión del operador requiere una malla vestida, rig y animaciones de producción. La silueta actual del operador y del DROPSHIP sigue usando geometría procedural provisional.

La fábrica de referencia permite comprobar ángulos de cámara, texturas a escala humana y legibilidad de cobertura. El ladrillo usa proyección tridimensional a escala de mundo y las piezas metálicas reutilizan el juego PBR existente. El campo es un entorno de prueba acotado y su arte sigue en desarrollo.

## Revisión de modelos importados

Soldier utiliza proporciones humanas, chaleco y botas en THE BASTION. Matt y Sam tienen rig y agarres nativos para la partida, pero sus proporciones estilizadas y sus atlas saturados se alejan del objetivo semirrealista. El rifle, la pistola y la camioneta comparten esa estética provisional. La calzada PBR, el generador y las barreras de Poly Haven aportan una referencia de superficie para unificar las siguientes piezas. Las capturas verifican escala percibida, legibilidad del HUD y funcionamiento del material en el renderer. Quedan por validar el apoyo de pies y las manos durante todas las poses, además de reemplazar la geometría provisional restante.

## Animación e iluminación

La locomoción y los gestos del corte de animación se apoyan en clips esqueléticos del kit original. Las capas de recarga y cambio de arma inclinan el equipo y conservan la respuesta de los controles. Quedan pendientes clips de manos y cargadores, IK de apoyo y agarre, movimiento lateral y validación de clipping por pose. El aplique industrial y el suelo PBR ofrecen una referencia de luz y escala para el resto de IRON DISTRICT. El balanceo de la campana de paracaídas es visual y conserva sus anclajes geométricos. Las manos aún no siguen las cuerdas de forma individual.

La caída libre y el descenso mezclan poses esqueléticas procedurales distintas sobre el clip existente; la campana se expande durante 1,15 segundos. La sombra de contacto se proyecta al suelo en vez de acompañar al personaje en el aire. Las capturas muestran diferencias de silueta, no una animación de paracaidismo final ni validación de realismo.
