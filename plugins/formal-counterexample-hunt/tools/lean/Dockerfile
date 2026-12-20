# Lean 4 を回すコンテナ。土台は digest で、elan は版と sha256 で固定する。Lean の版は組むときに
# LEAN_TOOLCHAIN で渡す（lean.sh が作業フォルダの lean-toolchain から読んで渡す）。
FROM debian:bookworm-slim@sha256:8fc23199a66929a35c183c2592c022cd5a99f07fd512fc0e1b9cee4b7329fe2c
ARG TARGETARCH
ARG ELAN_VERSION=4.5.0
ARG ELAN_SHA256_ARM64=bcbd317af7c5b6a14c55cbaa601045f4bd2513ec36ae38cc0764bd894e270695
ARG ELAN_SHA256_AMD64=797beeb1244d07a6887942f85b32b5c03339c5a69adbb24ffa6ca747eb6bd5e4
ARG LEAN_TOOLCHAIN=leanprover/lean4:v4.37.1
ENV ELAN_HOME=/opt/elan PATH=/opt/elan/bin:$PATH
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl git zstd \
 && rm -rf /var/lib/apt/lists/*
# elan は版を使う時まで入れないので、組むときに入れておく（回すときはネットワークを切るため）
RUN set -eu; \
    case "$TARGETARCH" in \
      arm64) arch=aarch64; sum="$ELAN_SHA256_ARM64" ;; \
      amd64) arch=x86_64; sum="$ELAN_SHA256_AMD64" ;; \
      *) echo "対応していない CPU: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/elan.tar.gz "https://github.com/leanprover/elan/releases/download/v${ELAN_VERSION}/elan-${arch}-unknown-linux-gnu.tar.gz"; \
    echo "${sum}  /tmp/elan.tar.gz" | sha256sum -c -; \
    tar -xzf /tmp/elan.tar.gz -C /tmp; \
    /tmp/elan-init -y --no-modify-path --default-toolchain "$LEAN_TOOLCHAIN"; \
    elan toolchain install "$LEAN_TOOLCHAIN"; \
    rm -f /tmp/elan.tar.gz /tmp/elan-init; \
    chmod -R a+rX /opt/elan
WORKDIR /work
