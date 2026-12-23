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

# --- Project kilo.jsonc has permissions + MCP, no provider/snapshots ---
echo "--- PROJECT KILO.JSONC ---"
proj="$STOW_DIR/kilo.jsonc"
if grep -q '"read": "allow"' "$proj" && grep -q '"git push\*": "deny"' "$proj" && \
   grep -q '"mcp"' "$proj" && ! grep -q '"provider"' "$proj" && ! grep -q '"snapshots"' "$proj"; then
    pass
else
    fail "project kilo.jsonc must define permissions/MCP and omit provider/snapshots"
fi

# --- Global kilo config has permissions, env refs, and all three models ---
echo "--- GLOBAL KILO.JSONC ---"
glob="$STOW_DIR/kilo/.config/kilo/kilo.jsonc"
if grep -q '"{env:INF_URL}"' "$glob" && grep -q '"{env:INF_KEY}"' "$glob" && \
   grep -q '"glm-5.3-flash"' "$glob" && grep -q '"qwen3.6-35b"' "$glob" && \
   grep -q '"deepseek-v4-flash"' "$glob" && grep -q '"git push\*": "deny"' "$glob"; then
    pass
else
    fail "global kilo.jsonc must have env refs, models, and permissions"
fi

echo
echo "Passed: $PASS, Failed: $FAIL"
[ "$FAIL" -eq 0 ]
