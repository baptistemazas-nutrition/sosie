#!/bin/bash
installer_sosie() {
  local archive="${SOSIE_ARCHIVE:-https://github.com/baptistemazas-nutrition/sosie/archive/refs/heads/main.zip}"
  local base="$HOME/Library/Application Support/Sosie"
  local tmp
  echo "Sosie : téléchargement de la dernière version…"
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/sosie.XXXXXX")" || return 1
  if [ -f "$archive" ]; then
    cp "$archive" "$tmp/sosie.zip" || return 1
  elif ! curl -fsSL --retry 2 --connect-timeout 20 --max-time 600 -o "$tmp/sosie.zip" "$archive"; then
    echo "✗ Téléchargement impossible : vérifie ta connexion Internet, puis recommence."
    return 1
  fi
  ditto -x -k "$tmp/sosie.zip" "$tmp" || return 1
  if [ ! -f "$tmp/sosie-main/Installer Sosie.command" ]; then
    echo "✗ Archive de Sosie incomplète : recommence dans quelques minutes."
    return 1
  fi
  mkdir -p "$base" || return 1
  rm -rf "$base/sosie-main.ancien"
  if [ -d "$base/sosie-main" ]; then
    mv "$base/sosie-main" "$base/sosie-main.ancien" || return 1
  fi
  mv "$tmp/sosie-main" "$base/sosie-main" || return 1
  rm -rf "$base/sosie-main.ancien" "$tmp"
  if { : < /dev/tty; } 2>/dev/null; then
    bash "$base/sosie-main/Installer Sosie.command" < /dev/tty
  else
    bash "$base/sosie-main/Installer Sosie.command"
  fi
}
installer_sosie "$@"
