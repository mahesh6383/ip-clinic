FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

ARG FLUTTER_CHANNEL=stable
ENV FLUTTER_HOME=/opt/flutter \
    FLUTTER_SUPPRESS_ANALYTICS=true
ENV PATH="${FLUTTER_HOME}/bin:${PATH}"

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates git curl unzip xz-utils zip libglu1-mesa \
    && rm -rf /var/lib/apt/lists/* \
    && git clone --depth 1 --branch "${FLUTTER_CHANNEL}" https://github.com/flutter/flutter.git "${FLUTTER_HOME}" \
    && chown -R vscode:vscode "${FLUTTER_HOME}"

USER vscode
