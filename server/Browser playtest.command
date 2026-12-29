#!/bin/sh
set -eu
cd "$(dirname "$0")"
export PATH="$HOME/.local/node/bin:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
if ! command -v node >/dev/null 2>&1; then
  printf '%s\n' 'The optional browser launcher needs Node.js 22 or newer. The desktop game runs on its own.'
  exit 1
fi
exec node start.mjs --choose --launch
