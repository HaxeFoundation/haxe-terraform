VERSION 0.8

# https://github.com/devcontainers/images/tree/main/src/base-ubuntu
FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

ARG --global DEVCONTAINER_IMAGE_NAME_DEFAULT=haxe/terraform_devcontainer_workspace

ARG --global USERNAME=vscode
ARG --global USER_UID=1001
ARG --global USER_GID=$USER_UID

# https://github.com/devcontainers/images/issues/1056
RUN userdel -r ubuntu || true

WORKDIR /tmp

docker-compose:
    ARG TARGETARCH
    ARG VERSION=2.27.1 # https://github.com/docker/compose/releases/
    RUN curl -fsSL https://github.com/docker/compose/releases/download/v${VERSION}/docker-compose-linux-$(uname -m) -o /usr/local/bin/docker-compose \
        && chmod +x /usr/local/bin/docker-compose
    SAVE ARTIFACT /usr/local/bin/docker-compose

devcontainer-library-scripts:
    RUN curl -fsSL https://raw.githubusercontent.com/devcontainers/features/main/src/docker-outside-of-docker/install.sh -o docker-outside-of-docker.sh
    SAVE ARTIFACT *.sh AS LOCAL .devcontainer/library-scripts/

devcontainer-base:
    # Maunally install docker-compose to avoid the following error:
    # pip seemed to fail to build package: PyYAML<6,>=3.10
    COPY +docker-compose/docker-compose /usr/local/bin/

    # Avoid warnings by switching to noninteractive
    ENV DEBIAN_FRONTEND=noninteractive

    COPY .devcontainer/library-scripts/*.sh /tmp/library-scripts/
    RUN /bin/bash /tmp/library-scripts/docker-outside-of-docker.sh

    # Configure apt and install packages
    RUN apt-get update \
        && apt-get install -y --no-install-recommends apt-utils dialog 2>&1 \
        && apt-get install -y \
            iproute2 \
            procps \
            sudo \
            bash-completion \
            build-essential \
            curl \
            wget \
            apt-transport-https \
            gpg \
            software-properties-common \
            direnv \
            tzdata \
            python3-pip \
            jq \
        && apt-get install -y neko haxe \
        #
        # Clean up
        && apt-get autoremove -y \
        && apt-get clean -y \
        && rm -rf /var/lib/apt/lists/*

    RUN mkdir -m 777 "/workspace"

    # Switch back to dialog for any ad-hoc use of apt-get
    ENV DEBIAN_FRONTEND=

    # Setting the ENTRYPOINT to docker-init.sh will configure non-root access 
    # to the Docker socket. The script will also execute CMD as needed.
    ENTRYPOINT [ "/usr/local/share/docker-init.sh" ]
    CMD [ "sleep", "infinity" ]
    WORKDIR /workspace

# Usage:
# COPY +mise/mise /usr/local/bin/
mise:
    ARG TARGETARCH
    ARG VERSION=2026.10.4 # https://github.com/jdx/mise/releases
    RUN apt-get update \
        && apt-get install -y --no-install-recommends minisign \
        && rm -rf /var/lib/apt/lists/*
    # https://mise.jdx.dev/installing-mise.html#github-releases
    RUN case "$TARGETARCH" in \
            amd64) mise_platform=linux-x64 ;; \
            arm64) mise_platform=linux-arm64 ;; \
            *) echo "Unsupported TARGETARCH: $TARGETARCH" >&2; exit 1 ;; \
        esac \
        && base="https://github.com/jdx/mise/releases/download/v${VERSION}" \
        && curl -fsSL -o mise "$base/mise-v${VERSION}-${mise_platform}" \
        && curl -fsSL -O "$base/SHASUMS256.txt" -O "$base/SHASUMS256.txt.minisig" \
        && minisign -Vm SHASUMS256.txt -P RWTC3g8W3z4RZK3V3qv7fa1QY4JEWyBtqIHW+85QlJpZc5yG+uNYNBSZ \
        && grep " ./mise-v${VERSION}-${mise_platform}$" SHASUMS256.txt | sed 's| ./mise-.*| mise|' | sha256sum -c \
        && install -m 755 mise /usr/local/bin/mise \
        && /usr/local/bin/mise --version
    SAVE ARTIFACT /usr/local/bin/mise

github-src:
    ARG --required REPO
    ARG --required COMMIT
    ARG DIR=/src
    WORKDIR $DIR
    RUN curl -fsSL "https://github.com/${REPO}/archive/${COMMIT}.tar.gz" | tar xz --strip-components=1 -C "$DIR"
    SAVE ARTIFACT "$DIR"

# Usage:
# COPY +tfk8s/tfk8s /usr/local/bin/
tfk8s:
    FROM golang:1.27
    RUN go install github.com/jrhouston/tfk8s@v0.1.10 # https://github.com/jrhouston/tfk8s/releases
    SAVE ARTIFACT /go/bin/tfk8s

cert-manager.crds:
    FROM +devcontainer
    RUN curl -fsSL https://github.com/cert-manager/cert-manager/releases/download/v1.21.3/cert-manager.crds.yaml \
        | tfk8s --output cert-manager.crds.tf
    SAVE ARTIFACT --keep-ts cert-manager.crds.tf AS LOCAL cert-manager.crds/cert-manager.crds.tf

# Gateway API CRDs, at the version required by nginx-gateway-fabric
# (https://github.com/nginx/nginx-gateway-fabric/blob/main/config/crd/gateway-api/standard/kustomization.yaml).
# DOKS pre-installs an older version of these CRDs and owns them with the "c3" field manager.
# We take them over:
# - `force_conflicts` lets Terraform take ownership of the fields owned by "c3".
# - `doks.digitalocean.com/install-policy: external` tells DOKS to leave them alone.
#   https://docs.digitalocean.com/products/kubernetes/how-to/use-gateway-api/
gateway-api.crds:
    FROM +devcontainer
    RUN curl -fsSL https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.7.0/standard-install.yaml \
        | tfk8s --strip --output gateway-api.crds.tf
    RUN sed -i \
        -e 's/^resource "kubernetes_manifest" .* {$/&\n  field_manager {\n    force_conflicts = true\n  }\n/' \
        -e 's/^\( *\)"gateway.networking.k8s.io\/bundle-version" *= *.*$/&\n\1"doks.digitalocean.com\/install-policy" = "external"/' \
        gateway-api.crds.tf
    SAVE ARTIFACT --keep-ts gateway-api.crds.tf AS LOCAL gateway-api.crds/gateway-api.crds.tf

# Keep the version in sync with helm_release.do-nginx-gateway-fabric
nginx-gateway-fabric.crds:
    FROM +devcontainer
    RUN curl -fsSL https://raw.githubusercontent.com/nginx/nginx-gateway-fabric/v2.9.1/deploy/crds.yaml \
        | tfk8s --strip --output nginx-gateway-fabric.crds.tf
    SAVE ARTIFACT --keep-ts nginx-gateway-fabric.crds.tf AS LOCAL nginx-gateway-fabric.crds/nginx-gateway-fabric.crds.tf

# Keep the version in sync with helm_release.do-mariadb-operator
mariadb-operator.crds:
    FROM +devcontainer
    ARG VERSION=26.10.2
    RUN curl -fsSL "https://helm.mariadb.com/mariadb-operator/mariadb-operator-crds-${VERSION}.tgz" \
        | tar -xzO mariadb-operator-crds/templates/crds.yaml \
        | tfk8s --strip --output mariadb-operator.crds.tf
    SAVE ARTIFACT --keep-ts mariadb-operator.crds.tf AS LOCAL mariadb-operator.crds/mariadb-operator.crds.tf

devcontainer:
    FROM +devcontainer-base

    # tfk8s
    COPY +tfk8s/tfk8s /usr/local/bin/

    RUN mkdir -m 777 /haxelib

    # Install mise
    # Tools are installed to a fixed location instead of $HOME,
    # because GitHub Actions overrides HOME (and runs as root) in container jobs.
    # The system config makes the tools available outside of the project directory too.
    COPY +mise/mise /usr/local/bin/
    ENV MISE_DATA_DIR="/mise"
    ENV PATH="$MISE_DATA_DIR/shims:$PATH"
    # /workspace for the devcontainer, /__w for GitHub Actions checkouts
    ENV MISE_TRUSTED_CONFIG_PATHS="/workspace:/__w"
    RUN install -d -o "$USERNAME" -g "$USERNAME" "$MISE_DATA_DIR"
    # --chmod: the source files may be private (e.g. mise writes mise.lock as 0600)
    COPY --chmod=644 mise.toml /etc/mise/config.toml
    COPY --chmod=644 mise.lock /etc/mise/mise.lock

    USER $USERNAME

    RUN mise install --locked

    # Config direnv
    COPY --chown=$USER_UID:$USER_GID .devcontainer/direnv.toml /home/$USERNAME/.config/direnv/config.toml

    RUN haxelib setup /haxelib

    # Config bash
    RUN echo 'eval "$(mise activate bash)"' >> ~/.bashrc \
        && echo 'eval "$(direnv hook bash)"' >> ~/.bashrc \
        && echo 'complete -C tofu tofu' >> ~/.bashrc \
        && echo 'complete -C aws_completer aws' >> ~/.bashrc \
        && echo 'source <(helm completion bash)' >> ~/.bashrc \
        && echo 'source <(kubectl completion bash)' >> ~/.bashrc \
        && echo 'source <(doctl completion bash)' >> ~/.bashrc

    # Create kubeconfig for storing current-context,
    # such that the project kubeconfig_* files wouldn't be touched.
    RUN mkdir -p ~/.kube && install -m 600 /dev/null ~/.kube/config

    USER root

    # earthly is installed by mise; bootstrap needs root to install the bash completion
    RUN earthly bootstrap --no-buildkit --with-autocomplete

    ARG DEVCONTAINER_IMAGE_NAME="$DEVCONTAINER_IMAGE_NAME_DEFAULT"
    ARG DEVCONTAINER_IMAGE_TAG=latest
    SAVE IMAGE --push "$DEVCONTAINER_IMAGE_NAME:$DEVCONTAINER_IMAGE_TAG"

devcontainer-rebuild:
    RUN --no-cache date +%Y%m%d%H%M%S | tee buildtime
    ARG DEVCONTAINER_IMAGE_NAME="$DEVCONTAINER_IMAGE_NAME_DEFAULT"
    BUILD \
        --platform=linux/amd64 \
        --platform=linux/arm64 \
        +devcontainer \
        --DEVCONTAINER_IMAGE_NAME="$DEVCONTAINER_IMAGE_NAME" \
        --DEVCONTAINER_IMAGE_TAG="$(cat buildtime)" \
        --DEVCONTAINER_IMAGE_TAG=latest
    BUILD +devcontainer-update-refs \
        --DEVCONTAINER_IMAGE_NAME="$DEVCONTAINER_IMAGE_NAME" \
        --DEVCONTAINER_IMAGE_TAG="$(cat buildtime)"

devcontainer-update-refs:
    ARG --required DEVCONTAINER_IMAGE_NAME
    ARG --required DEVCONTAINER_IMAGE_TAG
    BUILD +devcontainer-update-ref \
        --DEVCONTAINER_IMAGE_NAME="$DEVCONTAINER_IMAGE_NAME" \
        --DEVCONTAINER_IMAGE_TAG="$DEVCONTAINER_IMAGE_TAG" \
        --FILE='./.devcontainer/docker-compose.yml' \
        --FILE='./.github/workflows/ci.yml'

devcontainer-update-ref:
    ARG --required DEVCONTAINER_IMAGE_NAME
    ARG --required DEVCONTAINER_IMAGE_TAG
    ARG --required FILE
    COPY "$FILE" file.src
    RUN sed -e "s#$DEVCONTAINER_IMAGE_NAME:[a-z0-9]*#$DEVCONTAINER_IMAGE_NAME:$DEVCONTAINER_IMAGE_TAG#g" file.src > file.out
    SAVE ARTIFACT --keep-ts file.out $FILE AS LOCAL $FILE

kube-prometheus-stack.crds:
    FROM +devcontainer
    COPY (+github-src/src/charts/kube-prometheus-stack/charts/crds/crds/*.yaml --REPO=prometheus-community/helm-charts --COMMIT=cd72f315731f98039e71d1fe1586df950a915fe9) . # kube-prometheus-stack-92.21.2
    RUN find . -name '*.yaml' -exec tfk8s --strip --file {} --output {}.tf \;
    SAVE ARTIFACT --keep-ts *.tf AS LOCAL kube-prometheus-stack.crds/

terraform.lock:
    FROM +devcontainer
    COPY --dir cert-manager.crds gateway-api.crds nginx-gateway-fabric.crds kube-prometheus-stack.crds mariadb-operator.crds grafana .
    COPY *.tf .terraform.lock.hcl .

    # We need to run `tofu init` locally to generate the .terraform directory.
    # It's not done in Earthly because it requires the provider credentials.
    COPY --dir .terraform .

    RUN tofu providers lock -platform=linux_amd64 -platform=linux_arm64 -platform=darwin_amd64 -platform=darwin_arm64
    SAVE ARTIFACT --keep-ts .terraform.lock.hcl AS LOCAL .terraform.lock.hcl
