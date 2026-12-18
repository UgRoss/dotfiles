#!/bin/zsh
# macOS preferences as code. Safe to re-run.
# Some changes only apply after logging out and back in.

set -euo pipefail

echo "Applying macOS defaults..."

# --- Finder ---
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"   # list view
defaults write com.apple.finder NewWindowTarget -string "PfHm"        # new windows open Home
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowStatusBar -bool true
defaults write com.apple.finder AppleShowAllFiles -bool true          # show hidden files
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"   # search the current folder

# Don't litter USB drives and network shares with .DS_Store files
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true

# --- Global UI and text ---
defaults write NSGlobalDomain AppleShowAllExtensions -bool true
defaults write NSGlobalDomain AppleShowScrollBars -string "Always"
defaults write NSGlobalDomain AppleInterfaceStyleSwitchesAutomatically -bool true  # auto light/dark
defaults write NSGlobalDomain AppleEnableSwipeNavigateWithScrolls -bool false      # no swipe back/forward

# Straight quotes and plain dashes, so pasted code doesn't break.
# Press-and-hold stays on: it's needed for Spanish accents (ñ, á).
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false

# --- Dock and Mission Control ---
defaults write com.apple.dock tilesize -int 43
defaults write com.apple.dock mineffect -string "scale"
defaults write com.apple.dock mru-spaces -bool false          # don't reorder Spaces by recent use
defaults write com.apple.dock wvous-br-corner -int 14         # bottom-right hot corner: Quick Note
defaults write com.apple.dock wvous-br-modifier -int 0

# --- Window tiling ---
defaults write com.apple.WindowManager EnableTiledWindowMargins -bool false

# --- Menu bar clock ---
defaults write com.apple.menuextra.clock Show24Hour -bool true
defaults write com.apple.menuextra.clock ShowDayOfWeek -bool true

# --- Screenshots ---
mkdir -p "$HOME/Screenshots"
defaults write com.apple.screencapture location -string "$HOME/Screenshots"

# Restart affected apps so changes take effect
for app in Dock Finder SystemUIServer; do
  killall "$app" &>/dev/null || true
done

echo "Done. Some changes need a logout to apply."
