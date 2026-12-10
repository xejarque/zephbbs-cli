#!/bin/sh
# Installs ZBBS (and Bun, if missing) for the current user, on macOS and Linux.
#   curl -fsSL https://raw.githubusercontent.com/xejarque/zephbbs-cli/main/install.sh | sh
set -eu

TARBALL="${ZBBS_TARBALL:-https://github.com/xejarque/zephbbs-cli/archive/refs/heads/main.tar.gz}"
INSTALL_DIR="${ZBBS_HOME:-$HOME/.zbbs}"
BIN_DIR="$HOME/.local/bin"

say() { printf '\033[32m▸\033[0m %s\n' "$1"; }
fail() { printf '\033[31m✗ %s\033[0m\n' "$1" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || fail "Falta '$1'. Instálalo y vuelve a ejecutar el instalador."; }

find_bun() {
  command -v bun 2>/dev/null && return
  [ -x "$HOME/.bun/bin/bun" ] && echo "$HOME/.bun/bin/bun"
}

ensure_bun() {
  BUN="$(find_bun || true)"
  [ -n "$BUN" ] && return
  say "Instalando Bun (el motor que ejecuta ZBBS)…"
  need bash
  need unzip
  curl -fsSL https://bun.sh/install | bash >/dev/null || fail "No se pudo instalar Bun."
  BUN="$(find_bun || true)"
  [ -n "$BUN" ] || fail "Bun se instaló pero no lo encuentro."
}

# Builds in a temporary directory, so a failed update leaves the previous version working.
install_app() {
  work="$(mktemp -d)"
  trap 'rm -rf "$work"' EXIT
  say "Descargando ZBBS…"
  mkdir "$work/app"
  curl -fsSL "$TARBALL" -o "$work/zbbs.tar.gz" || fail "No se pudo descargar ZBBS."
  tar -xzf "$work/zbbs.tar.gz" -C "$work/app" --strip-components=1
  say "Instalando dependencias…"
  (cd "$work/app/apps/tui" && "$BUN" install --frozen-lockfile --production >/dev/null) ||
    fail "No se pudieron instalar las dependencias."
  mkdir -p "$INSTALL_DIR"
  rm -rf "$INSTALL_DIR/app"
  mv "$work/app" "$INSTALL_DIR/app"
}

install_command() {
  mkdir -p "$BIN_DIR"
  cat >"$BIN_DIR/zbbs" <<LAUNCHER
#!/bin/sh
exec "$BUN" "$INSTALL_DIR/app/apps/tui/src/main.ts" "\$@"
LAUNCHER
  chmod +x "$BIN_DIR/zbbs"
}

# Adds BIN_DIR to the shell profile when the terminal would not find the command.
ensure_path() {
  case ":$PATH:" in *":$BIN_DIR:"*) return ;; esac
  case "${SHELL:-}" in
    */zsh) profile="$HOME/.zshrc" ;;
    */bash) profile="$HOME/.bashrc"; [ "$(uname)" = Darwin ] && profile="$HOME/.bash_profile" ;;
    *) profile="$HOME/.profile" ;;
  esac
  line='export PATH="$HOME/.local/bin:$PATH"'
  grep -qsF "$line" "$profile" || printf '\n# ZBBS\n%s\n' "$line" >>"$profile"
  NEW_TERMINAL=1
}

main() {
  need curl
  need tar
  NEW_TERMINAL=0
  ensure_bun
  install_app
  install_command
  ensure_path
  say "¡Listo!"
  [ "$NEW_TERMINAL" = 1 ] && say "Abre una terminal nueva y después:"
  printf '\n    zbbs --mock   # probar sin radio\n    zbbs          # conectar\n\n'
}

# Everything runs from here, so a half-downloaded script does nothing.
main
