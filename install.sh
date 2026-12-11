#!/usr/bin/env bash
# Thai Terminal Kit v2.0 installer for macOS, Linux, and WSL
# Installs Geist Mono + Anuphan Terminal (SIL OFL 1.1) and optional Zsh Thai Backspace widget.
#
# Usage:
#   ./install.sh
#   curl -fsSL https://raw.githubusercontent.com/natha-i96/thai-terminal-kit/main/install.sh | bash

set -euo pipefail

REPO_ZIP="https://github.com/natha-i96/thai-terminal-kit/archive/refs/heads/main.zip"
SKIP_ZSH=0
SKIP_GIT=0

for arg in "$@"; do
  case "$arg" in
    --skip-zsh) SKIP_ZSH=1 ;;
    --skip-git) SKIP_GIT=1 ;;
    -h|--help)
      echo "Usage: $0 [--skip-zsh] [--skip-git]"
      exit 0
      ;;
  esac
done

echo ""
echo "=== Thai Terminal Kit Installer (macOS / Linux / WSL) ==="
echo "Fonts: Geist Mono + Anuphan Terminal (SIL OFL 1.1)"
echo ""

CLEANUP_DIR=""
cleanup() {
  if [[ -n "$CLEANUP_DIR" && -d "$CLEANUP_DIR" ]]; then
    rm -rf "$CLEANUP_DIR"
  fi
}
trap cleanup EXIT

SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

if [[ -n "$SCRIPT_DIR" && -d "$SCRIPT_DIR/fonts/AnuphanTerminal" ]]; then
  ROOT_DIR="$SCRIPT_DIR"
else
  echo "[1/3] Downloading thai-terminal-kit from GitHub..."
  CLEANUP_DIR="$(mktemp -d)"
  curl -fsSL "$REPO_ZIP" -o "$CLEANUP_DIR/kit.zip"
  unzip -qo "$CLEANUP_DIR/kit.zip" -d "$CLEANUP_DIR"
  ROOT_DIR="$CLEANUP_DIR/thai-terminal-kit-main"
fi

# 1. Install fonts per-user
OS="$(uname -s)"
if [[ "$OS" == "Darwin" ]]; then
  FONT_DIR="$HOME/Library/Fonts"
else
  FONT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/thai-terminal-kit"
fi
mkdir -p "$FONT_DIR"

echo "[2/3] Installing fonts into $FONT_DIR ..."
cp -f "$ROOT_DIR"/fonts/AnuphanTerminal/*.ttf "$FONT_DIR/"
cp -f "$ROOT_DIR"/fonts/GeistMono/*.ttf "$FONT_DIR/"

if [[ "$OS" != "Darwin" ]] && command -v fc-cache >/dev/null 2>&1; then
  fc-cache -f "$FONT_DIR" >/dev/null 2>&1 || true
fi
echo "      Installed Geist Mono + Anuphan Terminal."

# 2. Configure Git UTF-8
if [[ "$SKIP_GIT" -eq 0 ]] && command -v git >/dev/null 2>&1; then
  git config --global core.quotepath false
  git config --global i18n.commitEncoding utf-8
  git config --global i18n.logOutputEncoding utf-8
  echo "      Configured Git UTF-8 (core.quotepath=false, commit/log=utf-8)."
fi

# 3. Optional Zsh Thai Backspace widget (deletes one Thai combining mark per Backspace instead of whole cluster)
if [[ "$SKIP_ZSH" -eq 0 && -n "${HOME:-}" ]]; then
  ZSHRC="$HOME/.zshrc"
  if [[ -f "$ZSHRC" || "${SHELL:-}" == *"zsh" ]]; then
    echo "[3/3] Adding Zsh Thai Backspace widget to $ZSHRC ..."
    START_MARKER="# >>> thai-terminal-kit >>>"
    END_MARKER="# <<< thai-terminal-kit <<<"
    WIDGET_BLOCK=$(cat <<'EOF'
# >>> thai-terminal-kit >>>
# Delete one Thai combining mark (U+0E31, U+0E34-U+0E3A, U+0E47-U+0E4E) per Backspace in Zsh
_thai_backward_delete_char() {
  if [[ -n "$LBUFFER" ]]; then
    local last="${LBUFFER[-1]}"
    if [[ "$last" =~ $'[\u0e31\u0e34-\u0e3a\u0e47-\u0e4e]' ]]; then
      LBUFFER="${LBUFFER[1,-2]}"
      return
    fi
  fi
  zle .backward-delete-char
}
zle -N backward-delete-char _thai_backward_delete_char
export LANG="${LANG:-en_US.UTF-8}"
export LESSCHARSET="${LESSCHARSET:-utf-8}"
export PYTHONUTF8="${PYTHONUTF8:-1}"
# <<< thai-terminal-kit <<<
EOF
)
    touch "$ZSHRC"
    if grep -qF "$START_MARKER" "$ZSHRC"; then
      python3 - "$ZSHRC" "$START_MARKER" "$END_MARKER" "$WIDGET_BLOCK" <<'PY'
import re, sys
path, start, end, block = sys.argv[1:5]
txt = open(path, encoding="utf-8").read()
pat = re.escape(start) + r".*?" + re.escape(end)
txt = re.sub(pat, lambda _: block, txt, flags=re.S)
open(path, "w", encoding="utf-8").write(txt)
PY
    else
      printf "\n%s\n" "$WIDGET_BLOCK" >> "$ZSHRC"
    fi
    echo "      Updated $ZSHRC (run 'source ~/.zshrc' to activate)."
  else
    echo "[3/3] ~/.zshrc not found (skipped Zsh widget)."
  fi
fi

echo ""
echo "Done! Next step: set your terminal font to 'Geist Mono' with fallback 'Anuphan Terminal' (line-height ~1.45):"
echo "  - VS Code / Cursor: \"terminal.integrated.fontFamily\": \"'Geist Mono', 'Anuphan Terminal'\""
echo "  - WezTerm:          wezterm.font_with_fallback({ 'Geist Mono', 'Anuphan Terminal' })"
echo "  - Ghostty:          font-family = \"Geist Mono\" / font-family = \"Anuphan Terminal\""
echo "  - iTerm2:           Font = Geist Mono, Non-ASCII Font = Anuphan Terminal"
echo ""
