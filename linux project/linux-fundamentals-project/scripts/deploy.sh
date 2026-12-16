#!/bin/bash
# =====================================================================
# deploy.sh - builds and (re)starts the portfolio website container.
#
# Steps:
#   1. Check that Docker works and the project files exist.
#   2. Build the Docker image          (docker build -t mysite:TAG .)
#   3. Stop the old container          (docker stop portfolio-web)
#   4. Remove the old container        (docker rm portfolio-web)
#   5. Start the new container         (docker run ... -p 80:80 ...)
#   6. Run healthcheck.sh to prove the new site answers.
#
# Usage:
#   ./deploy.sh          # builds and runs mysite:1.0
#   ./deploy.sh 1.1      # builds and runs mysite:1.1
#
# Exit codes:
#   0 = deployed and healthy
#   1 = wrong usage or missing requirement (docker, Dockerfile, site/)
#   2 = docker build failed
#   3 = could not stop or remove the old container
#   4 = could not start the new container
#   5 = new container started but the health check failed
# =====================================================================

set -u
set -o pipefail

# ---------- settings ----------
IMAGE_NAME="mysite"
TAG="${1:-1.0}"
CONTAINER_NAME="portfolio-web"
PORT_MAPPING="80:80"

# The project folder is the parent of the folder this script is in.
# This makes the script work no matter which folder you run it from.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# small helper: print an error on stderr and exit with the given code
die() {
    echo "ERROR: $2" >&2
    exit "$1"
}

log() {
    echo "[deploy] $(date '+%H:%M:%S') $*"
}

# ---------- 1. input validation and checks ----------
if [ "$#" -gt 1 ]; then
    die 1 "too many arguments. Usage: $0 [TAG]   (example: $0 1.1)"
fi

# a Docker tag may contain letters, digits, '.', '_' and '-'
if [[ ! "$TAG" =~ ^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$ ]]; then
    die 1 "'$TAG' is not a valid image tag (use something like 1.0 or 1.1)"
fi

command -v docker >/dev/null 2>&1 || die 1 "docker is not installed"
docker info >/dev/null 2>&1      || die 1 "cannot talk to Docker. Is the service running (sudo systemctl status docker)? Is your user in the docker group?"

[ -f "$PROJECT_DIR/Dockerfile" ]      || die 1 "Dockerfile not found in $PROJECT_DIR"
[ -d "$PROJECT_DIR/site" ]            || die 1 "site/ folder not found in $PROJECT_DIR"
[ -f "$PROJECT_DIR/site/health.txt" ] || die 1 "site/health.txt is missing - the health check needs it"
[ -x "$SCRIPT_DIR/healthcheck.sh" ]   || die 1 "$SCRIPT_DIR/healthcheck.sh is missing or not executable (chmod 750 it)"

# ---------- 2. build the image ----------
log "Building image $IMAGE_NAME:$TAG from $PROJECT_DIR ..."
if ! docker build -t "$IMAGE_NAME:$TAG" "$PROJECT_DIR"; then
    die 2 "docker build failed - the old container (if any) is still running unchanged"
fi

# ---------- 3 + 4. stop and remove the old container (if it exists) ----------
# list containers (running or stopped) whose name is exactly $CONTAINER_NAME
EXISTING="$(docker ps -a --filter "name=^${CONTAINER_NAME}\$" --format '{{.Names}}')"
if [ -n "$EXISTING" ]; then
    log "Stopping old container $CONTAINER_NAME ..."
    docker stop "$CONTAINER_NAME" >/dev/null || die 3 "could not stop container $CONTAINER_NAME"
    log "Removing old container $CONTAINER_NAME ..."
    docker rm "$CONTAINER_NAME" >/dev/null   || die 3 "could not remove container $CONTAINER_NAME"
else
    log "No old container named $CONTAINER_NAME - first deployment."
fi

# ---------- 5. start the new container ----------
log "Starting new container $CONTAINER_NAME from $IMAGE_NAME:$TAG ..."
if ! docker run -d \
        --name "$CONTAINER_NAME" \
        --restart unless-stopped \
        -p "$PORT_MAPPING" \
        "$IMAGE_NAME:$TAG" >/dev/null; then
    die 4 "docker run failed. Is another program already using port 80? Check: sudo ss -tulpn | grep ':80 '"
fi

# ---------- 6. health check (try a few times while nginx starts) ----------
for attempt in 1 2 3 4 5; do
    sleep 2
    if "$SCRIPT_DIR/healthcheck.sh"; then
        log "Deployment successful: $IMAGE_NAME:$TAG is live in container $CONTAINER_NAME."
        exit 0
    fi
    log "Health check attempt $attempt/5 failed, retrying ..."
done

die 5 "the new container is running but the health check failed. See: docker logs $CONTAINER_NAME"
