ARG IMAGE_ALPINE_VERSION=3.25.1
ARG IMAGE_ALPINE_DIGEST=deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e

FROM docker.io/library/alpine:${IMAGE_ALPINE_VERSION}@sha256:${IMAGE_ALPINE_DIGEST} AS downloader

ARG IMAGE_VCS_DATE_EPOCH
ENV SOURCE_DATE_EPOCH=${IMAGE_VCS_DATE_EPOCH}

RUN set -e && \
    apk add --no-cache \
    ca-certificates=20261020-r0 \
    wget=1.25.0-r3 \
    gnupg=2.5.22-r0

RUN set -e && \
    rm -rf /var/lib/apk/tmp/* /var/cache/apk/* /var/log/apk.log

WORKDIR /opt/forgejo

ARG IMAGE_BUILD_TARGET_GOARCH
ARG IMAGE_FORGEJO_VERSION

RUN set -e && \
    wget -q -O ./forgejo "https://codeberg.org/forgejo/forgejo/releases/download/v${IMAGE_FORGEJO_VERSION}/forgejo-${IMAGE_FORGEJO_VERSION}-linux-${IMAGE_BUILD_TARGET_GOARCH}" && \
    wget -q -O ./forgejo.asc "https://codeberg.org/forgejo/forgejo/releases/download/v${IMAGE_FORGEJO_VERSION}/forgejo-${IMAGE_FORGEJO_VERSION}-linux-${IMAGE_BUILD_TARGET_GOARCH}.asc"

RUN set -e && \
    gpg --keyserver keys.openpgp.org --recv EB114F5E6C0DC2BCDD183550A4B61A2DC5923710 && \
    gpg --verify ./forgejo.asc ./forgejo

FROM docker.io/library/alpine:${IMAGE_ALPINE_VERSION}@sha256:${IMAGE_ALPINE_DIGEST}

ARG IMAGE_VCS_DATE_EPOCH
ENV SOURCE_DATE_EPOCH=${IMAGE_VCS_DATE_EPOCH}

ARG IMAGE_VCS_DATE
ARG IMAGE_VCS_REV
ARG IMAGE_FORGEJO_VERSION
ARG IMAGE_BUILD_REVISION

LABEL org.opencontainers.image.title="Forgejo. Beyond coding. We forge." \
    org.opencontainers.image.vendor="Hantong Chen" \
    org.opencontainers.image.authors="Hantong Chen" \
    org.opencontainers.image.description="Third-party rootless reproducible OCI image of [Forgejo](https://forgejo.org/)." \
    org.opencontainers.image.documentation="https://github.com/hanyu-dev/oci-image-forgejo/blob/main/README.md" \
    org.opencontainers.image.source="https://github.com/hanyu-dev/oci-image-forgejo" \
    org.opencontainers.image.url="https://github.com/hanyu-dev/oci-image-forgejo" \
    org.opencontainers.image.licenses="GPL-3.0-or-later" \
    org.opencontainers.image.created=${IMAGE_VCS_DATE} \
    org.opencontainers.image.version=${IMAGE_FORGEJO_VERSION}-r${IMAGE_BUILD_REVISION} \
    org.opencontainers.image.revision=${IMAGE_VCS_REV}

RUN set -e && \
    apk add --no-cache \
    bash=5.3.9-r2 \
    ca-certificates=20261020-r0 \
    git=2.56.1-r0 \
    git-lfs=3.8.1-r1 \
    gnupg=2.5.22-r0 \
    openssh-client=10.6_p2-r0

RUN set -e && \
    rm -rf /var/lib/apk/tmp/* /var/cache/apk/* /var/log/apk.log

ARG UID=65532
ARG GID=65532

RUN set -e && \
    addgroup -g "$GID" git && \
    adduser -S -H -D -h /opt/forgejo/git -s /bin/bash -u "$UID" -G git git

COPY --from=downloader --chown="${UID}:${GID}" --chmod=775 /opt/forgejo /opt/forgejo

COPY --chown="root:root" --chmod=644 ./assets/build/gitconfig /etc/gitconfig

WORKDIR /opt/forgejo

USER ${UID}:${GID}

RUN set -e && \
    mkdir -p /opt/forgejo/custom && \
    chmod 775 /opt/forgejo/custom && \
    mkdir -p /opt/forgejo/data && \
    chmod 775 /opt/forgejo/data

ENTRYPOINT ["/opt/forgejo/forgejo"]
