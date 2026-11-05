function reload_theme
    set -gx STARSHIP_CONFIG ~/dev/dotfiles/starship/starship-terminal.toml
    source ~/dev/dotfiles/fish/themes/poimandres_storm.theme
    echo "Theme reloaded: terminal prompt, Poimandres Storm syntax"
end
