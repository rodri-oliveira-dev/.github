#!/usr/bin/env bash
# Validate the actual Zizmor version used by the portfolio, without credentials.
set -Eeuo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"
[[ "$(uname -m)" == x86_64 ]]
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
version=1.30.1
checksum=e65324f4430c2717591937edcec90ccbefaf14c174f8ec9415e03ca875b46e1a
archive="$work/zizmor.tar.gz"
curl --fail --silent --show-error --location --retry 3 --proto '=https' --max-time 120 \
  "https://github.com/zizmorcore/zizmor/releases/download/v$version/zizmor-x86_64-unknown-linux-gnu.tar.gz" \
  --output "$archive"
printf '%s  %s\n' "$checksum" "$archive" | sha256sum --check --status
tar -xzf "$archive" -C "$work"
binary="$(find "$work" -type f -name zizmor -print -quit)"
[[ -n "$binary" && -x "$binary" ]]
mkdir -p "$work/positive/.github/workflows" "$work/negative/.github/workflows"
source="workflow-templates/secret-scanning-logs.yml"
positive="$work/positive/.github/workflows/secret-scanning-logs.yml"
negative="$work/negative/.github/workflows/secret-scanning-logs.yml"
cp "$source" "$positive"
sed 's/ # zizmor: ignore\[dangerous-triggers\]//' "$source" > "$negative"
# Mirror the consumer severity/confidence threshold; no global ignores.
args=(--offline --min-severity=medium --min-confidence=medium --format=json)
"$binary" "${args[@]}" "$positive" > "$work/positive.json"
jq -e 'type == "array" and length == 0' "$work/positive.json" >/dev/null
status=0
"$binary" "${args[@]}" "$negative" > "$work/negative.json" || status=$?
[[ "$status" != 0 ]]
jq -e 'type == "array" and any(.[]; .ident == "dangerous-triggers")' "$work/negative.json" >/dev/null
echo 'Zizmor exception regression: approved caller passes; unsuppressed caller is rejected.'
