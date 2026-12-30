<#
Sets up this environment on a Windows PC, checks it, and writes a report.

From the repository folder:

    powershell -ExecutionPolicy Bypass -File tools\setup-windows.ps1

Safe to run again: it keeps what is already installed. Add -CheckOnly to change nothing.

It installs Rokit (pinned, checksum checked), the tools in rokit.toml, and Rojo's Studio plugin.
It only looks at Studio, Claude and Blender. It never changes Claude's settings, opens a game,
or sends anything anywhere.

Results: VERIFIED (ran and worked), FAILED, UNVERIFIED (could not be tried), YOUR ACTION.
Works with the Windows PowerShell 5.1 that every PC has. Keep this file in plain ASCII for it.
#>
param([switch]$CheckOnly)

$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

$RokitVersion = '1.2.0'
$RokitHash = 'f9ba1704014ff67d51e8005f605955c7c26d2429a5312a9419dc477fc310e96d'
$RokitUrl = "https://github.com/rojo-rbx/rokit/releases/download/v$RokitVersion/rokit-$RokitVersion-windows-x86_64.zip"

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
New-Item -ItemType Directory -Force "$root\build" | Out-Null

$results = New-Object System.Collections.ArrayList
function Add-Result($State, $What, $Detail) {
    [void]$results.Add([pscustomobject]@{ State = $State; What = $What; Detail = $Detail })
    Write-Host ("{0,-12} {1}: {2}" -f $State, $What, $Detail)
}

# Runs a program. Returns its exit code and its text, errors included.
function Invoke-Tool($Program, [string[]]$Arguments) {
    if (-not (Get-Command $Program -ErrorAction SilentlyContinue)) {
        return @{ Code = -1; Text = "$Program was not found" }
    }
    $text = (& $Program @Arguments 2>&1 | ForEach-Object { "$_" }) -join "`n"
    return @{ Code = $LASTEXITCODE; Text = $text.Trim() }
}
function Get-LastLine($Text) { return ($Text -split "`n" | Where-Object { $_.Trim() } | Select-Object -Last 1) }

# --- Git
$git = Invoke-Tool 'git' @('--version')
if ($git.Code -eq 0) { Add-Result 'VERIFIED' 'Git' $git.Text }
else { Add-Result 'YOUR ACTION' 'Git' 'Install it from https://git-scm.com/downloads, then run this again' }

# --- Rokit
$rokitBin = Join-Path $env:USERPROFILE '.rokit\bin'
if ((Test-Path $rokitBin) -and ($env:PATH -notlike "*$rokitBin*")) { $env:PATH = "$rokitBin;$env:PATH" }
if (-not (Get-Command 'rokit' -ErrorAction SilentlyContinue) -and -not $CheckOnly) {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $work = Join-Path $root 'build\rokit-setup'
        New-Item -ItemType Directory -Force $work | Out-Null
        Invoke-WebRequest $RokitUrl -OutFile "$work\rokit.zip" -UseBasicParsing
        $hash = (Get-FileHash "$work\rokit.zip" -Algorithm SHA256).Hash.ToLower()
        if ($hash -ne $RokitHash) { throw "the download does not match the expected checksum ($hash)" }
        Expand-Archive "$work\rokit.zip" $work -Force
        & "$work\rokit.exe" self-install | Out-Host
        $env:PATH = "$rokitBin;$env:PATH"
    }
    catch { Add-Result 'FAILED' 'Rokit download' $_.Exception.Message }
}
$rokit = Invoke-Tool 'rokit' @('--version')
if ($rokit.Code -eq 0) { Add-Result 'VERIFIED' 'Rokit' $rokit.Text }
else { Add-Result 'FAILED' 'Rokit' $rokit.Text }

# --- The pinned tools
$tools = [ordered]@{}
foreach ($line in Get-Content "$root\rokit.toml") {
    if ($line -match '^([\w-]+)\s*=\s*"(.+)@(.+)"') { $tools[$Matches[1]] = @{ Source = $Matches[2]; Version = $Matches[3] } }
}
if ($rokit.Code -eq 0 -and -not $CheckOnly) {
    $sources = @($tools.Values | ForEach-Object { $_.Source })
    [void](Invoke-Tool 'rokit' (@('trust') + $sources))
    $install = Invoke-Tool 'rokit' @('install')
    if ($install.Code -ne 0) { Add-Result 'FAILED' 'rokit install' $install.Text }
}
foreach ($name in $tools.Keys) {
    $found = Invoke-Tool $name @('--version')
    $wanted = $tools[$name].Version
    if ($found.Code -eq 0 -and $found.Text -like "*$wanted*") { Add-Result 'VERIFIED' $name (Get-LastLine $found.Text) }
    else { Add-Result 'FAILED' $name "expected version $wanted, got: $($found.Text)" }
}

