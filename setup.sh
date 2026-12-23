#!/bin/bash
set -euo pipefail

STOW_DIR="$(cd "$(dirname "$0")" && pwd)"
STOW_CONFIG="$STOW_DIR/stow.toml"
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin"

usage() {
    cat <<'EOF'
Usage: setup.sh [OPTIONS]

With no arguments, prints this help.

Options:
  -h, --help        Show this help
  --stow            Stow packages listed in stow.toml
  --packages        Install official Arch packages with pacman
  --aur             Install AUR packages (quickshell, kdotool) via yay/paru
  --yay             Use yay (not paru) for AUR installs; implies --aur
  --all             Run --packages --aur --stow
  --config FILE     Use a different stow config (default: stow.toml)

Examples:
  ./setup.sh --stow
  ./setup.sh --packages
  ./setup.sh --packages --aur
  ./setup.sh --all
EOF
}

DO_STOW=0
DO_PACKAGES=0
DO_AUR=0
USE_YAY=0

if [ "$#" -eq 0 ]; then
    usage
    exit 0
fi

while [ "$#" -gt 0 ]; do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        --stow) DO_STOW=1 ;;
        --packages) DO_PACKAGES=1 ;;
        --aur) DO_AUR=1 ;;
        --yay) DO_AUR=1; USE_YAY=1 ;;
        --all) DO_STOW=1; DO_PACKAGES=1; DO_AUR=1 ;;
        --config)
            [ "$#" -ge 2 ] || { echo "ERROR: --config requires a path"; exit 1; }
            STOW_CONFIG="$2"
            shift
            ;;
        --config=*) STOW_CONFIG="${1#*=}" ;;
        *)
            echo "ERROR: unknown option: $1"
            echo
            usage
            exit 1
            ;;
    esac
    shift
done

echo "==> dotfiles setup :: Arch Linux"
echo ""

# ── Install dependencies ──
install_official_packages() {
    echo "==> Installing system packages..."
    sudo pacman -S --needed --noconfirm \
        stow git neovim tmux alacritty \
        fzf ripgrep fd zoxide fastfetch \
        playerctl brightnessctl \
        pipewire wireplumber \
        bluez bluez-utils networkmanager nmcli \
        chafa starship go \
        qt6-quick qt6-quick3d qt6-quicktimeline qt6-svg qt6-declarative \
        qt6-wayland qt6-shadertools \
        ttf-departure-mono-nerd noto-fonts-emoji \
        fuse2 cava \
        >/dev/null 2>&1 || {
        echo "ERROR: pacman install failed. Check your network/mirrors."
        return 1
    }
}

# ── Quickshell + kdotool (AUR) ──
# kdotool is required on KDE Plasma: KWin intentionally
# does not implement the zwlr-foreign-toplevel-management-v1
# protocol (KDE bug 502647), so quickshell's native
# ToplevelManager never reports windows on KWin. kdotool
# drives KWin's scripting API over D-Bus and works for
# both Wayland-native and XWayland windows.
# (Building quickshell from source gains nothing on KDE.)
install_aur_packages() {
    local helpers=()
    if [ "$USE_YAY" = 1 ]; then
        helpers=(yay)
    else
        helpers=(paru yay)
    fi

    for pkg in quickshell kdotool; do
        if pacman -Qs "$pkg" >/dev/null 2>&1; then
            continue
        fi
        echo "==> Installing $pkg (AUR)..."
        local installed=0 helper
        for helper in "${helpers[@]}"; do
            if command -v "$helper" >/dev/null 2>&1; then
                if "$helper" -S --noconfirm "$pkg" >/dev/null 2>&1; then
                    installed=1
                    break
                fi
            fi
        done
        if [ "$installed" != 1 ]; then
            echo "WARNING: $pkg not found. Install from AUR manually:"
            echo "  paru -S $pkg  # or yay -S $pkg"
        fi
    done
}

