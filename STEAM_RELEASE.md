# Preparación de DEADZONE: LAST STAND para Steam

Documentación pública de Valve consultada el 7 de diciembre de 2026. **Estado del juego: desarrollo temprano.** La sala experimental opera en loopback. Se generaron builds locales para macOS, Windows x64 y Linux x64. Se verificó el arranque en macOS fuera del editor. Quedan por validar Windows, Linux, el juego entre dispositivos, la experiencia humana y los derechos de distribución del conjunto final.

## Acciones del titular

1. Decide quién será la parte contratante y confirma con asesoría la capacidad legal, fiscalidad y territorios de distribución. Inicia sesión en Steamworks, acepta los acuerdos como titular o representante autorizado y presenta la verificación de identidad, datos fiscales y una cuenta bancaria cuyo titular coincida con el nombre legal. Valve estima 15–30 días para el proceso de información bancaria, fiscal e identidad en Steam Direct. [Steam Direct](https://partner.steamgames.com/steamdirect) · [Alta en Steamworks](https://partner.steamgames.com/doc/gettingstarted/onboarding)
2. Autoriza y paga, desde una cuenta con los permisos requeridos, la tarifa de Steam Direct de USD 100 por producto, más impuestos aplicables. La tarifa puede recuperarse a partir de USD 1.000 de ingresos brutos ajustados elegibles. La ficha de Steam Direct consultada indica 21 días desde el pago para los primeros títulos y al menos dos semanas de visibilidad pública de «Próximamente». Confirma los hitos que muestre Steamworks para tu aplicación antes de anunciar una fecha. [Tarifa](https://partner.steamgames.com/doc/gettingstarted/appfee) · [Steam Direct](https://partner.steamgames.com/steamdirect)
3. Verifica los derechos del nombre, código y recursos, así como las restricciones por territorio. Aprueba el precio, los territorios y las respuestas del Content Survey. El formulario incluye contenido sensible y el uso de IA pregenerada o generada en directo. Declara lo que corresponda a los materiales y funciones efectivamente distribuidos. [Content Survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey) · [Normas de distribución](https://partner.steamgames.com/steamdirect)
4. Aprueba la ficha y build que se enviarán a Valve. La ficha y el ejecutable tienen listas de revisión propias. Valve recomienda enviar la ficha al menos siete días hábiles antes de la fecha en que deba estar visible. Una vez aprobada la revisión y cumplidos los hitos, el titular controla la publicación. [Revisión](https://partner.steamgames.com/doc/store/review_process) · [Publicación](https://partner.steamgames.com/doc/store/releasing)

## Preparación local

| Entregable | Condición de aceptación |
| --- | --- |
| Build reproducible | Exportación de Godot para cada plataforma anunciada, con sus dependencias. Instalación limpia y partida completa en cada una. Los requisitos mínimos se miden en hardware real. |
| SteamPipe | Manifiestos con los IDs reales al obtenerlos, depots por plataforma, launch options, una rama privada de QA y procedimiento de volver a una build conocida. La carga y los cambios de rama requieren autorización. |
| Ficha ES/EN | Descripciones fieles a la versión candidata, etiquetas, soporte y requisitos verificados. El idioma de la ficha y los idiomas que ofrece el juego se declaran de forma independiente. |
| Medios | Capturas de jugabilidad, cápsulas y biblioteca con las especificaciones vigentes, y al menos un tráiler de jugabilidad real. |
| Operación y QA | Identidad, visibilidad, reconexión, estabilidad, revisión de seguridad, accesibilidad y sesiones humanas. Registro de licencias y procedencia listo para revisión. |

Fuentes para preparar materiales y builds. [Recursos gráficos](https://partner.steamgames.com/doc/store/assets) · [SteamPipe](https://partner.steamgames.com/doc/sdk/uploading) · [Lista de revisión](https://partner.steamgames.com/doc/store/review_process)

## Integración y Playtest

La ficha de GodotSteam GDExtension consultada indica licencia MIT, Windows/Linux/macOS y una versión mínima de Godot 4.4.1. La versión mostrada, v4.22.1, figura como inestable. El proveedor indica usar plantillas de exportación estándar con la GDExtension. Queda por probar el binario exacto con Godot 4.7.2 y revisar por separado los términos del SDK de Valve. La identidad y autenticación requieren una aplicación y credenciales autorizadas. Inicialización, invitados, Overlay, estadísticas, Cloud y Steam Deck siguen pendientes de integración y verificación. [Godot Asset Store](https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/)

Tras comprobar partidas privadas con personas y una build instalable, usar sesiones acotadas con encuesta voluntaria. Medir tiempos de entrada y primer combate, claridad del despliegue y BLACKOUT, incidencias, intención de volver y motivo de abandono. Steam Playtest usa un App ID asociado y permite gestionar y cerrar el acceso. Su creación y activación quedan a cargo del titular. [Steam Playtest](https://partner.steamgames.com/doc/features/playtest)

## Nombre de trabajo

Una búsqueda preliminar encontró la página pública «DEADZONE : LAST STAND» en itch.io. El nombre difiere solo en el espaciado. También aparece «Deadzone Last Stand» en otra ficha de la plataforma. Estas coincidencias de mercado requieren revisar titulares, signos similares, productos y territorios mediante registros oficiales y asesoría antes de cerrar el nombre comercial. [Ficha de Darien_dz](https://darien-dz.itch.io/deadzone) · [Ficha de Taha Pek](https://tahapek5454.itch.io/deadzone-last-stand/purchase) · [EUIPO](https://www.euipo.europa.eu/en/trade-marks/before-applying/availability)

## Borrador de ficha ES/EN para revisión interna

**Descripción corta ES.** Despliega desde el DROPSHIP-09 sobre un distrito industrial. Registra contenedores, consigue equipo y cruza la fábrica antes de que el próximo apagón te cambie la ruta.

**Descripción larga ES.** Elige cuándo saltar y abre el paracaídas para decidir dónde tocar tierra. Busca botín entre la fábrica, los almacenes y la subestación. Mientras el perímetro se cierra, BLACKOUT corta la luz en la fábrica y puede cerrar un acceso. Puedes desviarte por otra entrada o arriesgarte a llegar al generador. Completa la ronda para ver tu posición y el SCRAP ganado con tu perfil local.

**Short description EN.** Deploy from DROPSHIP-09 into an industrial district. Scavenge for gear and make it through the factory before the next blackout changes your route.

**Long description EN.** Choose when to jump and steer your parachute toward the factory, warehouse or substation. Search containers for weapons and supplies while the perimeter closes in. When BLACKOUT cuts power and seals a factory entrance, find another way through or make for the generator. Finish the round to see your placement and the SCRAP earned by your local profile.

En la versión de desarrollo, las partidas de red requieren servidor local. Los bots se identifican en juego. Propuestas de etiquetas para revisar con el candidato: Acción, Battle Royale y Shooter cenital. Requisitos de hardware, plataformas, idiomas disponibles, entrada con mando y accesibilidad quedan por verificar. La redacción en inglés es un borrador de ficha. 

## Guion de captura para un tráiler de 75 segundos

| Tiempo | Material a capturar |
| --- | --- |
| 0–7 s | BLACKOUT desde una ruta de fábrica. Mostrar la entrada que cambia de estado y el desvío de un operador. |
| 7–17 s | Vista del distrito desde DROPSHIP-09, salto voluntario y apertura manual del paracaídas. |
| 17–28 s | Aterrizaje, exploración de un interior, apertura de contenedor y recogida de equipo. |
| 28–43 s | Combate en dos distancias, recarga tras cobertura y reducción visible de la zona. Mantener el HUD cuando ayude a entender la acción. |
| 43–57 s | Jugada con generador durante BLACKOUT y salida alternativa. Registrar audio de la build candidata. |
| 57–65 s | Duelo final y pantalla «LA ÚLTIMA SEÑAL ES TUYA.». |
| 65–70 s | Cambio de atuendo en taquilla y el mismo operador equipado en partida. |
| 70–75 s | Nombre verificado y llamada a añadir a la lista de deseados una vez autorizada y visible la ficha. |

SECTOR ZERO y los vehículos conducibles quedan fuera de este guion para la build actual. Antes de producir un tráiler público, revisar cada plano frente a la misma versión que se entregará a los jugadores. [Revisión de tráiler y ficha](https://partner.steamgames.com/doc/store/review_process)

## Textos internos para revisión jurídica

**Privacidad de una prueba privada.** «Usamos un identificador de perfil, un alias, estadísticas y resultados de partida y el historial de SCRAP y cosméticos para conservar tu progreso y diagnosticar incidencias. La build local guarda la credencial en el equipo del jugador y su hash, junto con el perfil, en la base de datos del servidor de pruebas. Si decides enviarnos comentarios, registra únicamente los datos necesarios para describir la incidencia». Antes de distribuir, completar responsable y contacto, base jurídica, retención y copias, destinatarios, transferencias, procedimiento para ejercer derechos y autoridad de control. Revisar de nuevo el texto al introducir Steam, telemetría o servidores externos. [Derechos de protección de datos, AEPD](https://www.aepd.es/derechos-y-deberes/conoce-tus-derechos)

**Condiciones de la prueba privada.** «El acceso se concede para participar en la prueba de DEADZONE y enviar comentarios voluntarios. Puede haber reinicios de progreso entre versiones. SCRAP solo sirve para desbloqueos dentro del juego y no se canjea por dinero». Completar con titular, alcance de la licencia de uso, derechos de consumidores, responsabilidad y condiciones del canal de distribución aplicable.

**Comunidad.** «Respeta a otras personas. Se prohíben el acoso, la suplantación, el fraude, la difusión de información privada y las trampas. Usa el canal de denuncias indicado para la sesión». Antes de abrirlo, designar moderación, contacto de incidencias y revisión de decisiones.

**Créditos.** Conservar en la build y su documentación las atribuciones y avisos aplicables. Identificar versiones, autores, procedencia, modificaciones y uso de cada recurso del candidato. Completar nombres y funciones del equipo al cerrar créditos. [Inventario local](LICENSES.md)

### Candidatos de nombre para revisar

**Aftergrid: Iron Protocol** resalta la red eléctrica y **Foundry Relay** vincula industria y comunicaciones. La búsqueda preliminar de ambas expresiones en relación con Steam e itch.io sirve para orientar candidatos. La disponibilidad exige revisar términos similares, territorios y registros oficiales. El título de trabajo en la build sigue siendo DEADZONE: LAST STAND. [Búsqueda de disponibilidad, EUIPO](https://www.euipo.europa.eu/en/trade-marks/before-applying/availability)

La siguiente grabación comercial debe proceder de la partida real en tercera persona e indicar el alcance de la versión disponible. Siguen pendientes un identificador de aplicación autorizado, la prueba de autenticación con Steam y la revisión de la build por plataforma. [Revisión de Valve](https://partner.steamgames.com/doc/store/review_process) · [GodotSteam](https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/)
