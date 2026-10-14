#!/bin/bash
set -e

DOTFILES="$HOME/dev/dotfiles"

# Helper: symlink a directory, backing up any existing non-symlink
link_dir() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [ -L "$dest" ]; then
    rm "$dest"
  elif [ -d "$dest" ]; then
    echo "  Backing up existing $dest to ${dest}.bak"
    mv "$dest" "${dest}.bak"
  fi
  ln -s "$src" "$dest"
  echo "  $dest -> $src"
}

# Helper: symlink a file, backing up any existing non-symlink
link_file() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [ -L "$dest" ]; then
    rm "$dest"
  elif [ -f "$dest" ]; then
    echo "  Backing up existing $dest to ${dest}.bak"
    mv "$dest" "${dest}.bak"
  fi
  ln -s "$src" "$dest"
  echo "  $dest -> $src"
}

echo "Linking dotfiles..."

# Directory symlinks into ~/.config/
link_dir "$DOTFILES/fish"     "$HOME/.config/fish"
link_dir "$DOTFILES/nvim"     "$HOME/.config/nvim"
link_dir "$DOTFILES/ghostty"  "$HOME/.config/ghostty"
link_dir "$DOTFILES/skhd"     "$HOME/.config/skhd"
link_dir "$DOTFILES/yabai"    "$HOME/.config/yabai"
link_dir "$DOTFILES/glow"     "$HOME/Library/Preferences/glow"
if defaults read -g AppleInterfaceStyle &>/dev/null; then
  link_file "$DOTFILES/hunk/config-dark.toml" "$HOME/.config/hunk/config.toml"
else
  link_file "$DOTFILES/hunk/config-storm.toml" "$HOME/.config/hunk/config.toml"
fi

# Pi coding agent
link_dir "$DOTFILES/pi/themes"     "$HOME/.pi/agent/themes"
link_dir "$DOTFILES/pi/extensions" "$HOME/.pi/agent/extensions"
link_file "$DOTFILES/pi/settings.json" "$HOME/.pi/agent/settings.json"

# Global Pi skills. Link individual skills so package-managed skills can coexist.
for skill in "$DOTFILES"/pi/skills/*; do
  [ -d "$skill" ] || continue
  link_dir "$skill" "$HOME/.pi/agent/skills/$(basename "$skill")"
done

# Project-local Pi config
if [ -d "$HOME/dev/app-bb" ]; then
  link_file "$DOTFILES/pi/projects/app-bb/APPEND_SYSTEM.md" "$HOME/dev/app-bb/.pi/APPEND_SYSTEM.md"
fi

# Project-local agent skills and shim stash for app-bb, kept out of the repo
if [ -d "$HOME/dev/app-bb/.git" ]; then
  link_dir "$DOTFILES/agent-skills/app-bb/shim"  "$HOME/dev/app-bb/.agents/skills/shim"
  link_dir "$DOTFILES/agent-skills/app-bb/shims" "$HOME/dev/app-bb/.agents/shims"
  for pattern in '.agents/skills/shim' '.agents/shims'; do
    grep -qxF "$pattern" "$HOME/dev/app-bb/.git/info/exclude" || echo "$pattern" >> "$HOME/dev/app-bb/.git/info/exclude"
  done
fi

# Shim skill, shared with Claude Code and Codex through ~/.agents/skills
link_dir "$DOTFILES/agent-skills/app-bb/shim" "$HOME/.agents/skills/shim"
link_dir "../../.agents/skills/shim" "$HOME/.claude/skills/shim"
link_dir "../../.agents/skills/shim" "$HOME/.codex/skills/shim"

# Hammerspoon lives in ~/
link_dir "$DOTFILES/hammerspoon" "$HOME/.hammerspoon"

# Individual file symlinks
link_file "$DOTFILES/git/.gitconfig"        "$HOME/.gitconfig"
link_file "$DOTFILES/git/.gitignore_global" "$HOME/.gitignore_global"
link_file "$DOTFILES/git/.gitalias.txt"     "$HOME/.gitalias.txt"
link_file "$DOTFILES/tmux/.tmux.conf"       "$HOME/.tmux.conf"
link_file "$DOTFILES/starship/starship.toml" "$HOME/.config/starship.toml"
link_file "$DOTFILES/gh/config.yml"         "$HOME/.config/gh/config.yml"
link_file "$DOTFILES/herdr/config.toml"     "$HOME/.config/herdr/config.toml"

echo "Done!"
