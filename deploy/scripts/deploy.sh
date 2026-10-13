#!/usr/bin/env bash
#
# deploy.sh — apply a good/bad overlay, pin the app image, wait for the rollout.
#
# This is the single "deploy" primitive reused everywhere: local kind runs, and
# (Phase 4) the rollback test and CI Job B. It is intentionally thin — apply,
# set image, wait — so the interesting behaviour lives in the manifests, not here.
#
# Usage:
#   deploy/scripts/deploy.sh [good|bad] [IMAGE] [ROLLOUT_TIMEOUT]
#
#   overlay          good (default) | bad
#   IMAGE            image ref for the app container
#                    (default: cicd-rollback-demo:local)
#   ROLLOUT_TIMEOUT  kubectl rollout status timeout (default: 120s)
#
# Exit code: 0 if the rollout became healthy, non-zero if it did not (e.g. the
# bad version never becomes Ready). Callers use that exit code to trigger a
# rollback — see Phase 4's rollback-test.sh.
set -euo pipefail

OVERLAY="${1:-good}"
IMAGE="${2:-cicd-rollback-demo:local}"
ROLLOUT_TIMEOUT="${3:-120s}"

DEPLOYMENT="url-shortener"
CONTAINER="app"

# Resolve the overlay directory relative to this script, so it works from any CWD.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OVERLAY_DIR="${SCRIPT_DIR}/../k8s/overlays/${OVERLAY}"

if [[ ! -d "${OVERLAY_DIR}" ]]; then
  echo "error: unknown overlay '${OVERLAY}' (expected 'good' or 'bad')" >&2
  exit 2
fi

echo "==> Applying '${OVERLAY}' overlay"
kubectl apply -k "${OVERLAY_DIR}"

echo "==> Pinning ${DEPLOYMENT} image -> ${IMAGE}"
kubectl set image "deployment/${DEPLOYMENT}" "${CONTAINER}=${IMAGE}"

echo "==> Waiting for rollout (timeout ${ROLLOUT_TIMEOUT})"
# A non-zero exit here is meaningful, not a script bug: it means the new version
# never became Ready. Report it and propagate the code so a caller can react.
if kubectl rollout status "deployment/${DEPLOYMENT}" --timeout="${ROLLOUT_TIMEOUT}"; then
  echo "==> Rollout healthy"
  kubectl get pods -l app=url-shortener -o wide
else
  status=$?
  echo "==> Rollout did NOT complete within ${ROLLOUT_TIMEOUT} (exit ${status})" >&2
  exit "${status}"
fi
