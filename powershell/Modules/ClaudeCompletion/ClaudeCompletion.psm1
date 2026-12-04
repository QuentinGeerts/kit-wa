# Complétion de la commande claude (Claude Code) dans PowerShell 7.
#   claude plug<Tab>             → plugin
#   claude plugin <Tab>          → sous-commandes, avec leur description
#   claude plugin update <Tab>   → plugins installés (formation@claude-skills…)
#   claude plugin update -<Tab>  → options pas encore tapées
# Les sous-commandes et options sont lues dans « claude … --help », mises en cache
# sur disque tant que claude n'est pas mis à jour : elles suivent donc la version
# installée de Claude Code, et la complétion reste assez rapide pour les
# suggestions affichées pendant la frappe (CompletionPredictor).
# C'est un module, et non une fonction du profil, parce que CompletionPredictor
# recharge les modules de la session dans son propre espace d'exécution.

$script:Claude = Get-Command claude -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
$script:Help = @{}
$script:CacheDir = Join-Path $env:LOCALAPPDATA 'ClaudeCompletion'
$script:PluginsDir = Join-Path $HOME '.claude\plugins'
$script:Files = @{}   # contenu des fichiers JSON, relu seulement s'ils ont changé

# Lit un fichier JSON, relu seulement quand sa date de modification change
function Read-ClaudeJson([string]$File, [switch]$AsHashtable) {
    $item = Get-Item -LiteralPath $File -ErrorAction SilentlyContinue
    if (-not $item) { return $null }
    $key = "$File|$AsHashtable"
    $hit = $script:Files[$key]
    if ($hit -and $hit.Stamp -eq $item.LastWriteTimeUtc) { return $hit.Data }
    try { $data = Get-Content -LiteralPath $File -Raw | ConvertFrom-Json -AsHashtable:$AsHashtable } catch { $data = $null }
    $script:Files[$key] = @{ Stamp = $item.LastWriteTimeUtc; Data = $data }
    return $data
}

# Texte de « claude <chemin> --help », en cache disque jusqu'à la prochaine mise à jour de claude
function Get-ClaudeHelpText([string[]]$Path) {
    $name = if ($Path) { ($Path -join '_') -replace '[^\w-]', '_' } else { '_root' }
    $file = Join-Path $script:CacheDir "$name.txt"
    $exe = Get-Item -LiteralPath $script:Claude.Source -ErrorAction SilentlyContinue
    $cached = Get-Item -LiteralPath $file -ErrorAction SilentlyContinue
    if ($cached -and $exe -and $cached.LastWriteTimeUtc -gt $exe.LastWriteTimeUtc) {
        return Get-Content -LiteralPath $file
    }
    $text = @(& $script:Claude.Source @Path --help 2>$null)
    if ($text.Count) {
        New-Item -ItemType Directory -Force -Path $script:CacheDir | Out-Null
        Set-Content -LiteralPath $file -Value $text -Encoding utf8
    }
    return $text
}

# Sous-commandes et options d'un niveau, lues dans son --help
function Get-ClaudeHelp([string[]]$Path) {
    $key = $Path -join ' '
    if ($script:Help.ContainsKey($key)) { return $script:Help[$key] }
    $info = @{ Commands = [ordered]@{}; Options = [ordered]@{} }
    $section = ''
    foreach ($line in (Get-ClaudeHelpText $Path)) {
        if ($line -match '^(Commands|Options):') { $section = $Matches[1]; continue }
        if ($line -notmatch '^  (\S.*?)(?:\s{2,}(.*))?$') { continue }
        $spec = $Matches[1]; $desc = "$($Matches[2])".Trim()
        if ($section -eq 'Commands') {
            $names = ($spec -split ' ')[0] -split '\|'
            if ($names[0] -eq 'help') { continue }
            $entry = @{ Name = $names[0]; Desc = $(if ($desc) { $desc } else { $spec }) }
            foreach ($n in $names) { $info.Commands[$n] = $entry }
        } elseif ($section -eq 'Options') {
            $flags = @(($spec -split '[ ,]+') | Where-Object { $_ -match '^--?[\w-]+$' })
            foreach ($f in $flags) { $info.Options[$f] = $(if ($desc) { $desc } else { $spec }) }
        }
    }
    $script:Help[$key] = $info
    return $info
}

