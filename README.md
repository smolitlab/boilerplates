# Arbeitsumgebung

Setup für den privaten Mac und den Windows-Arbeitsplatz mit WSL (Ubuntu): Werkzeuge, Shell und Editor.

| Pfad | Inhalt |
|---|---|
| `bootstrap-macos.sh` | Richtet einen Mac ein |
| `bootstrap-wsl.sh` | Richtet WSL/Ubuntu ein |
| `bootstrap-windows.ps1` | Zeilenenden und VS Code unter Windows |
| `Brewfile` | Was auf dem Mac über Homebrew kommt |
| `dotfiles/mise/config.toml` | CLI-Werkzeuge mit festen Versionen |
| `dotfiles/mise/mise.lock` | Download-Adressen und Prüfsummen dazu |
| `dotfiles/.zshrc`, `dotfiles/.p10k.zsh` | Shell auf dem Mac, Prompt |
| `dotfiles/vscode/settings.json` | Gemeinsame VS-Code-Einstellungen |

Vault-Inhalte, Tokens und andere Secrets gehören nicht hierher, das Repo ist öffentlich.

## Mac einrichten

Voraussetzung ist ein Mac mit Apple Silicon.

```bash
xcode-select --install
git clone https://github.com/smolitlab/boilerplates.git ~/Code/boilerplates
~/Code/boilerplates/bootstrap-macos.sh
```

Danach ein neues Terminal öffnen und prüfen:

```bash
mise ls
sveltosctl version
```

Das Skript kann mehrfach laufen. Es sichert Dateien vor dem Ersetzen als `*.bak-<Zeitstempel>`, hebt keine Homebrew-Pakete an und deinstalliert nichts.

Was nur auf diesen Rechner gehört, etwa Tokens, kommt nach `~/.zshrc.local`:

```bash
touch ~/.zshrc.local && chmod 600 ~/.zshrc.local
```

`~/.zshrc` ist eine Kopie. Änderungen gehören nach `dotfiles/.zshrc`, danach das Skript erneut starten.

## Werkzeuge

### mise oder Homebrew

- **mise:** CLIs, deren Version zu einem Cluster oder Projekt passen muss, dazu die übrigen Entwicklungswerkzeuge.
- **Homebrew:** mise selbst, Basiswerkzeuge, Apps und Bibliotheken. Auch `az`, weil mise es auf dem Mac als Python-Paket installieren würde, und `node`, weil globale npm-Pakete und ein LaunchAgent am Homebrew-Pfad hängen.

`~/.config/mise/config.toml` und `mise.lock` sind Symlinks in dieses Repo. Es gilt also der Stand, der unter `~/Code/boilerplates` ausgecheckt ist.

### Global und je Projekt

Die globale Konfiguration gilt überall. Eine `.mise.toml` im Projekt hat Vorrang, so laufen lokal dieselben Versionen wie in der CI. Enthält sie mehr als einfache Versionen, zum Beispiel `[env]`, muss sie einmalig freigegeben werden:

```bash
mise trust ~/Code/<projekt>/.mise.toml
```

### Shims statt `mise activate`

Auf dem Mac steht `~/.local/share/mise/shims` vorn im `PATH`, gesetzt in `~/.zshrc` und `~/.zprofile`. So finden auch Skripte und Programme die Werkzeuge, die keine interaktive Shell starten. `which kubectl` zeigt deshalb den Shim, das eigentliche Programm nennt `mise which kubectl`.

LaunchAgents lesen keine Shell-Profile. Dort den vollen Pfad eintragen, etwa `/Users/<name>/.local/share/mise/shims/kubectl`.

### Versionen anheben

```bash
mise outdated --bump
mise use -g helm@<version>
mise lock --global
```

Danach `dotfiles/mise/` committen. Zwei Versionen hängen am Cluster:

- `sveltosctl`: Major.Minor wie Sveltos im Cluster
- `kubectl`: höchstens eine Minor-Version Abstand zu K3s

## WSL (Ubuntu)

`./bootstrap-wsl.sh` nutzt dieselben Versionen, kopiert die mise-Konfiguration und bindet mise über `mise activate` ein. Das Skript überschreibt `~/.zshrc`.

VS Code Remote Settings: `~/.vscode-server/data/Machine/settings.json`

## Windows

`./bootstrap-windows.ps1`

VS Code User Settings: `%APPDATA%\Code\User\settings.json` und `keybindings.json`

## VS Code auf dem Mac

`~/Library/Application Support/Code/User/settings.json` und `keybindings.json`

## Prompt

`p10k configure` ändert den Powerlevel10k-Prompt und schreibt `~/.p10k.zsh`.

## Zeilenenden

Standard ist LF, auch auf Windows. Das vermeidet CRLF/LF-Diffs zwischen Windows, WSL, VS Code und Git.

- Git global: `core.autocrlf=false`, `core.eol=lf`, `core.safecrlf=warn`
- VS Code: `"files.eol": "\n"`
- Repositories zusätzlich mit `.gitattributes` und `* text=auto eol=lf`, wenn LF für alle gelten soll
