#!/bin/bash
# E2E test: kilo2 loads my-endpoint models from a stowed config in an isolated
# /tmp HOME, with no real INF_URL / INF_KEY / KILO_* / XDG_* environment.
# Run: bash tests/kilo2_e2e_test.sh
#
# kilo2 v2 reads ~/.config/kilo2/kilo2.jsonc by default, or kilo.jsonc when
# KILO_USE_RELEASE_CONFIG=1. Both names are provided by the "kilo" package.

set -u
PASS=0 FAIL=0

pass() { PASS=$((PASS+1)); echo "  PASS"; }
fail() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }

STOW_DIR="$(cd "$(dirname "$0")/.." && pwd)"
KILO2="$(command -v kilo2 || true)"
TMP="$(mktemp -d /tmp/kilo2-e2e.XXXXXX)"
trap 'rm -rf "$TMP"' EXIT

echo "=== Kilo2 E2E Tests ==="
echo

if [ -z "$KILO2" ]; then
    echo "  SKIP: kilo2 not installed"
    exit 0
fi

# Deploy only the "kilo" package into an isolated HOME (never touch /etc).
cat > "$TMP/stow.toml" <<'EOF'
[kilo]
EOF
mkdir -p "$TMP/home" "$TMP/proj"
HOME="$TMP/home" bash "$STOW_DIR/setup.sh" --config "$TMP/stow.toml" --stow >/dev/null 2>&1

echo "--- STOWED CONFIG FILES ---"
if [ -L "$TMP/home/.config/kilo2/kilo2.jsonc" ] && \
   [ -f "$TMP/home/.config/kilo2/kilo2.jsonc" ] && \
   [ -L "$TMP/home/.config/kilo2/kilo.jsonc" ] && \
   cmp -s "$TMP/home/.config/kilo2/kilo.jsonc" "$TMP/home/.config/kilo2/kilo2.jsonc"; then
    pass
else
    fail "kilo package must link kilo2.jsonc and kilo.jsonc into ~/.config/kilo2"
fi

run_models() {
    (cd "$TMP/proj" && env -i \
        HOME="$TMP/home" \
        XDG_CONFIG_HOME="$TMP/home/.config" \
        XDG_DATA_HOME="$TMP/data" \
        XDG_STATE_HOME="$TMP/state" \
        XDG_CACHE_HOME="$TMP/cache" \
        PATH="/usr/bin:/bin:$(dirname "$KILO2")" \
        INF_URL="http://127.0.0.1:9/v1" \
        INF_KEY="dummy-e2e-key" \
        "$@" "$KILO2" models --standalone 2>/dev/null)
}

for mode in default release; do
    echo "--- MODELS ($mode) ---"
    if [ "$mode" = release ]; then
        out="$(run_models KILO_USE_RELEASE_CONFIG=1)"
    else
        out="$(run_models)"
    fi
    if grep -Fxq 'my-endpoint/glm-5.3-flash' <<< "$out" && \
       grep -Fxq 'my-endpoint/qwen3.6-35b' <<< "$out" && \
       grep -Fxq 'my-endpoint/deepseek-v4-flash' <<< "$out"; then
        pass
    else
        fail "expected all three my-endpoint models in $mode mode, got: ${out:-<empty>}"
    fi
done

echo
echo "Passed: $PASS, Failed: $FAIL"
[ "$FAIL" -eq 0 ]
