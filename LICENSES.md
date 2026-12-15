# Licencias

Godot Engine está disponible bajo MIT, permite uso comercial y exige conservar el aviso de copyright y licencia al distribuir el motor. Consultar [licencia oficial](https://godotengine.org/license/) y [cumplimiento de licencias](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html); incluir también los avisos aplicables a sus componentes de terceros al distribuir.

**Godot SQLite v4.9**: Piet Bronders y Jeroen De Geeter. La extensión de perfiles locales se distribuye bajo MIT y conserva su aviso en [addons/godot-sqlite/LICENSE.md](addons/godot-sqlite/LICENSE.md). Los binarios de escritorio coinciden con el archivo local de distribución de v4.9. El descriptor local elimina plataformas móviles y web que no se incluyen en el proyecto. El lanzamiento indica que integra SQLite 3.51.0, cuyo código distribuible está dedicado al dominio público. [Godot SQLite v4.9](https://github.com/2shady4u/godot-sqlite/releases/tag/v4.9) · [SQLite](https://www.sqlite.org/copyright.html)

**Barlow Condensed Regular y Semibold**: The Barlow Project Authors, diseño de Jeremy Tribby; archivos sin modificar de [Google Fonts](https://github.com/google/fonts/tree/main/ofl/barlowcondensed), licencia SIL OFL 1.1 incluida en [assets/fonts/OFL.txt](assets/fonts/OFL.txt). La licencia permite incluir las fuentes en software comercial bajo sus condiciones; no pueden venderse por separado.

**Concrete Floor, mapa diffuse 1K**: eye-candy.xyz, distribuido por [Poly Haven](https://polyhaven.com/a/concrete_floor) bajo [CC0 1.0](https://polyhaven.com/license), apto para uso comercial. Archivo original sin modificar; se tiñe y escala durante el renderizado. El diseño de marcas del patio es contenido propio y no forma parte del recurso.

**Metal Plate, mapa diffuse 1K**: Rob Tuytel, [Poly Haven](https://polyhaven.com/a/metal_plate), CC0 1.0. Archivo original sin modificar; se tiñe y escala durante el renderizado.

**Gunfire SFX**: iamoneabe, [OpenGameArt](https://opengameart.org/content/random-gunfire-sfx), CC0 1.0. **Assault rifle reload**: SpringySpringo, [OpenGameArt](https://opengameart.org/content/gun-reload-sounds), CC0 1.0. Ambos archivos se usan sin modificar y permiten uso comercial; su volumen y posición se ajustan en el motor.

**Modelos y materiales 3D de Poly Haven**: [Modular Factory Facade](https://polyhaven.com/a/modular_factory_facade) de James Ray Cock, [Industrial Storage Cart](https://polyhaven.com/a/industrial_storage_cart) de Jule Bielitz y [Ammo Box](https://polyhaven.com/a/ammo_box) de DanKit, descargados como glTF con texturas 1K. La [licencia oficial de Poly Haven](https://polyhaven.com/license) aplica CC0 a sus modelos y texturas, también para uso comercial, sin obligación de atribución. Se mantienen los originales en `assets/polyhaven/`. La biblioteca PBR reutiliza sus mapas de albedo, normales y ARM para ladrillo, puertas, garaje, molduras, ventanas, carrito y caja de munición; los módulos de fachada conservan sus UV y usan vidrio separado. No se descargaron recursos nuevos para esta iteración.

Los gráficos geométricos son provisionales. La licencia del código y del contenido propio del proyecto no está definida; no se concede una licencia de distribución mediante este documento.


**Aplicación de recursos a la migración 3D.** THE BASTION incorpora las instancias ya licenciadas Industrial Storage Cart y Ammo Box. El campo 3D reutiliza Concrete Floor, los juegos PBR de ladrillo y metal y Gunfire SFX, con escala, color o volumen ajustados en escena. La malla procedural del paracaídas y el código de carga y cámara se crearon dentro del proyecto.

**Props de IRON DISTRICT (glTF, mapas PBR 1K).** Concrete Road Barrier 02, de Amal Kumar, se escala para vestir la huella de las coberturas del servidor. Power Box 01, de Rico Cilliers (modelo y texturas) y Yann Kervran (rig), se usa en el punto de interacción del generador. Se conservaron los archivos originales y se comprobaron las sumas del manifiesto del proveedor. Los tamaños, posición y testigo luminoso se definen en Godot. [Concrete Road Barrier 02, CC0](https://polyhaven.com/a/concrete_road_barrier_02) · [Power Box 01, CC0](https://polyhaven.com/a/power_box_01)

## Modelos y material incorporados al HUD de combate

| Recurso | Autor y licencia | Uso y adaptación |
| --- | --- | --- |
| [Zombie Apocalypse Kit](https://quaternius.com/packs/zombieapocalypsekit.html) | Quaternius, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | `Characters_Matt.gltf` y `Characters_Sam.gltf`: escala, giro, selección de objetos empuñados y bucles de animación nativos. `Rifle.gltf` y `Pistol.gltf`: escala y colocación para loot y Arsenal. `Vehicle_Pickup_Armored.gltf`: escala, orientación de escena y colisión simplificada compartida con el servidor. |
| [Ultimate Modular Women](https://quaternius.com/packs/ultimatemodularwomen.html) | Quaternius, CC0 1.0 | `Soldier.gltf`: escala de escena y animación de reposo nativa para el atuendo estándar del Bastion. |
| [Asphalt 01](https://polyhaven.com/a/asphalt_01) | Charlotte Baglioni (fotografía) y Dario Barresi (procesado), [CC0](https://polyhaven.com/license) | JPG 1K originales diffuse, normal OpenGL y ARM. Proyección triplanar para la vía principal de IRON DISTRICT. |

Los glTF y sus atlas proceden del [espejo de descarga fijado al commit db3df04](https://github.com/agentkaerf/FreeModels/tree/db3df04d1e4714298a09510b26fb6de6645138a2). Los archivos se cotejaron contra el tamaño y el hash Git del manifiesto del espejo. Se mantiene la atribución voluntaria al autor. Los JPEG se cotejaron con el manifiesto oficial de Poly Haven.

## Recursos de la revisión de animación e iluminación

- **Concrete Floor PBR 1K**, eye-candy.xyz. [Poly Haven](https://polyhaven.com/a/concrete_floor) · [CC0](https://polyhaven.com/license). Se descargaron diffuse, normal OpenGL y ARM. Se comprobó que el diffuse es idéntico al ya incluido y se reutiliza el archivo existente. Normal y ARM se conservan sin modificar y se aplican con proyección triplanar. SHA-256 normal `5a403c176361193b785198ab363d3dc3755773ca5b023f19e05874e50caea302`. SHA-256 ARM `626b3f6bf3e7ac4793b569af87fc7e15cd375a59ff121654a0a4b67d9907878f`.
- **Industrial Caged Sconce**, Ulan Cabanilla. [Poly Haven](https://polyhaven.com/a/industrial_caged_sconce) · CC0. glTF 1K, binario y cuatro mapas descargados y cotejados con tamaños y MD5 del manifiesto oficial. Se instancia la pieza doble `industrial_caged_sconce_c`, se añade el mapa de emisión y se ajusta su color e intensidad al estado BLACKOUT.
- **Clips activos**, Quaternius, CC0. En [Zombie Apocalypse Kit](https://quaternius.com/packs/zombieapocalypsekit.html) se usan `Idle_Gun`, `Walk_Gun`, `Run_Gun`, `Jump`, `Jump_Idle`, `Jump_Land`, `HitReact`, `Wave` y `Death` de Matt y Sam. En [Ultimate Modular Women](https://quaternius.com/packs/ultimatemodularwomen.html) se usan `Idle_Neutral`, `Idle` y `Wave` de Soldier. Son clips de los glTF importados en la entrega anterior. Los bucles y transiciones se ajustan en Godot. No se añadieron archivos de animación externos.

## Combate y entornos industriales

- [Portable Generator](https://polyhaven.com/a/portable_generator), James Ray Cock, [CC0](https://polyhaven.com/license). glTF 1K, binario y mapas originales, comprobados contra el tamaño y MD5 del manifiesto. Se ajustó posición y orientación junto al mando existente de BLACKOUT. Es un prop visual, con la interacción todavía asociada al punto autoritativo del generador.
- [Factory Wall](https://polyhaven.com/a/factory_wall), Rob Tuytel, CC0. Diffuse, normal OpenGL y ARM de 1K, verificados con el manifiesto. Se usan con proyección triplanar para el revestimiento de las construcciones fuera de la fábrica principal. Las colisiones se conservan.
- El operador compartido y sus animaciones mantienen la atribución previa a Quaternius. Los tres accesorios simplificados y los efectos del destello y partículas son de producción local. La variación de disparo reutiliza el WAV CC0 ya registrado y cambia su tono para la pistola.

## Recursos del despliegue y de la fábrica

| Archivo | Autor y origen | Licencia | Adaptación |
|---|---|---|---|
| `assets/quaternius/flight/Spaceship_FinnTheFrog.gltf` y `dropship_09_livery.png` | Quaternius, [Ultimate Space Kit](https://quaternius.com/packs/ultimatespacekit.html). Copia del glTF [fijada a un commit](https://github.com/agentkaerf/FreeModels/blob/db3df04d1e4714298a09510b26fb6de6645138a2/Ultimate%20Space%20Kit%20-%20March%202023/Vehicles/GLTF/Spaceship_FinnTheFrog.gltf), blob `2f7eb86fde0b6b7d642c69094b3a89fa2c05b957`. | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | glTF original. Atlas derivado en grafito y ocre, ajuste de material y orientación en Godot. |
| `assets/polyhaven/overhead_crane/` | Timothy3D, [Overhead Crane](https://polyhaven.com/a/overhead_crane), paquete glTF 1K y dependencias del [manifiesto](https://api.polyhaven.com/files/overhead_crane). | [Poly Haven CC0](https://polyhaven.com/license) | Archivos fuente sin modificar. Escala y colocación en la fábrica. El gancho queda por encima de la altura de paso del operador. |

## Vegetación y maquinaria del distrito

| Recurso | Autor y origen | Licencia y adaptación |
|---|---|---|
| [Grass Medium 01](https://polyhaven.com/a/grass_medium_01) | Rob Tuytel (fotografía) y Rico Cilliers (modelo), [manifiesto](https://api.polyhaven.com/files/grass_medium_01) | [CC0](https://polyhaven.com/license). glTF 1K, binario, mapas y alfa originales; se combinaron diffuse y alfa en un PNG derivado para transparencia. Se instancian dos variedades con escala y rotación. |
| [Shrub 02](https://polyhaven.com/a/shrub_02) | Rico Cilliers, [manifiesto](https://api.polyhaven.com/files/shrub_02) | CC0. glTF 1K, binario, mapas y alfa originales; PNG derivado con alfa. Se instancia una variedad reducida junto a la vía. |
| [Overcast Industrial Courtyard HDRI](https://polyhaven.com/a/overcast_industrial_courtyard) | Grzegorz Wronkowski, [manifiesto](https://api.polyhaven.com/files/overcast_industrial_courtyard) | [CC0](https://polyhaven.com/license). Panorama HDR 2K original; MD5 `32ac52fee80ab9ea9cb8d2e24251ce2b`. Ilumina cielo, luz ambiental y reflejos de IRON DISTRICT. |
| [Old Military Compressor](https://polyhaven.com/a/old_military_compressor) | Brian Speight, [manifiesto](https://api.polyhaven.com/files/old_military_compressor) | CC0. glTF 1K, binario y mapas originales; escala, giro y ajuste del origen en la fábrica. Es decorativo y no añade colisión. |
| [Barrel 03](https://polyhaven.com/a/barrel_03) | Serhii Khromov, [manifiesto](https://api.polyhaven.com/files/barrel_03) | CC0. glTF 1K, binario y mapas PBR originales; seis instancias de utilería en el área de carga, sin colisión. |
| [Modular Industrial Pipes 01](https://polyhaven.com/a/modular_industrial_pipes_01) | Jorge Camacho, [manifiesto](https://api.polyhaven.com/files/modular_industrial_pipes_01) | CC0. glTF 1K, binario y mapas PBR originales; tres conjuntos instanciados en el interior de la fábrica, sin colisión. |

Las descargas se cotejaron individualmente con tamaño y MD5 del manifiesto oficial; los PNG con alfa son derivados locales. Las imágenes de referencia aportadas por el usuario se emplearon únicamente para orientación visual y no se incorporaron al juego.

**Pantalla de despliegue**: gráficos y plano generados por el código propio del proyecto a partir de la geometría existente de IRON DISTRICT. Reutiliza el archivo Barlow Condensed Semibold sin modificar.

**Simulación de fragmentos y deformación de vela**. Las tres formas de fragmento, su material y el shader de deformación son contenido generado por el código propio del proyecto. Se mantienen los recursos y licencias previamente documentados para la barrera y el paracaídas.

**Herrajes de cofres**. El asa y el pestillo reutilizan dos mallas del modelo Ammo Box de Jule Bielitz, Poly Haven, CC0. Los originales se mantienen intactos y se cambian escala y ubicación en Godot. Las ondas posicionales de cierre y apertura se generan mediante código propio.

**Banda sonora y efectos de DEADZONE.** Dos pistas originales, `bastion_theme.wav` y `district_pulse.wav`, y doce efectos de despliegue, pasos, pistola, impactos, daño y resultado. Son recursos propios de DEADZONE, generados para esta actualización mediante síntesis de tonos, ruido filtrado y envolventes. No contienen muestras ni música de terceros. Los sonidos de fusil y recarga preexistentes conservan sus licencias indicadas arriba.

**Fondo de la sala multijugador.** `assets/ui/multiplayer_lobby.jpg` es una imagen original generada con OpenAI ImageGen para DEADZONE. Representa un depósito industrial ficticio. Se convirtió a JPEG para integrarla en el juego.
