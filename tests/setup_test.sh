#!/bin/bash
# Regression tests for setup.sh flags, stow.toml parsing, and kilo configs.
# Run: bash tests/setup_test.sh

set -u
PASS=0 FAIL=0

pass() { PASS=$((PASS+1)); echo "  PASS"; }
fail() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }

STOW_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "=== Setup Script Tests ==="
echo

# --- Default invocation prints help ---
echo "--- DEFAULT PRINTS HELP ---"
out="$("$STOW_DIR/setup.sh" 2>&1)"
if [[ "$out" == *"Usage: setup.sh"* ]]; then
    pass
else
    fail "expected usage text, got: $out"
fi

# --- Unknown flag fails ---
echo "--- UNKNOWN FLAG FAILS ---"
if "$STOW_DIR/setup.sh" --does-not-exist >/dev/null 2>&1; then
    fail "unknown option should exit non-zero"
else
    pass
fi

# --- stow.toml parses all packages with correct targets ---
echo "--- STOW.TOML PARSE ---"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
# setup.sh prepends $HOME/.local/bin to PATH, so stubs there intercept
# stow/sudo without touching the real system.
mkdir -p "$TMP/home/.local/bin"
cat > "$TMP/home/.local/bin/stow" <<'EOF'
#!/bin/bash
echo "STOW $*"
EOF
cat > "$TMP/home/.local/bin/sudo" <<'EOF'
#!/bin/bash
echo "SUDO $*"
EOF
chmod +x "$TMP/home/.local/bin/stow" "$TMP/home/.local/bin/sudo"
out="$(HOME="$TMP/home" bash "$STOW_DIR/setup.sh" --stow 2>&1)"
for pkg in bash nvim tmux vim fontconfig fcitx5 zathura kde autostart \
           plasma_shutdown_fix xprofile kilo colors_kde quickshell sddm; do
    if [[ "$out" == *"stow $pkg ->"* ]]; then
        pass
    else
        fail "missing stow entry for $pkg"
    fi
done
if [[ "$out" == *"stow sddm -> /etc"* && "$out" == *"SUDO stow"* ]]; then
    pass
else
    fail "sddm should stow into /etc with sudo"
fi
if [[ "$out" == *"--ignore=^kde(/.*)?\$"* && "$out" == *'--ignore=^\.pytest_cache(/.*)?$'* ]]; then
    pass
else
    fail "stow.toml ignore patterns not passed to stow"
fi

# --- Project kilo2.jsonc has V2 permissions + MCP, no legacy keys ---
echo "--- PROJECT KILO2.JSONC ---"
proj="$STOW_DIR/kilo2.jsonc"
if grep -Fq '"permissions": [' "$proj" && \
   grep -Fq '"action": "bash", "resource": "git push *", "effect": "deny"' "$proj" && \
   grep -Fq '"servers": {' "$proj" && ! grep -q '"provider"' "$proj" && \
   ! grep -q '"snapshots"' "$proj" && ! grep -q '"permission":' "$proj"; then
    pass
else
    fail "project kilo.jsonc must define V2 permissions/MCP and omit legacy keys"
fi

# --- Global kilo2 config has V2 permissions, env refs, and all three models ---
echo "--- GLOBAL KILO2.JSONC ---"
glob="$STOW_DIR/kilo/.config/kilo2/kilo2.jsonc"
if grep -Fq '"permissions": [' "$glob" && grep -Fq '"providers": {' "$glob" && \
   grep -Fq '"{env:INF_URL}"' "$glob" && grep -Fq '"{env:INF_KEY}"' "$glob" && \
   grep -q '"glm-5.3-flash"' "$glob" && grep -q '"qwen3.6-35b"' "$glob" && \
   grep -q '"deepseek-v4-flash"' "$glob" && \
   grep -Fq '"action": "bash", "resource": "git push *", "effect": "deny"' "$glob"; then
    pass
else
    fail "global kilo2.jsonc must have V2 permissions, env refs, and models"
fi

# --- Release config name symlink + KILO_USE_RELEASE_CONFIG exported ---
echo "--- KILO RELEASE CONFIG ---"
if [ -L "$STOW_DIR/kilo/.config/kilo2/kilo.jsonc" ] && \
   [ "$(readlink "$STOW_DIR/kilo/.config/kilo2/kilo.jsonc")" = "kilo2.jsonc" ] && \
   grep -Fq 'export KILO_USE_RELEASE_CONFIG=1' "$STOW_DIR/bash/.bashrc" && \
   grep -Fq 'export KILO_USE_RELEASE_CONFIG=1' "$STOW_DIR/bash/.profile"; then
    pass
else
    fail "kilo.jsonc must link to kilo2.jsonc and KILO_USE_RELEASE_CONFIG=1 must be exported"
fi

echo
echo "Passed: $PASS, Failed: $FAIL"
[ "$FAIL" -eq 0 ]