# --- The checks. A checkout with other line endings would fail them for no good reason.
$checks = @(
    @{ What = 'Starter game'; Arguments = @('run', 'tools/check', 'template') },
    @{ What = 'Tools'; Arguments = @('run', 'tools/selftest') },
    @{ What = 'Skills'; Arguments = @('run', 'tools/check-skills') }
)
foreach ($check in $checks) {
    $run = Invoke-Tool 'lune' $check.Arguments
    if ($run.Code -eq 0) { Add-Result 'VERIFIED' $check.What (Get-LastLine $run.Text) }
    else { Add-Result 'FAILED' $check.What $run.Text }
}

# --- Roblox Studio: only looks, except for Rojo's plugin
$roblox = Join-Path $env:LOCALAPPDATA 'Roblox'
$studio = Get-ChildItem "$roblox\Versions\*\RobloxStudioBeta.exe" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($studio) {
    Add-Result 'VERIFIED' 'Roblox Studio is installed' $studio.VersionInfo.FileVersion
    if (-not $CheckOnly) {
        $plugin = "$roblox\Plugins\RojoManagedPlugin.rbxm"
        if (Test-Path $plugin) { Copy-Item $plugin "$root\build\RojoManagedPlugin.backup.rbxm" -Force }
        $install = Invoke-Tool 'rojo' @('plugin', 'install')
        if ($install.Code -eq 0 -and (Test-Path $plugin)) { Add-Result 'VERIFIED' 'Rojo plugin file' 'Installed. Restart Studio to load it' }
        else { Add-Result 'FAILED' 'Rojo plugin' $install.Text }
    }
}
else { Add-Result 'YOUR ACTION' 'Roblox Studio' 'Not found. Install it from https://create.roblox.com' }

if (Test-Path "$roblox\mcp.bat") { Add-Result 'VERIFIED' 'Studio connection file' 'mcp.bat is there' }
else { Add-Result 'YOUR ACTION' 'Studio connection' 'Turn on "Enable Studio as MCP server" (docs/STUDIO_SETUP.md, part 1)' }

# --- Which Claude settings name the Studio connection? Prints file names only, never their contents.
$settings = @(
    @{ App = 'Claude Code'; Path = "$env:USERPROFILE\.claude.json" },
    @{ App = 'Claude Desktop'; Path = "$env:APPDATA\Claude\claude_desktop_config.json" },
    @{ App = 'Claude Desktop'; Path = "$env:LOCALAPPDATA\Packages\Claude_*\LocalCache\Roaming\Claude\claude_desktop_config.json" }
)
$connected = $false
foreach ($setting in $settings) {
    foreach ($file in @(Get-ChildItem $setting.Path -ErrorAction SilentlyContinue)) {
        $text = Get-Content $file.FullName -Raw
        $count = ([regex]::Matches($text, 'mcp\.bat')).Count
        if ($count -ge 1 -and $env:LOCALAPPDATA -match ' ' -and $text -match '%LOCALAPPDATA%[^"]*mcp\.bat') {
            $connected = $true
            Add-Result 'YOUR ACTION' "$($setting.App) settings" 'Your Windows user name has a space, so Studio cannot start from %LOCALAPPDATA%. Use the full path (docs/STUDIO_SETUP.md, "If something fails")'
        }
        elseif ($count -eq 1) { $connected = $true; Add-Result 'VERIFIED' "$($setting.App) settings" 'Studio is set up once. Whether it answers: UNVERIFIED until Claude lists the open Studios' }
        elseif ($count -gt 1) { $connected = $true; Add-Result 'YOUR ACTION' "$($setting.App) settings" "Studio is set up $count times. One is enough" }
    }
}
if (-not $connected) { Add-Result 'YOUR ACTION' 'Claude' 'Not connected to Studio yet (docs/STUDIO_SETUP.md, part 1)' }

# --- Blender is optional
$blender = Get-ChildItem "$env:ProgramFiles\Blender Foundation\Blender *\blender.exe" -ErrorAction SilentlyContinue |
    Sort-Object FullName -Descending | Select-Object -First 1
if ($blender) {
    $version = Invoke-Tool $blender.FullName @('--version')
    Add-Result 'VERIFIED' 'Blender' (($version.Text -split "`n")[0])
}
else { Add-Result 'UNVERIFIED' 'Blender' 'Not found. Optional: only for making models on this PC' }

# --- Report
$report = "$root\build\windows-report.txt"
$lines = @("Windows check, $(Get-Date -Format 'yyyy-MM-dd HH:mm')", '')
$lines += $results | ForEach-Object { "{0,-12} {1}: {2}" -f $_.State, $_.What, $_.Detail }
$lines | Set-Content $report -Encoding UTF8

$failed = @($results | Where-Object { $_.State -eq 'FAILED' }).Count
$yours = @($results | Where-Object { $_.State -eq 'YOUR ACTION' }).Count
Write-Host "`n$failed failed, $yours need you. Saved in build\windows-report.txt"
if ($failed -gt 0) { exit 1 }
exit 0
