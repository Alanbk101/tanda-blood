# 1) Compila el sitio con una version fija de Blood.
FROM ubuntu:24.04 AS compilar
ARG BLOOD_VERSION=0.0.27
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates clang curl git lld \
 && rm -rf /var/lib/apt/lists/*
# Descarga la version oficial y revisa su SHA-256 antes de usarla.
RUN set -eu; \
    archivo="blood-${BLOOD_VERSION}-linux-x86_64.tar.gz"; \
    base="https://github.com/anomalyco/blood/releases/download/v${BLOOD_VERSION}"; \
    mkdir -p /opt/blood /tmp/blood; cd /tmp/blood; \
    curl -fsSLO "$base/$archivo"; \
    curl -fsSLO "$base/SHA256SUMS.txt"; \
    grep "  $archivo\$" SHA256SUMS.txt | sha256sum -c -; \
    tar -xzf "$archivo" -C /opt/blood; \
    rm -rf /tmp/blood; \
    /opt/blood/blood --version
ENV PATH="/opt/blood:${PATH}" BLOOD_CPU=generic
WORKDIR /src
COPY package.blood package.lock *.blood ./
RUN blood test && blood build web.main -o /tanda-web

# 2) Imagen final: solo el programa y los archivos publicos.
FROM ubuntu:24.04
RUN useradd --system --no-create-home tanda
WORKDIR /app
COPY --from=compilar /tanda-web ./tanda-web
COPY public ./public
USER tanda
ENV PORT=3000
EXPOSE 3000
CMD ["./tanda-web"]
