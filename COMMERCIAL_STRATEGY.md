# Estrategia comercial inicial

El objetivo de superar 40.000 USD de facturación no es una previsión. Se investigan premium asequible y gratuito con cosméticos; aún no hay datos para elegir. El riesgo principal es no reunir jugadores suficientes para un battle royale: validar primero diversión del núcleo, pruebas privadas y tamaño mínimo de partida; identificar siempre los bots. No implementar monetización antes de esas pruebas.

Escenario aritmético, no pronóstico: a 14,99 USD por copia, sin impuestos, descuentos, precios regionales ni devoluciones, 2.669 ventas generarían 40.008,31 USD brutos. No es beneficio: faltan comisiones, devoluciones, impuestos, infraestructura, desarrollo y adquisición. Deben medirse por región y canal antes de fijar precio.

Según [Steam Direct](https://partner.steamgames.com/steamdirect/?l=english), la tarifa es de 100 USD por producto, recuperable bajo sus condiciones cuando se alcanzan 1.000 USD de ingresos brutos ajustados. [Next Fest](https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest) exige una demo de un juego aún no publicado y tiene reglas y plazos propios. Ninguna publicación, compra o contratación se ha realizado.

## Posicionamiento y sensibilidad

La ficha de Pixile presenta Super Animal Royale como gratuito y vende contenido adicional, incluidos paquetes y banda sonora. La ficha de SYNTHETIK 2 muestra un modelo premium en acceso anticipado y un precio base de 19,99 USD en la versión consultada. Son ejemplos de presentación y financiación. Sus fichas no publican márgenes, conversiones ni coste de operar servidores. [Super Animal Royale](https://store.steampowered.com/app/843380/Super_Animal_Royale/) · [SYNTHETIK 2](https://store.steampowered.com/app/1471410/SYNTHETIK_2/)

| Escenario | Compras | Precio medio USD | Devoluciones | Coste USD | Bruto USD | Resultado antes de impuesto sobre beneficio USD | Compras para USD 40.000 brutos | Compras para cubrir costes | Compras para USD 10.000 de resultado |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Pesimista | 500 | 8 | 12 % | 6.000 | 4.000 | -3.536 | 5.000 | 1.218 | 3.247 |
| Conservador | 1.800 | 10 | 8 % | 8.000 | 18.000 | 3.592 | 4.000 | 1.243 | 2.796 |
| Intermedio | 3.500 | 12 | 6 % | 12.000 | 42.000 | 15.636 | 3.334 | 1.520 | 2.787 |
| Optimista | 7.000 | 14 | 4 % | 18.000 | 98.000 | 47.856 | 2.858 | 1.914 | 2.977 |

Cada fila es una simulación sin probabilidad asignada. El precio medio incorpora descuentos y precios regionales como hipótesis y excluye impuestos indirectos. El bruto multiplica compras iniciadas por precio medio. Del bruto se descuentan devoluciones y una comisión hipotética del 30 % sobre ventas retenidas. El coste agregado representa desarrollo, servidores, licencias, captación y mantenimiento como presupuesto de escenario, sin cotizaciones ni validación de capacidad. No se incluyen retenciones ni conversión de divisas. En el modelo gratuito se requieren datos de conversión a compra y gasto por comprador. Para una edición de apoyo o banda sonora interesa medir adhesión sobre ventas del juego base. El acceso anticipado añade obligaciones de soporte y exposición de un producto en desarrollo y debe juzgarse por el estado real de la build.

## Población y capacidad inicial

La primera validación humana se concentra en una modalidad de IRON DISTRICT y sesiones con horario. Con poca población, el entrenamiento y el llenado con bots identificados permiten jugar. Abrir una región adicional requiere observar latencia y tiempo de espera. Aumentar tamaño o superficie activa requiere que el ritmo de encuentros se sostenga.

Para presupuestar sin convertir el arnés de loopback en un benchmark de hosting, se simulan salas de 16 plazas con un promedio de 11,2 jugadores humanos por sala, una sola sala por instancia y un 25 % de instancias de margen redondeado al alza. Se aplica una tarifa hipotética de USD 10 por instancia-mes. La hipótesis de una sala por instancia evita asumir capacidad de consolidación y aún requiere medir si una instancia de esa tarifa sostiene una sala. La cifra supone instancias activas durante todo el mes y omite ancho de banda, coordinación, almacenamiento, base de datos, observabilidad, réplicas regionales, impuestos y guardias.

| Jugadores simultáneos | Salas activas | Instancias con margen | Cómputo hipotético USD/mes |
| ---: | ---: | ---: | ---: |
| 10 | 1 | 2 | 20 |
| 50 | 5 | 7 | 70 |
| 100 | 9 | 12 | 120 |
| 500 | 45 | 57 | 570 |
| 1.000 | 90 | 113 | 1.130 |

Las salas activas se calculan redondeando hacia arriba jugadores / 11,2. Para revisar el presupuesto hacen falta horas por región, datos de capacidad a velocidad normal, tráfico real en la interfaz, latencia bajo carga y costes de los servicios elegidos. El escalado deberá conservar salas vivas hasta terminar, desplegar nuevas versiones primero en una rama de pruebas y permitir retomar la última versión operativa. Para los perfiles, medir recuperación desde una copia en una instancia limpia y comprobar conciliación de recompensas pendientes.

## Validación de interés

1. Producir un clip corto con una decisión real de BLACKOUT y un kit de prensa con capturas, descripción de la build y contacto del titular. El mismo material se puede adaptar a TikTok y YouTube.
2. Organizar sesiones con grupos pequeños y creadores que jueguen al género. Antes de invitar en público, comprobar que el horario reúne suficientes participantes y que se puede seguir jugando con bots. Usar Twitch para sesiones en vivo y comunidades afines de Discord o Reddit según sus reglas.
3. Medir registros y participación voluntaria en Playtest, intención de volver, listas de deseados tras publicar la ficha y motivos de abandono. Separar tráfico orgánico, creadores y canales pagados si se llega a probar publicidad.
4. Presupuesto de arranque hipotético de USD 0 en medios pagados mientras se valida el juego. Cualquier gasto posterior requiere alcance y autorización, con activos y mensajes ajustados a la build.
