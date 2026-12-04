# =============================================================================
#  Profil PowerShell 7 — thème aux couleurs japonaises, autonome, sans application tierce
#
#  Installation sur une autre machine : copier ce fichier vers le chemin $PROFILE
#  (ex. Documents\PowerShell\Microsoft.PowerShell_profile.ps1), puis ouvrir un
#  nouveau terminal ou lancer :  . $PROFILE
#
#  Requiert PowerShell 7.2+ (utilise $PSStyle et PSReadLine, fournis d'office).
#  Les outils optionnels (git, fnm) sont utilisés seulement s'ils sont présents.
# =============================================================================

if ($PSVersionTable.PSVersion -lt [version]'7.2') {
    Write-Warning 'Ce profil requiert PowerShell 7.2 ou plus récent — chargement ignoré.'
    return
}

#region ── Réglages (à modifier librement) ────────────────────────────────────
$global:ProfileSettings = @{
    ShowGreeting      = $true    # salutation + date à l'ouverture
    ShowWeather       = $true    # météo du jour à côté de la date (internet, mise à jour 1×/heure)
    ShowRainAlert     = $true    # « ☂ pluie prévue vers 15 h », seulement s'il va pleuvoir
    ShowExitCode      = $true    # code d'erreur à côté du ✘ quand un programme échoue
    SuggestCommands   = $true    # « Tu voulais dire « git » ? » après une faute de frappe
    ShowExecutionTime = $true    # durée de la dernière commande, à droite du prompt
    MinDurationMs     = 0        # n'afficher la durée qu'au-delà de ce seuil (0 = toujours)
    ShowClock         = $true    # heure de fin de la dernière commande
    ShowGit           = $true    # branche git (lue dans .git, rapide)
    ShowGitStatus     = $true    # modifs / avance / retard (appelle git s'il est installé)
    MaxPathDepth      = 4        # au-delà, le chemin est raccourci :  ~\…\a\b\c
    BlankLineBetween  = $true    # ligne vide entre chaque commande

    Symbols = @{
        Top      = '╭─'         # début de la 1re ligne
        Bottom   = '╰─'         # début de la 2e ligne
        Prompt   = '❯'
        PathOpen = '「 '
        PathClose= ' 」'
        Ok       = '✓'          # commande réussie
        Fail     = '✗'          # commande en échec
        Branch   = [string][char]0xE0A0   # icône de branche (incluse dans JetBrains Mono et les Nerd Fonts). Sinon : '⎇'
        Dirty    = '●'
        Ahead    = '↑'
        Behind   = '↓'
        Separator= ' · '
        Ellipsis = '…'
        Admin    = 'admin'
    }

    # Unités de durée
    Units = @{ ms = ' ms'; s = ' s'; m = ' min '; h = ' h ' }

    # Couleur de la durée selon sa longueur : du froid (rapide) au chaud (lent)
    # (MaxMs = jusqu'à combien de millisecondes la couleur s'applique ; noms de la palette plus bas)
    DurationColors = @(
        @{ MaxMs = 1000;  Color = 'Asagi' }    # < 1 s     bleu-vert
        @{ MaxMs = 10000; Color = 'Fuji'  }    # < 10 s    glycine
        @{ MaxMs = 60000; Color = 'Kin'   }    # < 1 min   or
        @{ MaxMs = [double]::MaxValue; Color = 'Shu' }   # ≥ 1 min   vermillon
    )
}
#endregion

# Session interactive ? (faux pour  pwsh -Command ... / -File ... / -NonInteractive)
$global:__IsInteractive = $Host.Name -eq 'ConsoleHost' -and -not (
    [Environment]::GetCommandLineArgs() | Select-Object -Skip 1 |
        Where-Object { $_ -match '^-{1,2}(c|com\w*|f|fil\w*|noni\w*|e|ec|enc\w*)$' })

#region ── Encodage & palette (couleurs traditionnelles japonaises) ─────────────
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$OutputEncoding           = [Text.UTF8Encoding]::new($false)

$global:__Wa = @{                # nom japonais — description
    Sakura   = 0xF596AA          # 桃色  rose fleur de cerisier
    Shu      = 0xEB6E4B          # 朱色  vermillon des torii
    Kin      = 0xE6B422          # 金色  or
    Matcha   = 0x9CBB5C          # 抹茶  vert thé matcha
    Asagi    = 0x48A6B8          # 浅葱  bleu-vert pâle
    Fuji     = 0xA59ACA          # 藤色  glycine
    Yamabuki = 0xF8B500          # 山吹  jaune kerria
    Kinari   = 0xE8DCC6          # 生成  écru, papier washi
    Nibi     = 0x828282          # 鈍色  gris d'encre délavée
    Sumi     = 0x3A3A44          # 墨    encre de Chine (fonds)
    Kage     = 0x5A5864          # 影    ombre (détails discrets)
}
function global:Get-Wa([string]$Name) { $PSStyle.Foreground.FromRgb($__Wa[$Name]) }

$global:__C = @{
    Reset  = $PSStyle.Reset
    Frame  = Get-Wa Nibi
    Dim    = Get-Wa Nibi
    Path   = $PSStyle.Bold + (Get-Wa Sakura)
    Branch = Get-Wa Fuji
    Dirty  = Get-Wa Kin
    Sync   = Get-Wa Asagi
    Ok     = Get-Wa Matcha
    Fail   = Get-Wa Shu
    Time   = Get-Wa Kin
    Clock  = Get-Wa Nibi
    Admin  = $PSStyle.Bold + (Get-Wa Shu)
    Host   = Get-Wa Yamabuki
    Prompt = Get-Wa Sakura
    Text   = Get-Wa Kinari
}
#endregion

