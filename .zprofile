# The following lines were added by Docker Desktop to add commands to your PATH.
export PATH="$PATH:/Users/rugryniuk/.docker/bin"
# End of Docker Desktop section.

# Homebrew (sets HOMEBREW_PREFIX and updates PATH)
eval "$(/opt/homebrew/bin/brew shellenv)"

# Obsidian CLI — requires "Enable Command Line Interface" in Settings → General
export PATH="$PATH:/Applications/Obsidian.app/Contents/MacOS"

# mise shims, so non-interactive login shells and IDEs find the right tools
eval "$(mise activate zsh --shims)"
