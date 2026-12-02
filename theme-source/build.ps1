# Generates the Wa Dark / Wa Light VS Code themes from template.json, packages the .vsix and installs it.
# Usage: pwsh -File build.ps1 [-NoInstall] [-OutDir <folder for the .vsix>]
# By default the .vsix goes to ..\vscode\ (the kit folder).
param([switch]$NoInstall, [string]$OutDir = (Join-Path $PSScriptRoot '..\vscode'))
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$version = '1.0.0'
$stage = Join-Path ([IO.Path]::GetTempPath()) "wa-vsix-$PID"
Remove-Item -Recurse -Force -LiteralPath $stage -ErrorAction SilentlyContinue

# Palettes. Every {key} in template.json is replaced with the value of the same name.
#   sakura   cherry blossom pink   accent, functions, tags
#   shu      torii vermilion       keywords, errors
#   kin      gold                  numbers, warnings, modified
#   matcha   matcha green          strings, added
#   asagi    pale blue-green       parameters, attributes, info
#   fuji     wisteria              types, operators
#   yama     yamabuki (kerria)     constants, enum members
#   nibi     faded ink grey        comments
$palettes = @{
  'wa-dark' = @{
    name = 'Wa Dark'; type = 'dark'; uiTheme = 'vs-dark'
    ed = '#1C1B22'; chrome = '#16151B'; border = '#0F0E13'; hl = '#23222A'; sel = '#3A3A44'; selInactive = '#2C2B34'
    fg = '#E8DCC6'; muted = '#828282'; faint = '#5A5864'; hover = '#24232B'; widget = '#201F27'; input = '#121117'
    shadow = '#00000066'; guide = '#2A2930'; ruler = '#2A2930'; onAccent = '#1C1B22'; sakuraHover = '#F7AABB'
    sakura = '#F596AA'; shu = '#EB6E4B'; kin = '#E6B422'; matcha = '#9CBB5C'; asagi = '#48A6B8'
    fuji = '#A59ACA'; yama = '#F8B500'; nibi = '#828282'
    ansiBlack = '#2A2930'; ansiRed = '#EB6E4B'; ansiGreen = '#9CBB5C'; ansiYellow = '#E6B422'
    ansiBlue = '#6C8CD5'; ansiMagenta = '#A59ACA'; ansiCyan = '#48A6B8'; ansiWhite = '#E8DCC6'
    ansiBrightBlack = '#828282'; ansiBrightRed = '#F08A6C'; ansiBrightGreen = '#B5CC7A'; ansiBrightYellow = '#F8C750'
    ansiBrightBlue = '#8EA8E0'; ansiBrightMagenta = '#C3B6E3'; ansiBrightCyan = '#6CC4D2'; ansiBrightWhite = '#FAF6EE'
  }
  'wa-light' = @{
    name = 'Wa Light'; type = 'light'; uiTheme = 'vs'
    ed = '#FAF6EE'; chrome = '#F1EADB'; border = '#E2D8C4'; hl = '#F3ECDF'; sel = '#E6D9C2'; selInactive = '#EEE5D4'
    fg = '#2A2930'; muted = '#7D7870'; faint = '#B3AA9A'; hover = '#E9E0CD'; widget = '#F6F0E4'; input = '#FFFDF8'
    shadow = '#5A4E3A33'; guide = '#E6DCC9'; ruler = '#ECE3D2'; onAccent = '#FAF6EE'; sakuraHover = '#A33457'
    sakura = '#B83E64'; shu = '#BF4520'; kin = '#876500'; matcha = '#557516'; asagi = '#1E7183'
    fuji = '#6656A3'; yama = '#A35A00'; nibi = '#8A8378'
    ansiBlack = '#2A2930'; ansiRed = '#BF4520'; ansiGreen = '#557516'; ansiYellow = '#876500'
    ansiBlue = '#3D5CA8'; ansiMagenta = '#6656A3'; ansiCyan = '#1E7183'; ansiWhite = '#8A8378'
    ansiBrightBlack = '#5A5864'; ansiBrightRed = '#D2552E'; ansiBrightGreen = '#6A8C24'; ansiBrightYellow = '#A35A00'
    ansiBrightBlue = '#5373C0'; ansiBrightMagenta = '#7E6FBA'; ansiBrightCyan = '#2C8A9E'; ansiBrightWhite = '#B3AA9A'
  }
}

$template = Get-Content -Raw -Encoding utf8 (Join-Path $root 'template.json')
$themesDir = Join-Path $stage 'extension/themes'
New-Item -ItemType Directory -Force $themesDir | Out-Null
$contrib = @()
foreach ($id in 'wa-dark', 'wa-light') {
  $p = $palettes[$id]
  $json = [regex]::Replace($template, '\{(\w+)\}', {
    param($m) $k = $m.Groups[1].Value
    if ($p.ContainsKey($k)) { $p[$k] } else { throw "Unknown palette key: $k ($id)" }
  })
  $null = $json | ConvertFrom-Json   # checks that the JSON is valid
  $bad = [regex]::Matches($json, '"#[0-9A-Fa-f]*"') | Where-Object { $_.Value.Length -notin 9, 11 }
  if ($bad) { throw "Malformed color in ${id}: $($bad.Value -join ', ')" }
  Set-Content -Encoding utf8NoBOM -LiteralPath (Join-Path $themesDir "$id.json") -Value $json
  $contrib += [ordered]@{ label = $p.name; uiTheme = $p.uiTheme; path = "./themes/$id.json" }
}

$pkg = [ordered]@{
  name = 'wa'; displayName = 'Wa'; version = $version; publisher = 'local'
  description = 'Theme based on traditional Japanese colors, matching the Wa terminal. Dark + light.'
  engines = @{ vscode = '^1.80.0' }; categories = @('Themes')
  contributes = @{ themes = $contrib }
}
$pkg | ConvertTo-Json -Depth 5 | Set-Content -Encoding utf8NoBOM -LiteralPath (Join-Path $stage 'extension/package.json')

# .vsix packaging (a zip with a manifest)
@"
<?xml version="1.0" encoding="utf-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011" xmlns:d="http://schemas.microsoft.com/developer/vsx-schema-design/2011">
  <Metadata>
    <Identity Language="en-US" Id="wa" Version="$version" Publisher="local" />
    <DisplayName>Wa</DisplayName>
    <Description xml:space="preserve">Theme based on traditional Japanese colors. Dark + light.</Description>
    <Categories>Themes</Categories>
    <Properties><Property Id="Microsoft.VisualStudio.Code.Engine" Value="^1.80.0" /></Properties>
  </Metadata>
  <Installation><InstallationTarget Id="Microsoft.VisualStudio.Code" /></Installation>
  <Dependencies />
  <Assets><Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true" /></Assets>
</PackageManifest>
"@ | Set-Content -Encoding utf8NoBOM -LiteralPath (Join-Path $stage 'extension.vsixmanifest')
'<?xml version="1.0" encoding="utf-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension=".json" ContentType="application/json" /><Default Extension=".vsixmanifest" ContentType="text/xml" /></Types>' |
  Set-Content -Encoding utf8NoBOM -LiteralPath (Join-Path $stage '[Content_Types].xml')

New-Item -ItemType Directory -Force $OutDir | Out-Null
$vsix = Join-Path (Resolve-Path $OutDir) "wa-$version.vsix"
Remove-Item -Force -LiteralPath $vsix -ErrorAction SilentlyContinue
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($stage, $vsix)
Remove-Item -Recurse -Force -LiteralPath $stage
"Package: $vsix"

if (-not $NoInstall) { & code --install-extension $vsix --force }
