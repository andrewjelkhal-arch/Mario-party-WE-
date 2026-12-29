#!/bin/bash
set -eu
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
if ! command -v node >/dev/null 2>&1; then
  printf '%s\n' 'The optional browser launcher needs Node.js. The desktop game runs on its own.'
  exit 1
fi
printf '\n   CAPITALIST PARTY    /    PRIVATE BROWSER PLAYTEST\n\n'
printf '   1. Just this Mac\n'
ips=(127.0.0.1)
while IFS= read -r ip; do
  case "$ip" in
    [0-9]*.*)
      ips+=("$ip")
      printf '   %s. Trusted network at %s\n' "${#ips[@]}" "$ip"
      ;;
  esac
done < <(node start.mjs --list)
printf '\nNetwork play lets people on that network open the page and create rooms.\n'
printf 'Choose a number, or press Return for this Mac only. '
read -r choice
choice="${choice:-1}"
case "$choice" in ''|*[!0-9]*) echo 'No server started.'; exit 1;; esac
if [ "$choice" -lt 1 ] || [ "$choice" -gt "${#ips[@]}" ]; then
  echo "No server started."
  exit 1
fi
exec node start.mjs --bind "${ips[$((choice-1))]}" --launch
