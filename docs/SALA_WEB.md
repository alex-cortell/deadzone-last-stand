# Sala web de DEADZONE

Los jugadores abren el mismo enlace HTTPS en un navegador de escritorio con WebGL 2 y pulsan **JUGAR**. El primer jugador autenticado es el anfitrión. El panel izquierdo muestra **JUGADORES CONECTADOS** y distingue al anfitrión. Cuando aparezcan todos, el anfitrión pulsa **INICIAR PARTIDA**. Si está solo, puede pulsar **ACTIVAR BOTS** para habilitar el inicio. **Espacio** salta del transporte, **F** despliega el paracaídas y el clic en la partida captura el ratón. Después de una ronda, usad **Volver al menú** para salir o **Nueva operación** para repetir con el grupo existente.

**Compartir enlace** copia la invitación e incluye un campo para copiarla manualmente si el navegador bloquea el portapapeles. Si se agotan los reintentos automáticos, usa **Reintentar conexión** o **Volver a THE BASTION**. Si aparece «Este perfil ya tiene una sesión activa», vuelve al menú en la primera pestaña y reintenta en la segunda. Mueve el ratón dentro del juego para girar la cámara, durante el despliegue y el combate. Haz clic si quieres que el navegador capture el cursor.

El enlace incluye la invitación. Compártelo con quienes quieras invitar. El túnel temporal requiere que siga activo el Mac anfitrión. El primer arranque descarga aproximadamente 154 MiB entre recursos del juego y WebAssembly.

## Volver a alojar la sala

Desde la raíz del proyecto, con la plantilla oficial web sin hilos de Godot 4.7.2, Node.js y cloudflared disponibles en el ordenador anfitrión:

```sh
mkdir -p build/web-client build/web-room-state
godot --headless --path . --export-release "Web Local" "$PWD/build/web-client/index.html"
```

Ejecuta cada comando en su propia terminal desde la raíz:

```sh
godot --headless --path . -- --server --web-server \
  "--profile-db=$PWD/build/web-room-state/profiles.sqlite3" \
  "--pending-rewards-dir=$PWD/build/web-room-state/pending"
node scripts/web_room_gateway.cjs build/web-client
cloudflared tunnel --url http://127.0.0.1:19093 --protocol http2 --no-autoupdate
```

Comparte la URL HTTPS del túnel con la ruta que imprime `WEB_ROOM_PATH`, incluida la barra final. La ruta se genera de nuevo al reiniciar el gateway. Los perfiles de navegador se guardan por origen y la base del servidor se mantiene en el directorio especificado. Cloudflare Quick Tunnel es temporal y su URL puede cambiar al reiniciarse. [Quick Tunnels](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/)

## Redes restrictivas y diagnóstico

El navegador abre la sala por HTTPS y usa WSS en el mismo origen. En un dominio público HTTPS, el puerto habitual es TCP 443. La versión web no requiere UDP, VPN ni cambios de router en los equipos de los jugadores. Si la Wi‑Fi institucional filtra el dominio o WebSocket, utiliza un dominio aprobado por sus administradores. El puerto 443 por sí solo no garantiza acceso.

El cliente reintenta automáticamente hasta tres veces con pausas de 1, 3 y 7 segundos. Una sesión recupera el lobby cuando el servidor vuelve a admitir jugadores. Durante la ronda se mantienen las reglas actuales de desconexión y eliminación. Un rechazo explícito del perfil aparece como tal y se puede reintentar manualmente tras resolverlo.

El endpoint `health` dentro de la ruta privada de invitación devuelve `DEADZONE_READY` si el puerto local de Godot acepta TCP o `DEADZONE_UNAVAILABLE` con HTTP 503 si está caído. Comprueba gateway y puerto, mientras que la conexión de juego comprueba el upgrade WebSocket y la autenticación. En navegadores, DNS, TLS y el filtro de red pueden producir el mismo error genérico y hacer que el diagnóstico quede indeterminado. Si la página principal tampoco carga, revisa el error del navegador y los registros del alojamiento.

