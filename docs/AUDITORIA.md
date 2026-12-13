# Auditoría inicial de DEADZONE: LAST STAND

7 de diciembre de 2026. La evaluación inicial cruza escenas, scripts, recursos, inventario de licencias, capturas guardadas y arneses de prueba. Los resultados históricos y las ejecuciones nuevas se registran en [TESTING.md](../TESTING.md). La cobertura es técnica y parcial. Faltan una revisión individual de todos los recursos, escucha crítica, QA de dispositivos y sesiones con jugadores.

El inventario técnico cruzó 60 archivos de código, escenas y recursos declarativos. Se comprobó la presencia de las dependencias de tres glTF y de los 21 mapas de los siete materiales PBR. Las capturas revisadas incluyen THE BASTION, BLACKOUT y el ensamblaje 2.5D. El lobby deja ver la silueta y el arma, pero el operador y el hangar siguen hechos con geometría de desarrollo. En la fábrica, muros y suelo se distinguen, con interiores aún poco poblados.

| Sistema | Estado | Evidencia y límite |
| --- | --- | --- |
| Entrenamiento | Funcional pero mejorable | Escenario independiente, controles, tres bots, resultados y prueba propia. |
| Sala y autoridad | Funcional pero mejorable | ENet local y geometría compartida. El servidor resuelve daño, loot, zona y resultados. |
| Despliegue, combate y revancha | Funcional pero mejorable | Hay paracaídas manual y automático y dos armas. El flujo integral usa clientes automatizados. |
| Contenedores e inventario | Parcial | Once tipos, seis rarezas, drops, consumibles y operaciones de ranuras. Accesorios sin instalación. |
| BLACKOUT y bots | Parcial | Evento de fábrica con puerta y generador. Bots con rutas y percepción básicas. |
| Perfiles, economía y cosméticos | Parcial | SQLite local, diario de recompensas, tienda SCRAP y equipamiento. Cuenta ligada al equipo y al servidor. |
| THE BASTION, HUD y resultado | Provisional | Menú funcional, elementos 3D procedurales y presentación de resultados del servidor. Se corrigieron controles de tienda que se creaban fuera del árbol de escena. |
| IRON DISTRICT, cámara y materiales | Provisional | Distrito jugable con vista 2.5D y una escena de referencia separada. Hay modelos y texturas PBR importados. La captura de referencia muestra grandes superficies vacías, siluetas pequeñas y coberturas repetidas. |
| Audio y ajustes | Provisional | Sonidos de entrenamiento, señales sintetizadas y controles de audio iniciales en el menú. Escucha crítica y alcance de ajustes pendientes. |
| SECTOR ZERO, contratos y servicios sociales | Inexistente en el ciclo actual | La sala juega en IRON DISTRICT. Quedan por implementar contratos, amigos, clasificación global y matchmaking. |
| Verificación LAN e Internet | Bloqueada | El ejecutable de servidor solo permite loopback. Hace falta autorización, revisión y equipos de prueba. |
| Publicación y builds comerciales | Bloqueada | Sin candidato instalable validado ni integración Steamworks probada. El titular controla alta, pagos y publicación. |

## Treinta problemas por impacto

1. **Bloqueado** · Falta una partida verificable entre dispositivos y por Internet.
2. **Parcial** · La identidad local y el transporte sin cifrar impiden usar perfiles como cuentas comerciales.
3. **Defectuoso, corregido** · La opción de enlace admitía LAN pese al alcance exigido de loopback.
4. **Defectuoso, corregido** · Una conexión pendiente podía ocupar la plaza de anfitrión o impedir el inicio.
5. **Inexistente** · Reconexión con continuidad de participante tras una interrupción.
6. **Parcial** · Falta limitar la información visible por jugador. El snapshot divulga posiciones a todos los participantes.
7. **Parcial** · Faltan pruebas representativas bajo pérdida, jitter, latencia y carga sostenida.
8. **Parcial** · Faltan predicción y reconciliación verificadas con latencia.
9. **Pendiente de validación** · Sin sesiones humanas para calibrar diversión, duración, combate y claridad de BLACKOUT.
10. **Parcial** · El diseño de colas, salas privadas y población mínima aún carece de implementación online.
11. **Parcial** · El BLACKOUT actual modifica un único sector y ofrece pocas decisiones.
12. **Inexistente** · Tutorial interactivo que conecte entrenamiento, despliegue, inventario, zona y BLACKOUT.
13. **Provisional** · La vista 2.5D ya existe en la sala y necesita una integración visual coherente en todo el distrito.
14. **Provisional** · Siluetas de operador y animaciones sin producción esquelética final.
15. **Provisional** · Coberturas e interiores requieren geometría, recorrido y legibilidad revisados.
16. **Parcial** · Bots sin dominio completo del inventario y los objetivos tácticos.
17. **Parcial** · Arsenal de dos armas, con accesorios todavía sin efectos equipables.
18. **Provisional** · Audio ambiental, posicional y mezcla de combate insuficientes.
19. **Parcial** · Contenedores en distribución fija y falta de variación del botín entre ubicaciones de partida.
20. **Parcial** · La cámara, accesibilidad, mando y controles reasignables requieren validación y cobertura.
21. **Inexistente** · Localización inglesa completa y revisada.
22. **Parcial** · Espectador y resultados necesitan validación humana y mejor presentación.
23. **Provisional** · Cosméticos y previsualizaciones utilizan modelos y materiales de desarrollo.
24. **Parcial** · Recuperación operativa de cuentas y datos tras pérdida del almacenamiento primario.
25. **Inexistente** · Contratos integrados en la partida y reflejados en resultados.
26. **Inexistente** · Isla SECTOR ZERO con puntos de interés probados y escala flexible.
27. **Bloqueado** · Builds limpias y ejecutables verificados por plataforma.
28. **Inexistente** · Integración Steamworks comprobada con identidad real y depots del título.
29. **Pendiente de validación** · Coincidencia pública del nombre en itch.io y derechos del conjunto de recursos definitivo.
30. **Pendiente de validación** · Costes operativos, precio, demanda inicial y materiales de lanzamiento basados en jugabilidad real.

El primer bloque modifica la admisión y el relevo de anfitrión, restringe el servidor a loopback, corrige el inicio de la cámara sin conexión y recupera las acciones visibles de tienda y taquilla. [Preparación para Steam](../STEAM_RELEASE.md)