#region ── Couleurs de Get-ChildItem (ls / dir) ────────────────────────────────
$PSStyle.FileInfo.Directory    = $PSStyle.Bold + (Get-Wa Asagi)
$PSStyle.FileInfo.SymbolicLink = Get-Wa Fuji
$PSStyle.FileInfo.Executable   = Get-Wa Matcha

$__ext = @{
    Kin      = '.zip','.7z','.rar','.tar','.gz','.tgz'
    Sakura   = '.png','.jpg','.jpeg','.gif','.svg','.webp','.ico','.mp4','.mp3'
    Yamabuki = '.json','.yml','.yaml','.toml','.xml','.ini','.config','.env'
    Kinari   = '.md','.txt','.log','.csv'
    Matcha   = '.ps1','.psm1','.psd1','.bat','.cmd','.sh','.py','.js','.ts'
}
foreach ($col in $__ext.Keys) {
    foreach ($e in $__ext[$col]) { $PSStyle.FileInfo.Extension[$e] = Get-Wa $col }
}
Remove-Variable __ext, col, e -ErrorAction SilentlyContinue

# En-têtes de tableaux, étiquettes de listes et messages (erreur, avertissement…)
$PSStyle.Formatting.TableHeader            = $PSStyle.Bold + (Get-Wa Sakura)
$PSStyle.Formatting.CustomTableHeaderLabel = $PSStyle.Bold + (Get-Wa Sakura)
$PSStyle.Formatting.FormatAccent           = $PSStyle.Bold + (Get-Wa Fuji)
$PSStyle.Formatting.ErrorAccent            = $PSStyle.Bold + (Get-Wa Shu)
$PSStyle.Formatting.Error                  = Get-Wa Shu
$PSStyle.Formatting.Warning                = Get-Wa Kin
$PSStyle.Formatting.Verbose                = Get-Wa Asagi
$PSStyle.Formatting.Debug                  = Get-Wa Fuji
$PSStyle.Progress.Style                    = Get-Wa Sakura

# ── Vue « ls » : mode, date et taille colorés, taille lisible (Ko, Mo…) ──
$global:__LsColors = @{
    ModeChar = @{ d = Get-Wa Asagi; l = Get-Wa Fuji; a = Get-Wa Nibi; r = Get-Wa Kin; h = Get-Wa Fuji; s = Get-Wa Shu }
    Dash     = Get-Wa Kage
    Size     = @( (Get-Wa Nibi), (Get-Wa Kinari), (Get-Wa Kin), (Get-Wa Shu), (Get-Wa Shu) )  # o, Ko, Mo, Go, To
}

function global:Format-LsMode($item) {
    $sb = [Text.StringBuilder]::new()
    foreach ($ch in $item.Mode.ToCharArray()) {
        $col = $__LsColors.ModeChar["$ch"]
        [void]$sb.Append($(if ($col) { $col } else { $__LsColors.Dash })).Append($ch)
    }
    return $sb.Append($PSStyle.Reset).ToString()
}

function global:Format-LsDate([datetime]$d) {
    $now = Get-Date
    $col = if (($now - $d).TotalHours -lt 1) { Get-Wa Sakura }     # il y a moins d'une heure
           elseif ($d.Date -eq $now.Date)    { Get-Wa Kinari }     # aujourd'hui
           elseif (($now - $d).TotalDays -lt 7) { Get-Wa Fuji }    # cette semaine
           else                              { Get-Wa Nibi }       # plus ancien
    return "$col$($d.ToString('dd/MM/yy  HH:mm', [Globalization.CultureInfo]::InvariantCulture))$($PSStyle.Reset)"
}

function global:Format-LsSize($item) {
    if ($item -is [IO.DirectoryInfo]) { return "$($__LsColors.Dash)-$($PSStyle.Reset)" }
    $units = 'o', 'Ko', 'Mo', 'Go', 'To'
    $v = [double]$item.Length; $i = 0
    while ($v -ge 1024 -and $i -lt 4) { $v /= 1024; $i++ }
    $txt = if ($i -eq 0) { "$($item.Length) o" } else { '{0:0.#} {1}' -f $v, $units[$i] }
    return "$($__LsColors.Size[$i])$txt$($PSStyle.Reset)"
}

function global:Format-LsHeader($item) {
    $sep  = [IO.Path]::DirectorySeparatorChar
    $path = $item.PSParentPath -replace '^.*?::', ''
    $home_ = $HOME.TrimEnd($sep)
    if ($path -eq $home_) { $path = '~' }
    elseif ($path.StartsWith($home_ + $sep, [StringComparison]::OrdinalIgnoreCase)) { $path = '~' + $path.Substring($home_.Length) }
    $c = $__C; $s = $ProfileSettings.Symbols
    return " $($c.Dim)$($s.PathOpen)$($c.Path)$path$($c.Reset)$($c.Dim)$($s.PathClose)$($c.Reset)"
}

