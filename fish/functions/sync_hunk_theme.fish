function sync_hunk_theme
    mkdir -p ~/.config/hunk
    ln -sf ~/dev/dotfiles/hunk/config-terminal.toml ~/.config/hunk/config.toml
end
