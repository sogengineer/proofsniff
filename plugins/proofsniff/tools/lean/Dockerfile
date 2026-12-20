# Container for Lean 4. The base is pinned by digest; elan by version and sha256. The Lean version is passed
# at build time as LEAN_TOOLCHAIN (lean.sh reads it from the work folder's lean-toolchain).
#
# Built in two stages to stay small:
#   fetch: install elan and Lean with curl and friends (none of these tools reach the final image)
#   final: copy only /opt/elan onto the base. Lean ships its own clang, linker and glibc, so no other packages are needed
# With SLIM=1 (the default), the compiler's own modules (Lean.*, Lake.*) and the sources are removed.
#   Theorems, decide, #eval and lake exe still work, but `import Lean` (metaprogramming) does not. Build with
#   SLIM=0 when you need it (PROOFSNIFF_LEAN_FULL=1 in lean.sh). libLean.a stays, because linking needs it
FROM debian:bookworm-slim@sha256:8fc23199a66929a35c183c2592c022cd5a99f07fd512fc0e1b9cee4b7329fe2c AS fetch
ARG TARGETARCH
ARG ELAN_VERSION=4.5.0
ARG ELAN_SHA256_ARM64=bcbd317af7c5b6a14c55cbaa601045f4bd2513ec36ae38cc0764bd894e270695
ARG ELAN_SHA256_AMD64=797beeb1244d07a6887942f85b32b5c03339c5a69adbb24ffa6ca747eb6bd5e4
ARG LEAN_TOOLCHAIN=leanprover/lean4:v4.37.1
ARG SLIM=1
ENV ELAN_HOME=/opt/elan PATH=/opt/elan/bin:$PATH
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl zstd \
 && rm -rf /var/lib/apt/lists/*
# elan installs a version only when it is first used, so install it now (runs have no network)
RUN set -eu; \
    case "$TARGETARCH" in \
      arm64) arch=aarch64; sum="$ELAN_SHA256_ARM64" ;; \
      amd64) arch=x86_64; sum="$ELAN_SHA256_AMD64" ;; \
      *) echo "unsupported CPU: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/elan.tar.gz "https://github.com/leanprover/elan/releases/download/v${ELAN_VERSION}/elan-${arch}-unknown-linux-gnu.tar.gz"; \
    echo "${sum}  /tmp/elan.tar.gz" | sha256sum -c -; \
    tar -xzf /tmp/elan.tar.gz -C /tmp; \
    /tmp/elan-init -y --no-modify-path --default-toolchain "$LEAN_TOOLCHAIN"; \
    elan toolchain install "$LEAN_TOOLCHAIN"; \
    if [ "$SLIM" = 1 ]; then \
      tc="$(elan which lean | sed 's|/bin/lean$||')"; \
      rm -r "$tc/src" "$tc/lib/lean/Lean" "$tc/lib/lean/Lake"; \
      for f in "$tc"/lib/lean/Lean.* "$tc"/lib/lean/Lake.*; do rm "$f"; done; \
    fi; \
    chmod -R a+rX /opt/elan

FROM debian:bookworm-slim@sha256:8fc23199a66929a35c183c2592c022cd5a99f07fd512fc0e1b9cee4b7329fe2c
COPY --from=fetch /opt/elan /opt/elan
ENV ELAN_HOME=/opt/elan PATH=/opt/elan/bin:$PATH
WORKDIR /work
