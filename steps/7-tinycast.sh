set -euo pipefail

if [ ! -d /Applications/Tinycast.app ]; then
    /opt/homebrew/bin/brew install --cask tinycast
fi

label=com.srav001.tinycast
domain="gui/$(id -u)"
agents="$HOME/Library/LaunchAgents"
plist="$agents/$label.plist"
mkdir -p "$agents"
if ! cmp -s "macos/$label.plist" "$plist"; then
    install -m 644 "macos/$label.plist" "$plist"
    if launchctl print "$domain/$label" >/dev/null 2>&1; then
        launchctl bootout "$domain/$label"
    fi
fi
if ! launchctl print "$domain/$label" >/dev/null 2>&1; then
    launchctl bootstrap "$domain" "$plist"
fi
