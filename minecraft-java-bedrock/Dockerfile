# syntax=docker/dockerfile:1.7

FROM eclipse-temurin:8-jre-noble  AS java8
FROM eclipse-temurin:11-jre-noble AS java11
FROM eclipse-temurin:17-jre-noble AS java17
FROM eclipse-temurin:21-jre-noble AS java21
FROM eclipse-temurin:25-jre-noble AS java25

FROM ubuntu:24.04

LABEL org.opencontainers.image.title="ArixByte Minecraft Java & Bedrock" \
      org.opencontainers.image.description="Production Pterodactyl runtime image supporting Minecraft Java (Java 8/11/17/21/25) and Bedrock Dedicated Server." \
      org.opencontainers.image.vendor="ArixByte" \
      org.opencontainers.image.authors="ArixByte"

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

# Install runtime utilities and Bedrock Dedicated Server shared library dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        curl \
        dos2unix \
        iproute2 \
        jq \
        libcurl4t64 \
        libgcc-s1 \
        libssl3t64 \
        libstdc++6 \
        locales \
        netcat-openbsd \
        tar \
        tzdata \
        unzip \
        zlib1g \
    && locale-gen en_US.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

# Copy multi-version Eclipse Temurin JRE runtimes
COPY --from=java8  /opt/java/openjdk /opt/java/8
COPY --from=java11 /opt/java/openjdk /opt/java/11
COPY --from=java17 /opt/java/openjdk /opt/java/17
COPY --from=java21 /opt/java/openjdk /opt/java/21
COPY --from=java25 /opt/java/openjdk /opt/java/25

# Default Java runtime (Java 21 LTS; start-java.sh selects 8/11/17/21/25 dynamically)
ENV JAVA_HOME=/opt/java/21 \
    PATH="/opt/java/21/bin:${PATH}"

# Create non-root Pterodactyl container user (Ubuntu 24.04 already reserves UID 1000 for 'ubuntu')
RUN useradd -m -d /home/container -s /bin/bash container \
    && mkdir -p /opt/arixbyte \
    && chown -R container:container /home/container

# Copy entrypoint and startup scripts
COPY --chmod=755 entrypoint.sh /entrypoint.sh
COPY --chmod=755 scripts/common.sh /opt/arixbyte/common.sh
COPY --chmod=755 scripts/start-java.sh /opt/arixbyte/start-java.sh
COPY --chmod=755 scripts/start-bedrock.sh /opt/arixbyte/start-bedrock.sh

RUN dos2unix /entrypoint.sh /opt/arixbyte/common.sh /opt/arixbyte/start-java.sh /opt/arixbyte/start-bedrock.sh \
    && chmod 755 /entrypoint.sh /opt/arixbyte/common.sh /opt/arixbyte/start-java.sh /opt/arixbyte/start-bedrock.sh

USER container
ENV USER=container \
    HOME=/home/container

WORKDIR /home/container

EXPOSE 25565/tcp 25565/udp 19132/tcp 19132/udp 19133/udp

STOPSIGNAL SIGTERM

CMD ["/bin/bash", "/entrypoint.sh"]
