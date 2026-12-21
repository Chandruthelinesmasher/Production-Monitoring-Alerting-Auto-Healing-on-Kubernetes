#!/usr/bin/env bash
# Generate load against the app so the HPA scales out.
#
# Usage: bash scripts/load-test.sh <base-url> [seconds] [workers]
# Watch: kubectl get hpa,pods -n app -w
#
# The app allows 100 requests a minute per client IP, so most responses will be
# 429. That is expected: rejected requests still use CPU, which the HPA scales on.
set -euo pipefail

URL="${1:?Usage: $0 <base-url> [seconds] [workers]}"
DURATION="${2:-300}"
WORKERS="${3:-10}"

RESULTS="$(mktemp -d)"
trap 'rm -rf "$RESULTS"' EXIT

curl -fsS -o /dev/null --max-time 10 "${URL%/}/live" || { echo "Cannot reach $URL" >&2; exit 1; }
echo "Sending load to $URL for ${DURATION}s with $WORKERS workers..."

END=$((SECONDS + DURATION))
for worker in $(seq "$WORKERS"); do
  (
    while [ "$SECONDS" -lt "$END" ]; do
      # The [1-200] range reuses one connection for 200 requests
      curl -s -o /dev/null --max-time 10 -w '%{http_code}\n' "${URL%/}/info#[1-200]" >> "$RESULTS/$worker" || true
    done
  ) &
done
wait

echo "Responses by status code:"
sort "$RESULTS"/* | uniq -c
