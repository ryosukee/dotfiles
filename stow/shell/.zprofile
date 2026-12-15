# The following lines were added by Docker Desktop to add commands to your PATH.
export PATH="$PATH:$HOME/.docker/bin"
# End of Docker Desktop section.

eval "$(mise activate zsh --shims)"

# zsh は ~/.profile を読まないため、Claude Code / Codex の CLI を置く ~/.local/bin をここで追加する
export PATH="$HOME/.local/bin:$PATH"
