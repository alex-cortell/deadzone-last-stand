# Jugar con amigos por Internet

Cada persona necesita la misma build de DEADZONE y [Tailscale](https://tailscale.com/download). Instala Tailscale en el ordenador anfitrión y en los de tus amigos. Compartid una red privada de confianza o [comparte solo el dispositivo anfitrión](https://tailscale.com/docs/features/sharing). Si usáis una red compartida con reglas propias, permite a los invitados llegar al anfitrión por **UDP 19090**. La IP que compartirás es la IPv4 de Tailscale del anfitrión. [Permisos de red](https://tailscale.com/docs/features/access-control/grants)

## 1. Inicia el servidor en el ordenador anfitrión

En Terminal, entra en la carpeta que contiene `Deadzone.app`. Sustituye las dos direcciones de ejemplo por las que muestra Tailscale. Añade un argumento `--allow-peer` por cada amigo.

```sh
"./Deadzone.app/Contents/MacOS/DEADZONE- LAST STAND" --headless -- \
  --server --private-room=100.80.1.10 --allow-peer=100.80.1.20 \
  "--profile-db=$PWD/amigos.sqlite3" "--pending-rewards-dir=$PWD/amigos-pendientes"
```

Deja abierta esa Terminal. Debe indicar que ENet escucha en loopback y que la sala privada escucha en la IP de Tailscale. Abre otra Terminal en esa misma carpeta.

## 2. Crea la partida como anfitrión

```sh
open -n ./Deadzone.app --args -- --connect=127.0.0.1 --profile-scope=amigos
```

Pulsa **JUGAR** antes que tus amigos. El primer jugador autenticado es el anfitrión. Cuando aparezcan todos en la lista, pulsa **Enter** para iniciar. Si sois pocos, pulsa **B** antes de empezar para completar con bots.

## 3. Que tus amigos se unan

En macOS, en la carpeta de su app, cada amigo ejecuta este comando con **tu** IP de Tailscale y pulsa **JUGAR**.

```sh
open -n ./Deadzone.app --args -- --connect=100.80.1.10 --profile-scope=amigos
```

En Windows PowerShell, en la carpeta del ejecutable:

```powershell
.\Deadzone.exe -- --connect=100.80.1.10 --profile-scope=amigos
```

En Linux, en la carpeta del ejecutable:

```sh
./Deadzone.x86_64 -- --connect=100.80.1.10 --profile-scope=amigos
```

Para alojar en Windows o Linux, ejecuta el binario correspondiente seguido de los argumentos de servidor del paso 1. Conserva junto a cada binario la biblioteca incluida con la exportación. Usa un ámbito de perfil distinto para cada servidor de amigos, por ejemplo `--profile-scope=sala-marta`, porque el progreso y las credenciales se guardan por servidor.

## 4. Comprobad la partida

La lista se muestra en el panel superior de la sala, con el anfitrión marcado. [Captura con dos clientes locales](capturas/sala-privada.png)

- Usad dos conexiones a Internet distintas, por ejemplo Wi‑Fi de casa y un segundo equipo con datos móviles. En la sala deben aparecer ambos nombres y el anfitrión.
- Entrad en la misma ronda. Saltad del avión, aterrizad, abrid el mismo cofre y comprobad en ambas pantallas movimiento, daño, zona y resultados.
- Probad que un amigo salga durante la ronda. El servidor elimina al participante desconectado y el resto puede continuar. Si el servidor se cierra, pulsad **Escape** y volved a intentar cuando esté disponible.
- El anfitrión puede usar **Revancha** con el grupo existente. Para volver a abrir la sala a invitados desde cero, todos usan **Volver al menú** y el anfitrión vuelve a pulsar **JUGAR** primero. Las incorporaciones a una ronda empezada quedan para la siguiente sala.

Si Tailscale está activo pero no llega la conexión, revisa que el invitado alcance la IP del anfitrión con `tailscale ping IP` y que su IPv4 esté en `--allow-peer`. `tailscale status` permite distinguir ruta directa y relay. Cierra el servidor con **Ctrl+C** cuando terminéis. [Diagnóstico de Tailscale](https://tailscale.com/docs/reference/device-connectivity)

## Partidas por la misma red Wi‑Fi o Ethernet

Usad la aplicación de escritorio actualizada. En **JUGAR**, el anfitrión pulsa **Crear sala LAN**, elige la IPv4 privada de la red compartida y copia la IP que aparece en el lobby. En los otros equipos, pulsad **Unirse por IP local** y pegad esa IP. Cuando aparezcan todos en la lista, el anfitrión pulsa **Iniciar partida**. No hace falta un servicio externo ni configurar el router. El anfitrión debe mantener el juego abierto.

El servidor autoritativo sigue escuchando en loopback. Solo durante la sesión LAN, un puente ENet escucha en UDP 19091 en la IPv4 privada elegida. Acepta orígenes IPv4 privados y se cierra cuando el anfitrión sale de la sala. Usad esta opción en una red de confianza. Las redes de invitados o de centros educativos pueden impedir las conexiones entre equipos. El cliente web de Render sigue siendo la opción para jugar desde el navegador.

## Abrir el juego en el navegador por IP y puerto

El anfitrión puede abrir una sala web LAN desde el proyecto. El servidor de partida escucha en loopback y el gateway sirve la página en la IPv4 privada elegida. En los otros equipos basta con abrir la dirección `http://IP:puerto/` indicada por el proceso y pulsar **Battle Royale 3D**. El anfitrión abre esa misma dirección y espera a sus amigos en **Jugadores conectados**.

```sh
sh scripts/start_browser_lan.sh /ruta/a/godot 192.168.1.20 19195
```

El anfitrión necesita Godot con la plantilla de exportación web y Node.js. El modo admite navegadores de escritorio con WebGL 2, usa HTTP sin cifrado en la red local y reproduce el audio mediante HTML5 después del primer gesto del usuario, porque AudioWorklet no está disponible en este contexto HTTP. Los perfiles se guardan en la base separada de esta sala. En redes que aíslan los equipos, los demás jugadores pueden necesitar otra Wi‑Fi compartida. [Exportación web de Godot](https://docs.godotengine.org/en/latest/tutorials/export/exporting_for_web.html)
