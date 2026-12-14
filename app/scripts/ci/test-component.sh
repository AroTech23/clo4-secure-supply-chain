#!/usr/bin/env sh
# Runs the tests of one component in the same image the pipeline uses.
# Returns the exit code of the underlying test command.
set -e
cd "$(dirname "$0")/../.."

component="$1"

case "$component" in
  frontend)
    image="node:22-alpine"
    cmd="npm ci && npm run typecheck && npm run build"
    ;;
  agent)
    image="python:3.12-slim"
    cmd="apt-get update -qq && apt-get install -y -qq --no-install-recommends git >/dev/null && pip install -q -r requirements.txt && python -m pytest -q"
    ;;
  ws-gateway)
    image="node:22-alpine"
    cmd="npm ci && npm test"
    ;;
  backend)
    image="maven:3.9-eclipse-temurin-21"
    cmd="mvn -B test"
    ;;
  *)
    echo "Unknown component: $component" >&2
    echo "Usage: $0 frontend|agent|ws-gateway|backend" >&2
    exit 1
    ;;
esac

echo "== Testing $component in $image =="
docker run --rm -e PIP_ROOT_USER_ACTION=ignore -e DEBIAN_FRONTEND=noninteractive \
  -v "$PWD/$component":/src:ro "$image" \
  sh -c "cp -r /src /work && cd /work && $cmd"
