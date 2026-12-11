#!/bin/sh
# Starts one of the hub's images and checks that it comes up, without the rest of the stack.
#
# Usage: tests/smoke.sh <engine|init|litellm|backend> <image>
#
# Uses docker, or podman when docker isn't installed.
set -eu

KIND="$1"
IMAGE="$2"
DOCKER="$(command -v docker || command -v podman)"
NAME="ai-hub-smoke-$KIND-$$"

cleanup() { "$DOCKER" rm -f "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT

# Polls `$DOCKER exec $NAME <cmd>` until it succeeds or 60 attempts pass.
wait_for() {
  for _ in $(seq 1 60); do
    if "$DOCKER" exec "$NAME" "$@" >/dev/null 2>&1; then return 0; fi
    sleep 2
  done
  "$DOCKER" logs "$NAME" >&2 || true
  echo "$KIND: never became healthy" >&2
  return 1
}

case "$KIND" in
  engine)
    "$DOCKER" run -d --name "$NAME" "$IMAGE" >/dev/null
    wait_for python -c "import urllib.request; urllib.request.urlopen('http://localhost:8080/health', timeout=3)"
    "$DOCKER" run --rm --entrypoint python \
      -e OPENMRS_AI_ENABLED_ENRICHERS=terminology_kb,who_smart_hiv_kb,drug_safety_packs "$IMAGE" -c \
      "from openmrs_ai_engine.app import create_app; a = create_app(); assert a.state.enabled_enrichers and a.state.safety_checker is not None"
    ;;
  init)
    "$DOCKER" run --rm "$IMAGE" sh -c \
      'python -m py_compile /usr/local/bin/restore-hiv-baseline /usr/local/bin/configure-openmrs && mariadb --version && sh -n /usr/local/bin/restore-hiv-db'
    "$DOCKER" run --rm -e HIV_BASELINE_ENABLED=false "$IMAGE" restore-hiv-baseline
    ;;
  litellm)
    "$DOCKER" run -d --name "$NAME" -e LITELLM_MASTER_KEY="sk-smoke-$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')" \
      -e ANTHROPIC_API_KEY=placeholder "$IMAGE" >/dev/null
    wait_for python -c "import urllib.request; urllib.request.urlopen('http://localhost:4000/health/liveliness', timeout=3)"
    ;;
  backend)
    test "$("$DOCKER" image inspect "$IMAGE" --format '{{json .Config.Entrypoint}}')" = \
      '["/bin/sh","/usr/local/bin/ai-hub-backend-init.sh"]'
    ;;
  *)
    echo "Unknown image kind: $KIND" >&2
    exit 2
    ;;
esac

echo "$KIND: ok"