### Alojamiento en un servidor externo aprobado

Ejecuta Godot y el gateway en el mismo equipo externo siguiendo los dos comandos anteriores. Ambos escuchan en loopback. El proxy TLS sirve el dominio público usando un certificado válido y debe conservar `Host`, `Origin` y la actualización WebSocket. Configuración de referencia para Caddy, con el dominio sustituido por el aprobado:

```caddyfile
juego.example.com {
    reverse_proxy 127.0.0.1:19093
}
```

Antes de publicar, revisa la exposición del gateway, el certificado y las políticas de la red, y comprueba el enlace desde dos conexiones independientes. Los jugadores abren la URL HTTPS con la ruta de invitación. El alojamiento externo ejecuta la simulación autoritativa y evita que la disponibilidad dependa de la Wi‑Fi del anfitrión. Cloudflare Quick Tunnel también sirve HTTPS al público, pero el conector del anfitrión necesita salida TCP o UDP 7844. [Caddy reverse_proxy](https://caddyserver.com/docs/caddyfile/directives/reverse_proxy) · [Puertos de Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/configure-tunnels/tunnel-with-firewall/)

### Cliente nativo

El cliente nativo conserva ENet UDP por defecto. Un lanzador que ya conozca la invitación puede pasar `--secure-room=wss://juego.example.com/RUTA_PRIVADA/socket` después del separador `--` para entrar directamente a la misma sala que el navegador. Si también configura `--connect=HOST_ENET` o `--connect-port=PUERTO_ENET`, prueba ese destino ENet primero y cambia a WSS al fallar la conexión. Los perfiles nativos WSS se guardan por origen. ENet y WSS corresponden a procesos/salas independientes si se ejecutan ambos servidores. Para jugar todos juntos usad el mismo destino web/WSS.

## Edición pública en GitHub Pages

[DEADZONE en GitHub Pages](https://alex-cortell.github.io/deadzone-last-stand/) aloja la partida individual con bots y vista táctica. Pulsa **Battle Royale 3D** para entrar. WASD mueve, el ratón apunta, Espacio salta del transporte, F abre el paracaídas, E interactúa y Esc vuelve al menú. Al terminar, Enter inicia otra ronda. La sala con amigos sigue usando el alojamiento WSS descrito arriba.

GitHub Actions exporta el cliente y publica el artefacto de Pages desde `main`. Los archivos WASM y PCK se generan durante el despliegue. [Configuración de GitHub Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)

## Contenedor para Render gratuito

`render.yaml` configura una instancia web Free con Docker. El proxy TLS de Render publica únicamente el gateway. Godot permanece en loopback. La variable de entorno `DEADZONE_WEB_INVITE` debe contener entre 32 y 64 caracteres alfanuméricos, guiones o guiones bajos. Es la clave de acceso incluida en la URL de la sala. Render genera el valor y el arranque adapta su base64 a la URL, sustituyendo `+` por `-`, `/` por `_` y quitando el relleno `=` final. Conserva el valor original al reiniciar el servicio. Usa `https://<dominio-del-servicio>/<invitación>/` para entrar y compartir la sala con los compañeros.

El endpoint público `/healthz` comprueba si Godot acepta conexiones. En el plan Free, el primer acceso tras inactividad puede tardar y el disco es efímero. Los perfiles de este despliegue son temporales. Si se pierde la base de datos, la sala vuelve a dar de alta un perfil ausente con su credencial guardada. El progreso anterior requiere una copia de la base de datos. [Plan gratuito de Render](https://render.com/docs/free)

En el contenedor, el supervisor reinicia el servicio si Godot o el gateway se cierran. El chequeo de Render usa la marca creada después de que Godot abra la sala. Las actualizaciones del estado WSS normalmente viajan en un mensaje por jugador, con fragmentación para estados grandes. En el lobby y al finalizar, el servicio alojado envía cinco actualizaciones por segundo; durante el despliegue y el combate conserva la frecuencia habitual.
