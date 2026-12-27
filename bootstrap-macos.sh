#!/usr/bin/env bash
# Richtet einen Mac ein. Kann mehrfach laufen: Vorhandene Dateien werden vor
# dem Ersetzen gesichert, Homebrew-Pakete nicht angehoben, nichts deinstalliert.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
DOTFILES="$REPO_DIR/dotfiles"
STAMP="$(date +%Y%m%d-%H%M%S)"
# shellcheck disable=SC2016  # soll woertlich in ~/.zprofile stehen
SHIMS_LINE='export PATH="$HOME/.local/share/mise/shims:$PATH"'

yellow() { printf "\033[33m%s\033[0m\n" "$*"; }
blue() { printf "\033[34m%s\033[0m\n" "$*"; }
green() { printf "\033[32m%s\033[0m\n" "$*"; }

# Sichert eine vorhandene Datei nur fuer den eigenen Benutzer lesbar.
backup() {
  [ -e "$1" ] || return 0
  cp -pL "$1" "$1.bak-$STAMP"
  chmod 600 "$1.bak-$STAMP"
  yellow "Gesichert: $1.bak-$STAMP"
}

# Symlink ins Repo, eine vorhandene eigene Datei wird gesichert.
link() {
  local source="$1" target="$2"
  mkdir -p "$(dirname "$target")"
  if [ "$(readlink "$target" 2>/dev/null || true)" = "$source" ]; then
    return 0
  fi
  backup "$target"
  ln -sfn "$source" "$target"
  green "Verlinkt: $target"
}

clone_or_update() {
  local url="$1" dir="$2"
  if [ -d "$dir/.git" ]; then
    git -C "$dir" pull --ff-only --quiet || yellow "Nicht aktualisiert: $dir"
  else
    git clone --depth=1 --quiet "$url" "$dir"
  fi
}

blue "Homebrew"
if ! xcode-select -p >/dev/null 2>&1; then
  xcode-select --install || true
  yellow "Command Line Tools fertig installieren, danach das Skript erneut starten."
  exit 1
fi
if ! command -v brew >/dev/null 2>&1 && [ ! -x /opt/homebrew/bin/brew ]; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
command -v brew >/dev/null 2>&1 || eval "$(/opt/homebrew/bin/brew shellenv)"
brew bundle install --no-upgrade --file="$REPO_DIR/Brewfile"

blue "Git"
git config --global core.autocrlf false
git config --global core.eol lf
git config --global core.safecrlf warn

blue "mise und Werkzeuge"
link "$DOTFILES/mise/config.toml" "$HOME/.config/mise/config.toml"
link "$DOTFILES/mise/mise.lock" "$HOME/.config/mise/mise.lock"
# Aus $HOME, damit keine Projektkonfiguration mitwirkt.
(cd "$HOME" && mise install --locked)

blue "Shell"
export ZSH="$HOME/.oh-my-zsh"
if [ ! -d "$ZSH" ]; then
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi
clone_or_update https://github.com/zsh-users/zsh-autosuggestions "$ZSH/custom/plugins/zsh-autosuggestions"
clone_or_update https://github.com/zsh-users/zsh-syntax-highlighting "$ZSH/custom/plugins/zsh-syntax-highlighting"
clone_or_update https://github.com/romkatv/powerlevel10k.git "$ZSH/custom/themes/powerlevel10k"

# Kopie statt Symlink: Installer haengen gern Zeilen an ~/.zshrc an, die sonst
# im oeffentlichen Repo landen wuerden.
if ! cmp -s "$DOTFILES/.zshrc" "$HOME/.zshrc"; then
  backup "$HOME/.zshrc"
  cp "$DOTFILES/.zshrc" "$HOME/.zshrc"
  yellow "$HOME/.zshrc ersetzt. Eigene Zeilen aus der Sicherung gehoeren nach ~/.zshrc.local."
fi
[ -f "$HOME/.p10k.zsh" ] || cp "$DOTFILES/.p10k.zsh" "$HOME/.p10k.zsh"

# Login-Shells ohne ~/.zshrc, zum Beispiel aus GUI-Programmen gestartet.
if ! grep -qsF "$SHIMS_LINE" "$HOME/.zprofile"; then
  backup "$HOME/.zprofile"
  if ! grep -qsF 'brew shellenv' "$HOME/.zprofile"; then
    # shellcheck disable=SC2016
    printf '%s\n' 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> "$HOME/.zprofile"
  fi
  printf '\n%s\n%s\n' '# mise-Shims vor Homebrew' "$SHIMS_LINE" >> "$HOME/.zprofile"
fi

if [ "$(basename "$SHELL")" != "zsh" ]; then
  chsh -s /bin/zsh || true
fi

blue "VS Code"
VSCODE_TARGET="$HOME/Library/Application Support/Code/User/settings.json"
mkdir -p "$(dirname "$VSCODE_TARGET")"
if [ -f "$VSCODE_TARGET" ]; then
  tmp_settings="$(mktemp)"
  if jq -s '.[0] * .[1]' "$VSCODE_TARGET" "$DOTFILES/vscode/settings.json" > "$tmp_settings"; then
    if ! cmp -s "$tmp_settings" "$VSCODE_TARGET"; then
      backup "$VSCODE_TARGET"
      cat "$tmp_settings" > "$VSCODE_TARGET"
    fi
  else
    yellow "VS-Code-Einstellungen enthalten Kommentare oder Fehler, bitte von Hand ergaenzen."
  fi
  rm -f "$tmp_settings"
else
  cp "$DOTFILES/vscode/settings.json" "$VSCODE_TARGET"
fi

green "Fertig. Neues Terminal oeffnen und mit 'mise ls' pruefen."
