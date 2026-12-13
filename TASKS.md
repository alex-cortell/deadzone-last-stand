# Tareas pendientes prioritarias

## P0 — seguridad y estabilidad

- Mantener el servidor en loopback hasta contar con validación y revisión de seguridad adecuadas para conexiones externas.
- Resolver errores de ejecución y regresiones antes de ampliar el alcance.

## P1 — ciclo principal

- Validar manualmente controles, sensación de aceleración, combate, legibilidad y experiencia de juego en ventana.
- Desarrollar autenticación, salas privadas reales y protección contra abuso antes de permitir conexiones externas; verificar conexiones entre dispositivos tras autorización y revisión de seguridad.
- Validar partidas completas y carga sostenida con hasta 16 clientes, espectador, reconexión, latencia, pérdida de paquetes y límites de capacidad; añadir predicción, interpolación temporal y reconciliación. El arranque y la desconexión de 4, 8 y 16 clientes automatizados ya se probaron en loopback.
- Completar la isla de espera, secuencia cinematográfica del despliegue, cofres y botín dinámico, inventario y clasificación, y ajustar la duración de la partida. El flujo DROPSHIP-09 ya funciona; hay once clases de contenedor, seis rarezas e inventario autoritativo inicial, con accesorios aún sin equipar. Ampliar la navegación, percepción y decisiones de los bots de red.
- Validar con jugadores la presentación de fin de partida, la legibilidad en distintas resoluciones, la experiencia de espectador y el ritmo de revancha. XP/SCRAP e historial persisten en SQLite local. Quedan pendientes las cuentas transferibles, el backend de producción y las recompensas cosméticas de resultados.
- Sustituir el mapa preliminar por arquitectura y elementos industriales creíbles, manteniendo rutas y colisiones probadas. Ampliar BLACKOUT con recompensas, audio, iluminación y otros sectores.
- Desarrollar personajes, animaciones, feedback y seis armas diferenciadas; el arte actual sigue siendo provisional.
- Evaluar auditivamente disparo y recarga, añadir audio de red y controles de volumen, y completar la mezcla y los sonidos ambientales y tácticos.

## P2 — calidad y accesibilidad

- Añadir configuración, controles reasignables, mando, inglés y accesibilidad.
- Separar responsabilidades cliente/servidor, revisar el protocolo y convertir las reglas provisionales en datos de diseño verificables.
- Diseñar pruebas de rendimiento con hardware y metodología registrados.
- Completar la investigación de referencias que figuran como pendientes en RESEARCH.md.

## P3 — servicios y comercialización

- Investigar costes reales de servidores, distribución, impuestos, devoluciones y adquisición; facturación no equivale a beneficio.
- Añadir infraestructura, CI, exportaciones e integración Steam solo cuando estén justificadas y verificadas.
