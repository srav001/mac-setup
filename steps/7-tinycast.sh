set -euo pipefail

if [ ! -d /Applications/Tinycast.app ]; then
    /opt/homebrew/bin/brew install --cask tinycast
fi

bash macos/login-app.sh com.srav001.tinycast
