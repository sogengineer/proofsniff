# TLC（TLA+ の全状態の検査器）を回すコンテナ。土台の JRE は digest で、tla2tools.jar は版と sha256 で固定する。
# 版を上げるときは、両方の値を同じ変更で書き換える（tlc.sh はこのファイルの指紋をイメージの札にするので、組み直しは自動）。
FROM eclipse-temurin:21.0.13.1_2-jre@sha256:29a28010cbba870b62ada5c495c258393aef8476c9ba886059de4901024bbd6b
ADD --chmod=0644 --checksum=sha256:936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88 https://github.com/tlaplus/tlaplus/releases/download/v1.7.4/tla2tools.jar /opt/tla2tools.jar
WORKDIR /work
