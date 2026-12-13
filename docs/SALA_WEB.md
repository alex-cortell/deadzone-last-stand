# Sala web de DEADZONE

Los jugadores abren el mismo enlace HTTPS en un navegador de escritorio con WebGL 2 y pulsan **JUGAR**. El primer jugador autenticado es el anfitrión. El panel izquierdo muestra **JUGADORES CONECTADOS** y distingue al anfitrión. Cuando aparezcan todos, el anfitrión pulsa **INICIAR PARTIDA**. Si está solo, puede pulsar **ACTIVAR BOTS** para habilitar el inicio. **Espacio** salta del transporte, **F** despliega el paracaídas y el clic en la partida captura el ratón. Después de una ronda, usad **Volver al menú** para salir o **Nueva operación** para repetir con el grupo existente.

**Compartir enlace** copia la invitación e incluye un campo para copiarla manualmente si el navegador bloquea el portapapeles. Si falla la conexión, usa **Reintentar conexión** o **Volver a THE BASTION**. Si aparece «Este perfil ya tiene una sesión activa», vuelve al menú en la primera pestaña y reintenta en la segunda. Mueve el ratón dentro del juego para girar la cámara, durante el despliegue y el combate. Haz clic si quieres que el navegador capture el cursor.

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