$__fmt = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'wa-ls.format.ps1xml')
@'
<?xml version="1.0" encoding="utf-8"?>
<Configuration>
  <ViewDefinitions>
    <View>
      <Name>WaFileSystem</Name>
      <ViewSelectedBy>
        <TypeName>System.IO.DirectoryInfo</TypeName>
        <TypeName>System.IO.FileInfo</TypeName>
      </ViewSelectedBy>
      <GroupBy>
        <PropertyName>PSParentPath</PropertyName>
        <CustomControl>
          <CustomEntries><CustomEntry><CustomItem>
            <ExpressionBinding><ScriptBlock>Format-LsHeader $_</ScriptBlock></ExpressionBinding>
          </CustomItem></CustomEntry></CustomEntries>
        </CustomControl>
      </GroupBy>
      <TableControl>
        <TableHeaders>
          <TableColumnHeader><Label>Mode</Label><Width>7</Width><Alignment>Left</Alignment></TableColumnHeader>
          <TableColumnHeader><Label>Modifié</Label><Width>16</Width><Alignment>Left</Alignment></TableColumnHeader>
          <TableColumnHeader><Label>Taille</Label><Width>9</Width><Alignment>Right</Alignment></TableColumnHeader>
          <TableColumnHeader><Label>Nom</Label><Alignment>Left</Alignment></TableColumnHeader>
        </TableHeaders>
        <TableRowEntries><TableRowEntry><TableColumnItems>
          <TableColumnItem><ScriptBlock>Format-LsMode $_</ScriptBlock></TableColumnItem>
          <TableColumnItem><ScriptBlock>Format-LsDate $_.LastWriteTime</ScriptBlock></TableColumnItem>
          <TableColumnItem><ScriptBlock>Format-LsSize $_</ScriptBlock></TableColumnItem>
          <TableColumnItem><ScriptBlock>if ($_.NameString) { $_.NameString } else { $_.Name }</ScriptBlock></TableColumnItem>
        </TableColumnItems></TableRowEntry></TableRowEntries>
      </TableControl>
    </View>
  </ViewDefinitions>
</Configuration>
'@ | Set-Content -LiteralPath $__fmt -Encoding utf8
Update-FormatData -PrependPath $__fmt
Remove-Variable __fmt
#endregion