# ── Stow helpers ──
trim() {
    local s="$1"
    s="${s#"${s%%[![:space:]]*}"}"
    s="${s%"${s##*[![:space:]]}"}"
    printf '%s' "$s"
}

# 99-no-virtual-keyboard.conf overrides EndeavourOS's
# InputMethod=qtvirtualkeyboard in 10-endeavouros.conf, which otherwise
# pops a full-screen Qt virtual keyboard over the login page.
sddm_prepare() {
    # The KDE setup wizard writes /etc/sddm.conf.d/kde_settings.conf
    # directly. That file is now tracked as 50-kde-settings.conf, and SDDM
    # reads *every* file in /etc/sddm.conf.d/ with the last-sorted one
    # winning — a stray copy sorting after 99- would silently re-enable the
    # virtual keyboard. Move it out of the drop-in directory (SDDM does not
    # filter by extension, so a .bak inside it would still be read).
    if [ -f /etc/sddm.conf.d/kde_settings.conf ] && [ ! -L /etc/sddm.conf.d/kde_settings.conf ]; then
        sudo mv /etc/sddm.conf.d/kde_settings.conf /etc/sddm.conf.kde_settings.conf.bak
        echo "  moved stray /etc/sddm.conf.d/kde_settings.conf -> /etc/sddm.conf.kde_settings.conf.bak"
    fi
}

STOWED_SDDM=0

stow_one() {
    local pkg="$1" target="$2" use_sudo="$3" ignore="$4"
    [ -d "$STOW_DIR/$pkg" ] || {
        echo "  skip $pkg (package directory missing)"
        return 0
    }

    local dest
    case "$target" in
        HOME) dest="$HOME" ;;
        /*)   dest="$target" ;;
        *)    echo "  ERROR: invalid target '$target' for $pkg"; return 1 ;;
    esac

    local -a runner=()
    local -a cmp_cmd=(cmp) rm_cmd=(rm) mv_cmd=(mv)
    if [ "$use_sudo" = 1 ]; then
        runner=(sudo)
        cmp_cmd=(sudo cmp)
        rm_cmd=(sudo rm)
        mv_cmd=(sudo mv)
    fi

    echo "  stow $pkg -> $dest"
    if [ "$pkg" = sddm ]; then
        sddm_prepare
        STOWED_SDDM=1
    fi

    # `stow` aborts the *whole* package if any target already exists as
    # a regular file instead of a symlink, so one leftover file would
    # silently skip every other file in the package. Clear those
    # targets first: identical content just becomes the symlink, and
    # anything genuinely different is moved aside rather than lost.
    # Extraneous files already in $dest (e.g. ~/.config/kilo/node_modules)
    # are untouched because they are not in the package directory.
    local rel tgt src
    while IFS= read -r rel; do
        [ -n "$rel" ] || continue
        if [ -n "$ignore" ] && [[ "$rel" =~ $ignore ]]; then
            continue
        fi
        tgt="$dest/$rel"
        src="$STOW_DIR/$pkg/$rel"
        [ -e "$tgt" ] || continue
        [ -L "$tgt" ] && continue
        if "${cmp_cmd[@]}" -s "$tgt" "$src"; then
            "${rm_cmd[@]}" -f "$tgt"
            echo "    replaced identical $tgt with symlink"
        else
            "${mv_cmd[@]}" "$tgt" "$tgt.pre-dotfiles"
            echo "    moved differing $tgt -> $tgt.pre-dotfiles"
        fi
    done < <(cd "$STOW_DIR/$pkg" && find . -type f -printf '%P\n' 2>/dev/null)

    # --no-folding: without it stow replaces a whole top-level
    # directory with a symlink to the package's copy. On a fresh
    # machine ~/.config or ~/.local does not exist yet, so
    # `stow kde` would turn ~/.config into a link to the repo and
    # `stow fcitx5` would do the same for ~/.local - taking the
    # user's real config with them. Folding off means stow always
    # creates real directories and symlinks the individual files.
    local -a stow_args=(-d "$STOW_DIR" -t "$dest" --no-folding)
    if [ "$pkg" = sddm ]; then
        stow_args+=(--restow)
    fi
    if [ -n "$ignore" ]; then
        stow_args+=(--ignore="$ignore")
    fi

    "${runner[@]}" stow "${stow_args[@]}" "$pkg" 2>/dev/null || {
        echo "  WARNING: stow $pkg failed (may already be linked)"
    }
}

stow_from_config() {
    local cfg="$1"
    local pkg="" target="HOME" use_sudo=0 ignore=""
    local line key val

    while IFS= read -r line || [ -n "$line" ]; do
        line="$(trim "${line%%#*}")"
        [ -n "$line" ] || continue
        if [[ "$line" =~ ^\[([A-Za-z0-9_.-]+)\]$ ]]; then
            local next_pkg="${BASH_REMATCH[1]}"
            [ -n "$pkg" ] && stow_one "$pkg" "$target" "$use_sudo" "$ignore"
            pkg="$next_pkg"
            target="HOME"
            use_sudo=0
            ignore=""
        elif [[ "$line" =~ ^([A-Za-z_]+)[[:space:]]*=[[:space:]]*(.*)$ ]]; then
            key="${BASH_REMATCH[1]}"
            val="$(trim "${BASH_REMATCH[2]}")"
            val="${val#\"}"; val="${val%\"}"
            val="${val#\'}"; val="${val%\'}"
            case "$key" in
                target) target="$val" ;;
                sudo)   [[ "$val" == true || "$val" == 1 ]] && use_sudo=1 || use_sudo=0 ;;
                ignore) ignore="$val" ;;
                *) echo "  WARNING: unknown key '$key' in $cfg [$pkg]" ;;
            esac
        else
            echo "  WARNING: cannot parse line in $cfg: $line"
        fi
    done < "$cfg"

    [ -n "$pkg" ] && stow_one "$pkg" "$target" "$use_sudo" "$ignore"
}

# Guards the Plasma 6.8 greeter bug: a mobile-styled Qt virtual keyboard
# scaled over the whole login page, popping up every time the password
# field took focus. The drop-in is load-bearing — SDDM's own default for
# InputMethod is "qtvirtualkeyboard" — so verify it actually took effect.
verify_sddm() {
    [ "$STOWED_SDDM" = 1 ] || return 0
    if [ -r "$STOW_DIR/lib/sddm-config.sh" ]; then
        # shellcheck source=/dev/null
        . "$STOW_DIR/lib/sddm-config.sh"
        local im
        im="$(sddm_effective_value General InputMethod)"
        if [ -n "$im" ]; then
            echo "  ERROR: SDDM's effective InputMethod is '$im' — the greeter WILL show the"
            echo "         Qt virtual keyboard over the login screen."
            echo "         Look for a file in /etc/sddm.conf.d/ that sorts after"
            echo "         99-no-virtual-keyboard.conf and sets InputMethod=."
        else
            echo "  greeter virtual keyboard: disabled (SDDM InputMethod is empty)"
        fi
    fi
}

if [ "$DO_PACKAGES" = 1 ]; then
    install_official_packages
fi

if [ "$DO_AUR" = 1 ]; then
    install_aur_packages
fi

if [ "$DO_STOW" = 1 ]; then
    [ -f "$STOW_CONFIG" ] || { echo "ERROR: stow config not found: $STOW_CONFIG"; exit 1; }
    echo ""
    echo "==> Stowing dotfiles from $STOW_CONFIG..."
    stow_from_config "$STOW_CONFIG"

    # The autostart package is stowed like the rest, so the .desktop file is a
    # symlink into the repo. Do not copy it over that symlink - that would
    # turn it into a stale regular file that no longer tracks the repo.
    mkdir -p "$HOME/.config/autostart"

    verify_sddm
fi

echo ""
echo "==> Done!"
echo "    Log out and back in, or run: quickshell"
