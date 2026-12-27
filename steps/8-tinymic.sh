set -euo pipefail

app=/Applications/TinyMic.app/Contents/MacOS/TinyMic
model="$HOME/.cache/cohere-metal/nano-q8q4"
has_model() {
    local file
    for file in weights.bin index.json vocab.json alignment.json; do
        [ -s "$model/$file" ] || return 1
    done
}

install_tinymic() (
    eval "$(/opt/homebrew/bin/brew shellenv)"
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    git clone --depth 1 https://github.com/srav001/tiny-mic.git "$work/tiny-mic"
    cd "$work/tiny-mic"

    if ! has_model; then
        swift package --force-resolved-versions resolve
        tools=.build/checkouts/cohere-metal/tools
        if [ ! -x /opt/homebrew/bin/python3.12 ]; then brew install python@3.12; fi
        python3.12 -m venv "$work/env"
        "$work/env/bin/pip" install -r "$tools/requirements.txt"
        "$work/env/bin/python" "$tools/export.py" --encoder-quant q8 --decoder-quant q4 --out "$work/model"
        mkdir -p "$model"
        mv "$work/model/"* "$model/"
    fi

    if [ ! -x "$app" ]; then scripts/install.sh; fi
)

if [ ! -x "$app" ] || ! has_model; then install_tinymic; fi
[ -x "$app" ] || { echo "TinyMic was not installed at $app" >&2; exit 1; }
bash macos/login-app.sh com.srav001.tinymic