#region ── PSReadLine : édition, historique, suggestions ───────────────────────
if ($Host.Name -eq 'ConsoleHost' -and (Get-Module PSReadLine)) {
    try {
        Set-PSReadLineOption -EditMode Windows `
                             -BellStyle None `
                             -HistoryNoDuplicates `
                             -HistorySearchCursorMovesToEnd `
                             -MaximumHistoryCount 10000 `
                             -ShowToolTips `
                             -PromptText "$($ProfileSettings.Symbols.Prompt) " `
                             -ContinuationPrompt '    ' `
                             -Colors @{
                                 Command                = Get-Wa Sakura
                                 Parameter              = Get-Wa Asagi
                                 Operator               = Get-Wa Fuji
                                 Variable               = Get-Wa Yamabuki
                                 String                 = Get-Wa Matcha
                                 Number                 = Get-Wa Kin
                                 Type                   = Get-Wa Fuji
                                 Comment                = $PSStyle.Italic + (Get-Wa Nibi)
                                 Keyword                = Get-Wa Shu
                                 Member                 = Get-Wa Kinari
                                 Default                = Get-Wa Kinari
                                 InlinePrediction       = $PSStyle.Italic + (Get-Wa Nibi)
                                 ListPrediction         = Get-Wa Sakura
                                 ListPredictionSelected = $PSStyle.Background.FromRgb($__Wa.Sumi)
                                 Selection              = $PSStyle.Background.FromRgb($__Wa.Sumi)
                                 Error                  = Get-Wa Shu
                             }

        # Suggestions pendant la frappe, affichées en liste sous la ligne (F2 pour basculer liste/en ligne) :
        # l'historique, plus les complétions de Tab (sous-commandes, options, plugins…) via CompletionPredictor
        if (Get-Module CompletionPredictor -ListAvailable) { Import-Module CompletionPredictor }
        Set-PSReadLineOption -PredictionSource HistoryAndPlugin -PredictionViewStyle ListView
    } catch { }

    # Tab : menu de complétion navigable
    Set-PSReadLineKeyHandler -Key Tab             -Function MenuComplete
    # Ctrl+→ : accepter la suggestion mot par mot ; → (fin de ligne) : tout accepter
    Set-PSReadLineKeyHandler -Key Ctrl+RightArrow -Function ForwardWord
    # Alt+↑ / Alt+↓ : chercher dans l'historique ce qui commence comme la ligne actuelle
    Set-PSReadLineKeyHandler -Key Alt+UpArrow     -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key Alt+DownArrow   -Function HistorySearchForward
    # Ctrl+D : quitter si la ligne est vide
    Set-PSReadLineKeyHandler -Key Ctrl+d          -Function DeleteCharOrExit
    # Ctrl+L : comme cls (efface et réaffiche l'accueil)
    Set-PSReadLineKeyHandler -Key Ctrl+l -BriefDescription 'ClearHome' -ScriptBlock {
        [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
        [Microsoft.PowerShell.PSConsoleReadLine]::Insert('cls')
        [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
    }
}
#endregion

#region ── Outils du prompt ────────────────────────────────────────────────────
$global:__PromptState = @{
    LastHistoryId = -1
    LastOk        = $true
    LastErr       = $(if ($global:Error.Count) { $global:Error[0] } else { $null })
    IsAdmin       = $false
    IsRemote      = [bool]$env:SSH_CONNECTION
    HasGit        = [bool](Get-Command git -CommandType Application -ErrorAction SilentlyContinue)
}
if ($IsWindows) {
    $__id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $__PromptState.IsAdmin = ([Security.Principal.WindowsPrincipal]$__id).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
    Remove-Variable __id
} elseif ((id -u) -eq 0) {
    $__PromptState.IsAdmin = $true
}

function global:Format-Duration([TimeSpan]$t) {
    $u = $ProfileSettings.Units
    if ($t.TotalMilliseconds -lt 1000) { return "{0}$($u.ms)" -f [int]$t.TotalMilliseconds }
    if ($t.TotalSeconds -lt 60)        { return "{0:0.00}$($u.s)" -f $t.TotalSeconds }
    if ($t.TotalMinutes -lt 60)        { return "{0}$($u.m){1:00}$($u.s)" -f [int][math]::Floor($t.TotalMinutes), $t.Seconds }
    return "{0}$($u.h){1:00}$($u.m.TrimEnd())" -f [int][math]::Floor($t.TotalHours), $t.Minutes
}

# Couleur d'une durée selon $ProfileSettings.DurationColors
function global:Get-DurationColor([TimeSpan]$t) {
    foreach ($step in $ProfileSettings.DurationColors) {
        if ($t.TotalMilliseconds -lt $step.MaxMs) { return Get-Wa $step.Color }
    }
    return Get-Wa Shu
}

# Largeur affichée d'un texte : ignore les codes couleur, compte les kanji / kana comme 2 colonnes
function global:Get-DisplayWidth([string]$Text) {
    $Text = $Text -replace "`e\[[\d;]*m", ''
    $w = 0
    foreach ($ch in $Text.ToCharArray()) {
        $c = [int]$ch
        if ([char]::IsLowSurrogate($ch))  { continue }
        if ([char]::IsHighSurrogate($ch)) { $w += 2; continue }
        if (($c -ge 0x1100 -and $c -le 0x115F) -or ($c -ge 0x2E80 -and $c -le 0xA4CF) -or
            ($c -ge 0xAC00 -and $c -le 0xD7A3) -or ($c -ge 0xF900 -and $c -le 0xFAFF) -or
            ($c -ge 0xFE30 -and $c -le 0xFE4F) -or ($c -ge 0xFF00 -and $c -le 0xFF60) -or
            ($c -ge 0xFFE0 -and $c -le 0xFFE6)) { $w += 2 } else { $w += 1 }
    }
    return $w
}

function global:Get-PromptPath {
    $s   = $ProfileSettings.Symbols
    $sep = [IO.Path]::DirectorySeparatorChar
    if ($PWD.Provider.Name -ne 'FileSystem') { return $PWD.Path }

    $p    = $PWD.ProviderPath.TrimEnd($sep)
    $home_ = $HOME.TrimEnd($sep)
    if ($p -eq $home_) { return '~' }
    if ($p.StartsWith($home_ + $sep, [StringComparison]::OrdinalIgnoreCase)) {
        $p = '~' + $p.Substring($home_.Length)
    }
    $parts = @($p.Split($sep, [StringSplitOptions]::RemoveEmptyEntries))
    $max   = [math]::Max(2, $ProfileSettings.MaxPathDepth)
    if ($parts.Count -gt $max) {
        $parts = @($parts[0], $s.Ellipsis) + $parts[-($max - 1)..-1]
    }
    $out = $parts -join $sep
    if ($parts.Count -eq 1 -and $out.EndsWith(':')) { $out += $sep }   # C:\
    if (-not $IsWindows -and $PWD.ProviderPath.StartsWith('/') -and -not $out.StartsWith('~')) { $out = '/' + $out }
    return $out
}

# Repère le dépôt git en remontant les dossiers (sans lancer git)
function global:Find-GitHead {
    if ($PWD.Provider.Name -ne 'FileSystem') { return $null }
    $dir = $PWD.ProviderPath
    while ($dir) {
        $git = [IO.Path]::Combine($dir, '.git')
        if ([IO.Directory]::Exists($git)) { return [IO.Path]::Combine($git, 'HEAD') }
        if ([IO.File]::Exists($git)) {                       # worktree / sous-module
            $line = [IO.File]::ReadLines($git) | Select-Object -First 1
            if ($line -match '^gitdir:\s*(.+)$') {
                $gd = $Matches[1].Trim()
                if (-not [IO.Path]::IsPathRooted($gd)) { $gd = [IO.Path]::GetFullPath([IO.Path]::Combine($dir, $gd)) }
                return [IO.Path]::Combine($gd, 'HEAD')
            }
            return $null
        }
        $dir = [IO.Path]::GetDirectoryName($dir)
    }
    return $null
}

# Nom de la branche courante (lu dans .git, sans lancer git) — $null hors dépôt
function global:Get-GitBranchName {
    $head = Find-GitHead
    if (-not $head -or -not [IO.File]::Exists($head)) { return $null }
    $ref = ([IO.File]::ReadAllText($head)).Trim()
    if ($ref -match '^ref:\s*refs/heads/(.+)$') { return $Matches[1] }
    return $ref.Substring(0, [math]::Min(7, $ref.Length))
}

# Titre de l'onglet : les deux derniers niveaux du chemin, puis la branche git
#   ~   ·   ~\Desktop   ·   projets\mon-app (main)
function global:Get-TabTitle {
    if ($PWD.Provider.Name -ne 'FileSystem') { return $PWD.Path }
    $sep = [IO.Path]::DirectorySeparatorChar
    $p = $PWD.ProviderPath.TrimEnd($sep)
    $home_ = $HOME.TrimEnd($sep)
    if ($p -eq $home_) { $p = '~' }
    elseif ($p.StartsWith($home_ + $sep, [StringComparison]::OrdinalIgnoreCase)) { $p = '~' + $p.Substring($home_.Length) }
    $parts = @($p.Split($sep, [StringSplitOptions]::RemoveEmptyEntries))
    $title = if ($parts.Count -le 1) { if ($p.EndsWith(':')) { "$p$sep" } else { $p } }
             else { $parts[-2..-1] -join $sep }
    $branch = Get-GitBranchName
    if ($branch) { $title += " ($branch)" }
    return $title
}

function global:Get-PromptGit {
    $c = $__C; $s = $ProfileSettings.Symbols
    $head = Find-GitHead
    if (-not $head -or -not [IO.File]::Exists($head)) { return '' }

    $ref = ([IO.File]::ReadAllText($head)).Trim()
    $branch = if ($ref -match '^ref:\s*refs/heads/(.+)$') { $Matches[1] } else { $ref.Substring(0, [math]::Min(7, $ref.Length)) }
    $extra = ''

    if ($ProfileSettings.ShowGitStatus -and $__PromptState.HasGit) {
        $dirty = $false; $ahead = 0; $behind = 0
        foreach ($l in (git --no-optional-locks status --porcelain=v2 --branch 2>$null)) {
            if ($l -match '^# branch\.ab \+(\d+) -(\d+)') { $ahead = [int]$Matches[1]; $behind = [int]$Matches[2] }
            elseif ($l -notlike '#*') { $dirty = $true }
        }
        if ($dirty)  { $extra += " $($c.Dirty)$($s.Dirty)" }
        if ($ahead)  { $extra += " $($c.Sync)$($s.Ahead)$ahead" }
        if ($behind) { $extra += " $($c.Sync)$($s.Behind)$behind" }
    }
    $icon = if ($s.Branch) { "$($c.Dim)$($s.Branch) " } else { '' }
    return " $icon$($c.Branch)$branch$extra$($c.Reset)"
}
#endregion

#region ── Prompt ──────────────────────────────────────────────────────────────
#   ╭─「~\…\projets\mon-app」  main ●                  ✔ 2,34 s · 14:02:11
#   ╰─❯
function global:prompt {
    $ok       = $?
    $exitCode = $global:LASTEXITCODE
    $lastErr  = if ($global:Error.Count) { $global:Error[0] } else { $null }
    $c = $__C; $s = $ProfileSettings.Symbols; $st = $__PromptState
    # Nouvelle erreur PowerShell ? (sinon l'échec vient d'un programme externe → on montre son code)
    $newPsError = -not [object]::ReferenceEquals($lastErr, $st.LastErr)
    $st.LastErr = $lastErr

    # ── Infos sur la dernière commande ──
    $right = ''
    $newCommand = $false
    $last = Get-History -Count 1
    $isClear = $last -and $last.CommandLine -match '^\s*(cls|clear|Clear-Host)\s*$'
    if ($last -and $last.Id -ne $st.LastHistoryId -and $isClear) {
        # Après cls : retour à l'état d'accueil, sans statut ni durée
        $st.LastHistoryId = $last.Id
        $st.LastOk        = $true
    }
    elseif ($last -and $last.Id -ne $st.LastHistoryId) {
        $newCommand       = $true
        $st.LastHistoryId = $last.Id
        $st.LastOk        = $ok

        $right = if ($ok) { "$($c.Ok)$($s.Ok)" } else { "$($c.Fail)$($s.Fail)" }
        if (-not $ok -and $ProfileSettings.ShowExitCode -and -not $newPsError -and $exitCode) {
            $right += " $exitCode"
        }
        $parts = @()
        if ($ProfileSettings.ShowExecutionTime) {
            $dur = $last.EndExecutionTime - $last.StartExecutionTime
            if ($dur.TotalMilliseconds -ge $ProfileSettings.MinDurationMs) {
                $parts += "$(Get-DurationColor $dur)$(Format-Duration $dur)"
            }
        }
        if ($ProfileSettings.ShowClock) {
            $parts += "$($c.Clock)$($last.EndExecutionTime.ToString('HH:mm:ss'))"
        }
        if ($parts) { $right += ' ' + ($parts -join "$($c.Dim)$($s.Separator)") }
        $right += $c.Reset
    }

    # ── Partie gauche : ╭─ [admin] [user@host] 「chemin」  branche ──
    $left = "$($c.Frame)$($s.Top)$($c.Reset)"
    if ($st.IsAdmin)  { $left += "$($c.Admin)$($s.Admin)$($c.Reset) " }
    if ($st.IsRemote) { $left += "$($c.Host)$([Environment]::UserName)@$([Environment]::MachineName)$($c.Reset) " }
    $left += "$($c.Dim)$($s.PathOpen)$($c.Path)$(Get-PromptPath)$($c.Reset)$($c.Dim)$($s.PathClose)$($c.Reset)"
    if ($ProfileSettings.ShowGit) { $left += Get-PromptGit }

    # ── Alignement à droite (tient compte de la largeur double des kanji) ──
    $line1 = $left
    if ($right) {
        $width = try { $Host.UI.RawUI.WindowSize.Width } catch { 0 }
        $pad = $width - (Get-DisplayWidth $left) - (Get-DisplayWidth $right) - 1
        $line1 = if ($pad -ge 2) { $left + (' ' * $pad) + $right } else { "$left  $right" }
    }

    # ── Ligne vide entre les commandes (pas après cls) ──
    $prefix = ''
    if ($ProfileSettings.BlankLineBetween -and $newCommand) { $prefix = "`n" }

    # ── Titre de l'onglet :  parent\dossier (branche) ──
    try { $Host.UI.RawUI.WindowTitle = Get-TabTitle } catch { }

    $charColor = if ($st.LastOk) { $c.Prompt } else { $c.Fail }
    $global:LASTEXITCODE = $exitCode
    return "$prefix$line1`n$($c.Frame)$($s.Bottom)$charColor$($s.Prompt)$($c.Reset) "
}
#endregion

#region ── Raccourcis & petites fonctions ──────────────────────────────────────
function global:..   { Set-Location .. }
function global:...  { Set-Location ..\.. }
function global:.... { Set-Location ..\..\.. }

function global:ll { Get-ChildItem @args }
function global:la { Get-ChildItem -Force @args }

# Crée un dossier et s'y déplace
function global:mkcd([Parameter(Mandatory)][string]$Path) {
    New-Item -ItemType Directory -Path $Path -Force | Out-Null
    Set-Location $Path
}

# Crée un fichier vide ou met à jour sa date
function global:touch([Parameter(Mandatory)][string]$Path) {
    if (Test-Path -LiteralPath $Path) { (Get-Item -LiteralPath $Path).LastWriteTime = Get-Date }
    else { New-Item -ItemType File -Path $Path | Out-Null }
}

# Où se trouve une commande
function global:which([Parameter(Mandatory)][string]$Name) {
    Get-Command $Name -All -ErrorAction SilentlyContinue |
        Select-Object CommandType, Name, @{ n = 'Source'; e = { if ($_.Source) { $_.Source } else { $_.Definition } } }
}

# Historique avec la durée de chaque commande :  hd  /  hd 50
function global:hd([int]$Count = 20) {
    Get-History -Count $Count | Select-Object Id,
        @{ n = 'Durée'; e = { $d = $_.EndExecutionTime - $_.StartExecutionTime
                              "$(Get-DurationColor $d)$(Format-Duration $d)$($PSStyle.Reset)" } },
        @{ n = 'Fin';   e = { "$($__C.Clock)$($_.EndExecutionTime.ToString('HH:mm:ss'))$($PSStyle.Reset)" } },
        CommandLine
}

# Vide tout l'historique : session, mémoire PSReadLine et fichier des suggestions
#   Clear-AllHistory          → demande confirmation
#   Clear-AllHistory -Force   → sans confirmation
function global:Clear-AllHistory([switch]$Force) {
    $file = (Get-PSReadLineOption).HistorySavePath
    if (-not $Force) {
        $answer = Read-Host "Effacer définitivement tout l'historique des saisies ? (o/N)"
        if ($answer -notmatch '^(o|oui|y|yes)$') { Write-Host 'Annulé.'; return }
    }
    Clear-History
    [Microsoft.PowerShell.PSConsoleReadLine]::ClearHistory()
    if ($file -and (Test-Path -LiteralPath $file)) { Remove-Item -LiteralPath $file -Force }
    Write-Host "$($__C.Ok)$($ProfileSettings.Symbols.Ok)$($__C.Reset) Historique effacé."
}
Set-Alias -Name clh -Value Clear-AllHistory -Scope Global

# Ouvrir ce profil dans l'éditeur ($env:EDITOR, VS Code ou Bloc-notes)
function global:Edit-Profile {
    $editor = if ($env:EDITOR) { $env:EDITOR }
              elseif (Get-Command code -ErrorAction SilentlyContinue) { 'code' }
              else { 'notepad' }
    & $editor $PROFILE
}
Set-Alias -Name ep -Value Edit-Profile -Scope Global

# grep minimal si aucun grep n'est installé
if (-not (Get-Command grep -ErrorAction SilentlyContinue)) {
    function global:grep { $input | Select-String @args }
}
#endregion

#region ── Correction des commandes mal tapées ─────────────────────────────────
# Distance entre deux mots (fautes de frappe, lettres inversées comprises)
function global:Get-TypoDistance([string]$a, [string]$b) {
    $a = $a.ToLowerInvariant(); $b = $b.ToLowerInvariant()
    $d = [int[,]]::new($a.Length + 1, $b.Length + 1)
    for ($i = 0; $i -le $a.Length; $i++) { $d[$i, 0] = $i }
    for ($j = 0; $j -le $b.Length; $j++) { $d[0, $j] = $j }
    for ($i = 1; $i -le $a.Length; $i++) {
        for ($j = 1; $j -le $b.Length; $j++) {
            $cost = [int]($a[$i - 1] -ne $b[$j - 1])
            $v = [math]::Min([math]::Min($d[($i - 1), $j] + 1, $d[$i, ($j - 1)] + 1), $d[($i - 1), ($j - 1)] + $cost)
            if ($i -gt 1 -and $j -gt 1 -and $a[$i - 1] -eq $b[$j - 2] -and $a[$i - 2] -eq $b[$j - 1]) {
                $v = [math]::Min($v, $d[($i - 2), ($j - 2)] + 1)
            }
            $d[$i, $j] = $v
        }
    }
    return $d[$a.Length, $b.Length]
}

# Commandes les plus proches d'un nom inconnu (liste construite à la 1re faute)
function global:Get-SimilarCommand([string]$Name, [int]$Max = 2) {
    if (-not $global:__CmdNames) {
        $exts = ($env:PATHEXT -split ';') | Where-Object { $_ }
        $set  = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        foreach ($cmd in Get-Command -CommandType Alias, Function, Cmdlet, Application -ErrorAction Ignore) {
            if ($cmd.CommandType -eq 'Application') {
                if ($exts -notcontains [IO.Path]::GetExtension($cmd.Name)) { continue }
                [void]$set.Add([IO.Path]::GetFileNameWithoutExtension($cmd.Name))
            } else { [void]$set.Add($cmd.Name) }
        }
        $global:__CmdNames = [string[]]$set
    }
    $limit = if ($Name.Length -le 4) { 1 } else { 2 }
    $found = foreach ($n in $__CmdNames) {
        if ([math]::Abs($n.Length - $Name.Length) -gt $limit) { continue }
        $dist = Get-TypoDistance $Name $n
        if ($dist -le $limit) { [pscustomobject]@{ Name = $n; Dist = $dist } }
    }
    # À distance égale : d'abord les mêmes lettres dans le désordre (gti → git), puis même longueur
    $sorted = { -join ([char[]]$args[0].ToLowerInvariant() | Sort-Object) }
    $key    = & $sorted $Name
    return @($found | Where-Object { $_.Name -ne $Name } |
        Sort-Object Dist, { [int]((& $sorted $_.Name) -ne $key) }, { [math]::Abs($_.Name.Length - $Name.Length) }, Name |
        Select-Object -First $Max -ExpandProperty Name)
}

$ExecutionContext.InvokeCommand.CommandNotFoundAction = {
    param($Name, $EventArgs)
    if (-not $ProfileSettings.SuggestCommands -or "$($EventArgs.CommandOrigin)" -ne 'Runspace') { return }
    # PowerShell essaie d'abord « get-<nom> » : on ignore cet essai s'il n'a pas été tapé
    if ($Name -like 'get-*') {
        $line = try { ([Microsoft.PowerShell.PSConsoleReadLine]::GetHistoryItems() | Select-Object -Last 1).CommandLine } catch { '' }
        if ($line -notmatch [regex]::Escape($Name)) { return }
    }
    $similar = Get-SimilarCommand $Name
    if ($similar) {
        $c = $__C
        $list = ($similar | ForEach-Object { "« $($c.Sync)$_$($c.Dirty) »" }) -join ' ou '
        Write-Host "  $($c.Dirty)Commande inconnue. Tu voulais dire $list ?$($c.Reset)"
    }
}
#endregion

#region ── Complétion de claude (Tab et suggestions) ─────────────────────────────
#   claude plug<Tab>             → plugin
#   claude plugin <Tab>          → sous-commandes, avec leur description
#   claude plugin update <Tab>   → plugins installés (formation@claude-skills…)
#   claude plugin update -<Tab>  → options pas encore tapées
# Le code est dans le module ClaudeCompletion (Documents\PowerShell\Modules) :
# CompletionPredictor recharge les modules dans son propre espace d'exécution,
# ce qui fait aussi apparaître ces complétions dans la liste sous la ligne.
if (Get-Command claude -CommandType Application -ErrorAction SilentlyContinue) {
    Import-Module ClaudeCompletion -ErrorAction SilentlyContinue
}
#endregion

#region ── Outils optionnels (activés seulement s'ils existent) ────────────────
if (Get-Command fnm -ErrorAction SilentlyContinue) {
    fnm env --use-on-cd --shell powershell | Out-String | Invoke-Expression
}
#endregion

#region ── Météo (Open-Meteo, position approximative via l'adresse IP) ──────────
# Rien ne bloque le démarrage : on affiche la dernière météo connue et on la
# rafraîchit en arrière-plan (au plus une fois par heure). Hors ligne → rien.
$global:__WeatherCache = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'wa-weather.json')
$global:__WeatherLastLaunch = [datetime]::MinValue

function global:Get-WeatherLabel([int]$Code, [bool]$Day) {
    # Emojis en couleur : on évite ☀ ☁ ☂, que la police du terminal dessine en noir et blanc.
    # FE0F = « afficher en emoji couleur » pour ceux qui sont en texte par défaut.
    $e = { param($cp) [char]::ConvertFromUtf32($cp) + [char]0xFE0F }
    switch ($Code) {
        0                      { if ($Day) { (& $e 0x1F31E), 'dégagé' } else { (& $e 0x1F319), 'dégagé' }; break }
        1                      { if ($Day) { (& $e 0x1F324), 'peu nuageux' } else { (& $e 0x1F319), 'peu nuageux' }; break }
        2                      { (& $e 0x26C5),  'partiellement nuageux'; break }
        3                      { (& $e 0x1F325), 'couvert'; break }
        { $_ -in 45, 48 }      { (& $e 0x1F32B), 'brouillard'; break }
        { $_ -in 51, 53, 55 }  { (& $e 0x1F326), 'bruine'; break }
        { $_ -in 56, 57 }      { (& $e 0x1F327), 'bruine verglaçante'; break }
        { $_ -in 61, 63, 65 }  { (& $e 0x1F327), 'pluie'; break }
        { $_ -in 66, 67 }      { (& $e 0x1F327), 'pluie verglaçante'; break }
        { $_ -in 71, 73, 75, 77 } { (& $e 0x1F328), 'neige'; break }
        { $_ -in 80, 81, 82 }  { (& $e 0x1F326), 'averses'; break }
        { $_ -in 85, 86 }      { (& $e 0x1F328), 'averses de neige'; break }
        { $_ -in 95, 96, 99 }  { (& $e 0x26C8),  'orage'; break }
        default                { (& $e 0x1F321), '' }
    }
}

function global:Update-WeatherCache {
    if (((Get-Date) - $__WeatherLastLaunch).TotalMinutes -lt 2) { return }   # déjà en cours
    $global:__WeatherLastLaunch = Get-Date
    $ps = [powershell]::Create()
    [void]$ps.AddScript({
        param($file)
        try {
            $old = if (Test-Path $file) { Get-Content $file -Raw | ConvertFrom-Json } else { $null }
            $lat = $old.Lat; $lon = $old.Lon; $locAt = $old.LocAt
            # Position (ville approximative d'après l'IP) : redemandée une fois par jour
            if (-not $lat -or ((Get-Date) - [datetime]$locAt).TotalDays -ge 1) {
                $ip = Invoke-RestMethod 'https://ipinfo.io/json' -TimeoutSec 5
                $lat, $lon = $ip.loc -split ','
                $locAt = Get-Date
            }
            $w = Invoke-RestMethod ("https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon" +
                                    '&current=temperature_2m,weather_code,is_day' +
                                    '&hourly=precipitation_probability&forecast_hours=12&timezone=auto') -TimeoutSec 5
            # Heures des 12 prochaines où la pluie est probable (≥ 50 %)
            $rain = @(for ($i = 0; $i -lt $w.hourly.time.Count; $i++) {
                if ($w.hourly.precipitation_probability[$i] -ge 50) {
                    [pscustomobject]@{ T = [string]$w.hourly.time[$i]; P = $w.hourly.precipitation_probability[$i] }
                }
            })
            [pscustomobject]@{
                Lat = $lat; Lon = $lon; LocAt = $locAt; At = Get-Date
                Temp = $w.current.temperature_2m; Code = $w.current.weather_code; Day = $w.current.is_day
                Rain = $rain
            } | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $file -Encoding utf8
        } catch { }
    }).AddArgument($__WeatherCache)
    [void]$ps.BeginInvoke()
}

function global:Read-WeatherCache {
    if (-not (Test-Path -LiteralPath $__WeatherCache)) { return $null }
    try { return Get-Content -LiteralPath $__WeatherCache -Raw | ConvertFrom-Json } catch { return $null }
}

# « ☂ pluie prévue vers 15 h » — rien si aucune pluie probable dans les 12 h
function global:Get-RainText {
    if (-not ($ProfileSettings.ShowWeather -and $ProfileSettings.ShowRainAlert)) { return $null }
    $data = Read-WeatherCache
    if (-not $data -or -not $data.Rain -or ((Get-Date) - [datetime]$data.At).TotalHours -ge 6) { return $null }
    $now  = Get-Date
    $hour = $now.Date.AddHours($now.Hour)
    $next = @($data.Rain | Where-Object { [datetime]$_.T -ge $hour }) | Select-Object -First 1
    if (-not $next) { return $null }
    $t = [datetime]$next.T
    $u = [char]::ConvertFromUtf32(0x2614)   # ☔ parapluie (emoji couleur)
    if ($t -eq $hour)            { return "$u pluie probable dans l'heure" }
    if ($t.Date -eq $now.Date)   { return "$u pluie prévue vers $($t.Hour) h" }
    return "$u pluie prévue demain vers $($t.Hour) h"
}

function global:Get-WeatherText {
    if (-not $ProfileSettings.ShowWeather) { return $null }
    $data = Read-WeatherCache
    $age = if ($data) { (Get-Date) - [datetime]$data.At } else { [timespan]::MaxValue }
    if ($age.TotalMinutes -ge 60) { Update-WeatherCache }
    if ($age.TotalHours -ge 6) { return $null }               # trop ancienne pour être utile
    $icon, $label = Get-WeatherLabel ([int]$data.Code) ($data.Day -eq 1)
    $temp = [math]::Round([double]$data.Temp)
    return ("$icon $temp °C" + $(if ($label) { ", $label" }))
}
#endregion

#region ── Accueil : salutation de saison ──────────────────────────────────────
function global:Show-Greeting {
    if (-not $ProfileSettings.ShowGreeting) { return }
    $d = Get-Date
    $hello = switch ($d.Hour) {
        { $_ -lt 5 }  { 'Bonne nuit'; break }
        { $_ -lt 18 } { 'Bonjour'; break }
        default       { 'Bonsoir' }
    }
    $season = switch ($d.Month) {
        { $_ -in 3..5 }  { '🌸'; break }   # printemps
        { $_ -in 6..8 }  { '🎐'; break }   # été
        { $_ -in 9..11 } { '🍁'; break }   # automne
        default          { '❄️' }          # hiver
    }
    $date = $d.ToString('dddd d MMMM yyyy', [Globalization.CultureInfo]'fr-FR')
    $date = $date.Substring(0, 1).ToUpper() + $date.Substring(1)
    $weather = Get-WeatherText
    if ($weather) { $date += " · $weather" }
    $c = $__C
    Write-Host ''
    Write-Host "  $season  $($c.Text)$hello$($c.Reset)$($c.Dim), $($c.Reset)$($c.Prompt)$([Environment]::UserName)$($c.Reset)"
    Write-Host "  $($c.Dim)$date$($c.Reset)"
    $rain = Get-RainText
    if ($rain) { Write-Host "  $($c.Sync)$rain$($c.Reset)" }
    Write-Host ''
}

# cls / clear / Clear-Host : efface l'écran ET le défilement, puis réaffiche l'accueil
function global:Clear-Host {
    [Console]::Write("`e[2J`e[3J`e[H")
    if ($__IsInteractive) { Show-Greeting }
}

# Démarrage d'une session interactive : on efface la bannière « PowerShell 7.x »
# puis on affiche l'accueil. Ignoré pour  pwsh -Command / -File  (scripts).
if ($__IsInteractive) { Clear-Host }
#endregion

# Les erreurs silencieuses du chargement ne doivent pas compter pour la 1re commande
$__PromptState.LastErr = if ($global:Error.Count) { $global:Error[0] } else { $null }
