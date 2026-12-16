#!/usr/bin/env bash
# Install the terminal-only subset of these dotfiles on a headless Linux box (e.g. the claude-box LXC).
# No desktop, macOS or secrets: just tmux and the editor basics. Safe to re-run; an existing real file is kept as *.bak.
#
#   git clone https://github.com/jmpa-io/.dotfiles ~/.dotfiles && ~/.dotfiles/bin/install-headless.sh
set -euo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

link() {
  local src=$1 dst=$2
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] && [ ! -L "$dst" ]; then mv "$dst" "$dst.bak"; fi
  ln -sfn "$src" "$dst"
  echo "linked $dst"
}

link "$repo/.config/tmux/tmux.conf" "$HOME/.config/tmux/tmux.conf"
link "$repo/.config/tmux/time.sh" "$HOME/.config/tmux/time.sh"
link "$repo/.editorconfig" "$HOME/.editorconfig"

# tmux plugin manager + the plugins tmux.conf lists. Best effort: tmux works without them.
tpm="$HOME/.config/tmux/plugins/tpm"
if [ ! -d "$tpm" ]; then
  git clone --quiet --depth 1 https://github.com/tmux-plugins/tpm "$tpm" || echo "tpm clone failed (offline?); continuing"
fi
if [ -x "$tpm/bin/install_plugins" ]; then
  TMUX_PLUGIN_MANAGER_PATH="$HOME/.config/tmux/plugins/" "$tpm/bin/install_plugins" >/dev/null 2>&1 || echo "tmux plugin install skipped"
fi

# The dracula theme looks for a script named exactly "time_custom" (no .sh) and prints "time_custom not found!" in the
# status bar without it. Point it at our time.sh. Only when the plugin installed, so we never create its folder ourselves.
dracula_scripts="$HOME/.config/tmux/plugins/tmux/scripts"
if [ -d "$dracula_scripts" ]; then
  link "$repo/.config/tmux/time.sh" "$dracula_scripts/time_custom"
fi