# Identifiants de plugins : installés, ou proposés par les marketplaces connues
function Get-ClaudePluginIds([switch]$Available) {
    if (-not $Available) {
        $installed = Read-ClaudeJson (Join-Path $script:PluginsDir 'installed_plugins.json')
        if ($installed) { return @($installed.plugins.PSObject.Properties.Name) }
        return @()
    }
    $known = Read-ClaudeJson (Join-Path $script:PluginsDir 'known_marketplaces.json')
    if (-not $known) { return @() }
    return @(foreach ($m in $known.PSObject.Properties) {
        # -AsHashtable : certains catalogues ont des clés qui ne diffèrent que par la casse
        $catalog = Read-ClaudeJson (Join-Path $m.Value.installLocation '.claude-plugin\marketplace.json') -AsHashtable
        foreach ($p in $catalog.plugins) { "$($p.name)@$($m.Name)" }
    })
}

function Get-ClaudeMarketplaces {
    $known = Read-ClaudeJson (Join-Path $script:PluginsDir 'known_marketplaces.json')
    if ($known) { return @($known.PSObject.Properties.Name) }
    return @()
}

if ($script:Claude) {
    Register-ArgumentCompleter -Native -CommandName claude, claude.exe -ScriptBlock {
        param($wordToComplete, $commandAst, $cursorPosition)
        $words = @($commandAst.CommandElements | Select-Object -Skip 1 |
            Where-Object { $_.Extent.EndOffset -le $cursorPosition } | ForEach-Object { $_.Extent.Text })
        if ($wordToComplete -and $words.Count -and $words[-1] -eq $wordToComplete) {
            $words = @($words | Select-Object -SkipLast 1)
        }

        # Chemin de sous-commandes déjà tapé (claude plugin marketplace …)
        $path = @(); $values = @()
        foreach ($w in $words) {
            if ($w -like '-*') { continue }
            $cmds = (Get-ClaudeHelp $path).Commands
            if (-not $values -and $cmds.Contains($w)) { $path += $cmds[$w].Name } else { $values += $w }
        }
        $help = Get-ClaudeHelp $path
        $prev = if ($words.Count) { $words[-1] } else { '' }
        $out = [Collections.Generic.List[Management.Automation.CompletionResult]]::new()
        $add = { param($text, $type, $tip)
            $out.Add([Management.Automation.CompletionResult]::new($text, $text, $type, $(if ($tip) { $tip } else { $text }))) }

        # Valeur d'une option
        if ($prev -in '-s', '--scope') {
            foreach ($v in 'user', 'project', 'local', 'managed') { if ($v -like "$wordToComplete*") { & $add $v 'ParameterValue' "Portée : $v" } }
            return $out
        }

        # Options pas encore tapées
        if ($wordToComplete -like '-*') {
            foreach ($f in $help.Options.Keys) {
                if ($f -like "$wordToComplete*" -and $words -notcontains $f) { & $add $f 'ParameterName' $help.Options[$f] }
            }
            return $out
        }

        # Sous-commandes
        if (-not $values -and $help.Commands.Count) {
            $seen = @{}
            foreach ($k in $help.Commands.Keys) {
                $e = $help.Commands[$k]
                if ($seen[$e.Name] -or $e.Name -notlike "$wordToComplete*") { continue }
                $seen[$e.Name] = $true
                & $add $e.Name 'Command' $e.Desc
            }
            return $out
        }

        # Arguments connus : plugins et marketplaces
        $ids = switch -Regex ($path -join ' ') {
            '^plugins? (update|uninstall|remove|enable|disable|details|configure|restore-set-aside)$' { Get-ClaudePluginIds; break }
            '^plugins? (install|i)$' { Get-ClaudePluginIds -Available; break }
            '^plugins? marketplace (update|remove|rm)$' { Get-ClaudeMarketplaces; break }
            default { @() }
        }
        if (-not $values) {
            foreach ($id in ($ids | Sort-Object -Unique)) { if ($id -like "$wordToComplete*") { & $add $id 'ParameterValue' $id } }
        } elseif (-not $wordToComplete) {
            # Argument déjà donné : Tab montre les options qui restent
            foreach ($f in $help.Options.Keys) {
                if ($f -like '--*' -and $words -notcontains $f -and $f -ne '--help') { & $add $f 'ParameterName' $help.Options[$f] }
            }
        }
        if ($out.Count) { return $out }
        # Rien de connu (chemin d'un plugin, d'un dossier…) : complétion de fichiers
        return [Management.Automation.CompletionCompleters]::CompleteFilename($wordToComplete)
    }
}

Export-ModuleMember -Function @()
