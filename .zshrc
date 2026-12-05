# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"
plugins=(git)
source "$ZSH/oh-my-zsh.sh"

# ZSH Autosuggestions
source "${HOMEBREW_PREFIX}/share/zsh-autosuggestions/zsh-autosuggestions.zsh"

# NVM
export NVM_DIR="$HOME/.nvm"
[ -s "${HOMEBREW_PREFIX}/opt/nvm/nvm.sh" ] && source "${HOMEBREW_PREFIX}/opt/nvm/nvm.sh"
[ -s "${HOMEBREW_PREFIX}/opt/nvm/etc/bash_completion.d/nvm" ] && source "${HOMEBREW_PREFIX}/opt/nvm/etc/bash_completion.d/nvm"

# PATH
export PATH="$HOME/.local/bin:$PATH"

# Obsidian vaults
# All vaults live in one folder; every subfolder is a vault.
OBSIDIAN_VAULTS="$HOME/Library/Mobile Documents/iCloud~md~obsidian/Documents"
# Named directories: `cd ~vault`, tab-completion (`~vault/03<TAB>`), and the
# prompt abbreviates the long iCloud path to `~vault` / `~uop`.
hash -d vault="$OBSIDIAN_VAULTS/Personal"
hash -d uop="$OBSIDIAN_VAULTS/UoPeople"
# `vault [name]` jumps to a vault (case-insensitive); defaults to Personal.
#   vault    vault uopeople    vault cargurus
vault() {
  setopt local_options extended_glob
  local match=("$OBSIDIAN_VAULTS"/(#i)"${1:-Personal}"(/N))
  if (( ${#match} == 0 )); then
    echo "vault: no vault named '$1' (try: $(ls "$OBSIDIAN_VAULTS" | tr '\n' ' '))" >&2
    return 1
  fi
  cd "${match[1]}"
}
# Tab-complete vault names.
_vault() { local vaults=("$OBSIDIAN_VAULTS"/*(/N:t)); _wanted vaults expl vault compadd -a vaults }
compdef _vault vault

# Local overrides (not tracked in dotfiles)
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"

# Starship prompt (keep last)
eval "$(starship init zsh)"
