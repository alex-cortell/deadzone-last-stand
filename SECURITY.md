# Seguridad

## Alcance actual

El servidor experimental solo escucha en `127.0.0.1:19090`. ENet no cifra el tráfico: el token de perfil se transmite durante el handshake y requiere un transporte privado cifrado fuera del equipo. El cliente guarda la identidad en su configuración `user://`; el servidor almacena únicamente su hash SHA-256 en SQLite. El perfil se bloquea mientras existe una sesión activa y el servidor acepta como máximo tres intentos de autenticación por conexión. El primer perfil autenticado recibe la autoridad de anfitrión. En un relevo solo son elegibles los perfiles autenticados. Las conexiones pendientes se retiran al iniciar la cuenta atrás.

El servidor es autoridad para movimiento, daño, resultados y pagos. XP/SCRAP se calculan a partir de sus estadísticas; el cliente no envía recompensas. El almacenamiento usa transacciones, UUID por partida, ledger idempotente, historial, operaciones auditables, diario local recuperable y una copia de seguridad rotativa. Estas medidas evitan la duplicación accidental por reintentos, pero no sustituyen una plataforma online segura.

## Sala privada opcional

Con `--private-room` el servidor de juego sigue en loopback y se añade un socket UDP en la dirección IPv4 local indicada de la red Tailscale. El socket solo admite las direcciones concretas configuradas mediante `--allow-peer`. Cada extremo aceptado tiene un socket distinto hacia ENet, que conserva su autenticación y autoridad. El puente tiene un máximo de 16 extremos, limita el trabajo por extremo en cada iteración y caduca los que dejan de enviar. No se debe configurar con IP de una red ajena a Tailscale. El proceso comprueba rango y presencia local de la IP; la identidad del dispositivo y el cifrado dependen de la red Tailscale configurada.

Úsalo con invitados de confianza. Mantén la política de Tailscale limitada a UDP 19090 en el equipo anfitrión. El puerto del juego queda en la IP privada, sin redirección del router. No conectes el servidor experimental a un túnel público. [Guía de sala privada](docs/SALA_PRIVADA.md) · [Cifrado y rutas de Tailscale](https://tailscale.com/docs/reference/connection-types)

## Limitaciones importantes

- No exponer el proceso a Internet ni tratar la economía SQLite local como comercialmente segura.
- No hay TLS, servicio de identidad externo, rate limiting por IP/cuenta, protección integral contra abuso, antitrampas ni recuperación de cuentas.
- El almacenamiento y las credenciales locales no se sincronizan entre dispositivos. Borrar la base del servidor pierde el perfil; conservar solo la copia local del cliente no permite restaurarlo.
- Los snapshots revelan a todos los clientes las posiciones de los operadores, incluso detrás de paredes.
- SQLite es para desarrollo local. Antes de partidas públicas o compras, diseñar cuentas, secretos y transporte protegido, límites de abuso, privacidad de visibilidad, PostgreSQL y recuperación/operación de producción.

El relay de SceneMultiplayer entre clientes está desactivado; los mensajes del juego pasan por el servidor. Esto no sustituye las protecciones pendientes. No guardar secretos en el proyecto. Informar vulnerabilidades de forma privada al responsable del proyecto; todavía no se ha establecido un canal.

## Sala web temporal

El servidor WebSocket solo se vincula a loopback. El túnel publica el gateway HTTP, que requiere una ruta de invitación con 192 bits de aleatoriedad y comprueba el origen de WebSocket. Los archivos servidos pertenecen a una lista fija. Los perfiles de la sala web deben utilizar una base separada del juego local. Quien reciba la URL puede acceder hasta que se cierre o regenere la invitación. La sala tiene un límite de 16 WebSockets y el túnel se usa para pruebas privadas de grupo. No es un despliegue permanente ni un servicio público con cuentas.
