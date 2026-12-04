# Wa kit 🌸

A calm, minimal Windows dev environment based on traditional Japanese colors:
sumi-ink backgrounds, washi-paper text, cherry-blossom accents. One script sets it all up on a new PC.

| Part | What you get |
|---|---|
| **Fonts** | IBM Plex Mono (main) and JetBrains Mono (fallback for the prompt symbols) |
| **VS Code** | *Wa Dark* and *Wa Light* themes, settings (clean JetBrains-like layout), extensions |
| **Windows Terminal** | *Wa* color scheme and window theme, PowerShell 7 profile (font, acrylic, 🌸 icon) |
| **PowerShell** | Two-line prompt with Git status and command duration, greeting with weather, colored `ls` (messages in French), suggestion list under the line, Tab completion for the `claude` command (Claude Code) |

## Palette

| Name | Hex | Meaning | Used for |
|---|---|---|---|
| Sakura | `#F596AA` | cherry blossom | accent, functions, path, cursor |
| Shu | `#EB6E4B` | torii vermilion | keywords, errors |
| Kin | `#E6B422` | gold | numbers, warnings, changes |
| Matcha | `#9CBB5C` | matcha tea | strings, success |
| Asagi | `#48A6B8` | pale blue-green | parameters, folders, info |
| Fuji | `#A59ACA` | wisteria | types, operators, Git branch |
| Yamabuki | `#F8B500` | kerria yellow | constants, variables |
| Kinari | `#E8DCC6` | washi paper | main text |
| Nibi | `#828282` | faded ink | comments, muted text |
| Sumi | `#1C1B22` | sumi ink | background |

*Wa Light* uses the same hues, darkened for contrast on a `#FAF6EE` paper background.

## Requirements

- Windows 10 or 11
- [PowerShell 7.2+](https://aka.ms/powershell): `winget install Microsoft.PowerShell`
- [VS Code](https://code.visualstudio.com): `winget install Microsoft.VisualStudioCode`
- Windows Terminal (built into Windows 11): open it once, then close it, so it creates its settings file
- Git, to clone the kit: `winget install Git.Git`

## Installation

```powershell
git clone https://github.com/QuentinGeerts/kit-wa.git
cd kit-wa
pwsh -ExecutionPolicy Bypass -File .\install.ps1
```

Then **fully close VS Code and Windows Terminal and reopen them**: newly installed fonts only show up after a real restart.

Everything is installed for the current user, no administrator rights needed. Every file that gets replaced is backed up next to it first (`….backup-<date>`).

### If VS Code Settings Sync is on

Settings Sync already brings your VS Code settings and Marketplace extensions, but not the Wa theme (a local extension) nor anything outside VS Code. Run:

```powershell
pwsh -ExecutionPolicy Bypass -File .\install.ps1 -WithSync
```

VS Code then only gets the Wa theme; fonts, Windows Terminal and the PowerShell profile are installed as usual.

### Options

| Option | Effect |
|---|---|
| `-WithSync` | VS Code: install only the Wa theme, leave settings and extensions to Settings Sync |
| `-SkipFonts` | do not install the fonts |
| `-SkipVSCode` | leave VS Code alone |
| `-SkipExtensions` | copy the VS Code settings but install neither the theme nor the extensions |
| `-SkipTerminal` | leave Windows Terminal alone |
| `-SkipProfile` | do not copy the PowerShell profile, its modules nor CompletionPredictor |

### What the installer does

1. **Fonts**: copies the `.ttf` files to `%LOCALAPPDATA%\Microsoft\Windows\Fonts` and registers them for the current user.
2. **VS Code**: installs `vscode\wa-1.0.0.vsix` and the extensions listed in `vscode\extensions.txt`, then copies `vscode\settings.json`.
3. **Windows Terminal**: adds (or replaces) the *Wa* color scheme and window theme, applies the profile settings from `terminal\wa.json` to the PowerShell 7 profile and makes it the default. The rest of your Terminal configuration is kept.
4. **PowerShell**: copies the profile to `$PROFILE` and the modules of `powershell\Modules\` next to it (`Documents\PowerShell\Modules`), then installs [CompletionPredictor](https://github.com/PowerShell/CompletionPredictor) from the PowerShell Gallery if it is missing.

### Completion for `claude`

When [Claude Code](https://code.claude.com/docs) is installed, the `ClaudeCompletion` module completes the `claude` command, with Tab and in the suggestion list under the line (CompletionPredictor):

| You type | You get |
|---|---|
| `claude plugin <Tab>` | subcommands, with their description |
| `claude plugin update <Tab>` | installed plugins (`name@marketplace`) |
| `claude plugin install form` | plugins offered by the known marketplaces |
| `claude plugin update -<Tab>` | options not typed yet |
| `claude plugin marketplace update <Tab>` | known marketplaces |

Subcommands and options are read from `claude … --help` and cached in `%LOCALAPPDATA%\ClaudeCompletion` until Claude Code is updated, so they follow the installed version. The suggestion list shows them once the next word is started (`claude plugin up`), not right after a space.

## Updating the kit

After changing something on your main PC (theme colors, Terminal, VS Code settings, PowerShell profile):

1. **Make the change.**
   - VS Code theme colors: edit the palette in `theme-source\build.ps1`.
   - Which color goes on which code element (keywords, strings…): `theme-source\template.json`.
   - Windows Terminal, VS Code settings, PowerShell profile: change them as usual on your PC.
2. **Pull your current configuration into the kit:**

   ```powershell
   pwsh -File .\update-kit.ps1
   ```

   It rebuilds the VS Code theme if its sources changed (and reinstalls it), copies your VS Code settings and extension list, Windows Terminal scheme/theme/profile, PowerShell profile and its modules into the kit, then shows what changed. Options: `-ForceTheme` rebuilds the theme anyway, `-SkipTheme` skips it.
3. **Push:**

   ```powershell
   git add -A
   git commit -m "Update the kit"
   git push
   ```

4. **On the other PC:**

   ```powershell
   git pull
   pwsh -ExecutionPolicy Bypass -File .\install.ps1 -WithSync
   ```

Fonts are not picked up by `update-kit.ps1`: to change them, replace the files in `fonts\` and the font names in the settings.

## Layout

```
kit-wa/
├── install.ps1              installer
├── update-kit.ps1           pulls this PC's configuration into the kit
├── fonts/                   IBM Plex Mono and JetBrains Mono, with their licenses
├── vscode/
│   ├── wa-1.0.0.vsix        Wa Dark / Wa Light theme
│   ├── settings.json        VS Code settings
│   └── extensions.txt       extensions to install (one per line)
├── terminal/wa.json         Windows Terminal color scheme, window theme and profile settings
├── powershell/              PowerShell profile
│   └── Modules/             modules loaded by the profile (ClaudeCompletion)
└── theme-source/            VS Code theme sources (palette + template) and build script
```

## Credits

- [IBM Plex Mono](https://github.com/IBM/plex) and [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) are distributed under the SIL Open Font License 1.1; their licenses are in `fonts\`.
- Colors are named after traditional Japanese colors (*nihon no dentō-shoku*).
