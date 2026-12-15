FROM node:24-bookworm-slim AS build
ARG GODOT_VERSION=4.7.2
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip libfontconfig1 libgl1 libx11-6 libxcursor1 libxi6 libxinerama1 libxrandr2 && rm -rf /var/lib/apt/lists/*
RUN set -eu; \
    release="$GODOT_VERSION-stable"; \
    base="https://github.com/godotengine/godot-builds/releases/download/$release"; \
    engine="Godot_v${release}_linux.x86_64"; \
    curl -fsSL --retry 3 "$base/$engine.zip" -o /tmp/godot.zip; \
    unzip -q /tmp/godot.zip -d /tmp; \
    install "/tmp/$engine" /usr/local/bin/godot; \
    curl -fsSL --retry 3 "$base/Godot_v${release}_export_templates.tpz" -o /tmp/templates.zip; \
    templates="/root/.local/share/godot/export_templates/$GODOT_VERSION.stable"; \
    mkdir -p "$templates"; \
    unzip -j /tmp/templates.zip templates/web_nothreads_release.zip -d "$templates"; \
    rm -f /tmp/godot.zip /tmp/templates.zip "/tmp/$engine"
WORKDIR /app
COPY . .
RUN mkdir -p /web && godot --headless --editor --import && \
    godot --headless --export-release "Web Local" /web/index.html && \
    test -s /web/index.pck && test -s /web/index.wasm && \
    cp LICENSES.md /web/LICENSES.md && \
    for file in LICENSE.txt COPYRIGHT.txt; do \
      curl -fsSL --retry 3 "https://raw.githubusercontent.com/godotengine/godot/$GODOT_VERSION-stable/$file" -o "/web/Godot-$file"; \
    done

FROM node:24-bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates libfontconfig1 libgl1 libx11-6 libxcursor1 libxi6 libxinerama1 libxrandr2 && rm -rf /var/lib/apt/lists/*
COPY --from=build /usr/local/bin/godot /usr/local/bin/godot
COPY --from=build /app /app
COPY --from=build /web /web
WORKDIR /app
USER node
ENV PORT=10000 DEADZONE_GATEWAY_HOST=0.0.0.0
EXPOSE 10000
CMD ["sh", "scripts/start_hosted_room.sh"]
