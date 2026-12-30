#!/usr/bin/env bash
# Installs the command-line tools in a Linux cloud session, where Rokit's own
# downloads are blocked. On a PC use `rokit install` instead.
# Every file is pinned by version and checked against a known SHA-256.
set -euo pipefail

BIN="${BIN:-$HOME/.local/bin}"
GH=https://github.com
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$BIN"

# program | version to look for | URL | SHA-256
TOOLS="
rojo|7.8.1|$GH/rojo-rbx/rojo/releases/download/v7.8.1/rojo-7.8.1-linux-x86_64.zip|4d451aa970f3c5f2bd28382fab7998c4e4e15c2090ba5dbd59b807d6eeacd863
lune|0.11.2|$GH/lune-org/lune/releases/download/v0.11.2/lune-0.11.2-linux-x86_64.zip|319d7ffaca3a0c18ce3bea918f05a9c4d92baec66b9dde4b497d528bdead6b7e
selene|0.33.0|$GH/Kampfkarren/selene/releases/download/0.33.0/selene-0.33.0-linux.zip|713a9c35758e51ca008a00f6fdc2bdfe36504a04212f06e63013fa5a6fe41168
stylua|2.7.0|$GH/JohnnyMorganz/StyLua/releases/download/v2.7.0/stylua-linux-x86_64.zip|0614b17b21f02f8ac6f39723c5a2f1920c3421ecefa4e5a79e0e7a871d821849
luau-lsp|1.71.0|$GH/JohnnyMorganz/luau-lsp/releases/download/1.71.0/luau-lsp-linux-x86_64.zip|8da6ed202c577bca5907ba40d43eb8f50c8807f427a866622c8831fdc11418c2
wally|0.3.2|$GH/UpliftGames/wally/releases/download/v0.3.2/wally-v0.3.2-linux.zip|21fdbb53dfee397fd21ca7fdd208db65cff0f87f0fd045cdb594b951981bd73f
"

install_tool() {
  local name="$1" version="$2" url="$3" sum="$4"
  if "$BIN/$name" --version 2>/dev/null | grep -qF "$version"; then
    echo "$name $version is already installed"
    return
  fi
  mkdir "$WORK/$name"
  curl -fsSL --retry 3 --max-time 120 -o "$WORK/$name.zip" "$url"
  echo "$sum  $WORK/$name.zip" | sha256sum --check --quiet
  unzip -qo "$WORK/$name.zip" "$name" -d "$WORK/$name"
  install -m 755 "$WORK/$name/$name" "$BIN/$name"
  echo "$name $version installed"
}

jobs=()
while IFS='|' read -r name version url sum; do
  [ -n "$name" ] || continue
  install_tool "$name" "$version" "$url" "$sum" &
  jobs+=($!)
done <<<"$TOOLS"
for job in "${jobs[@]}"; do wait "$job"; done

case ":$PATH:" in
  *":$BIN:"*) ;;
  *) echo "Add $BIN to PATH to use them." ;;
esac
