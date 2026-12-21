param(
    [string]$Godot = $env:GODOT,
    [switch]$Test,
    [switch]$Balance,
    [switch]$Export
)
$ErrorActionPreference = "Stop"
if (-not $Godot) {
    $Godot = (Get-Command godot -ErrorAction Stop).Source
}
$Godot = (Resolve-Path -LiteralPath $Godot).Path
$oldAppData = $env:APPDATA
$oldLocal = $env:LOCALAPPDATA
Push-Location $PSScriptRoot
function Invoke-GameEngine {
    & $Godot --headless --path . @args
    if ($LASTEXITCODE -ne 0) { throw "Godot failed ($LASTEXITCODE) $args" }
}
try {
    foreach ($dir in @('.work','dist')) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        New-Item -ItemType File -Force -Path "$dir/.gdignore" | Out-Null
    }
    Invoke-GameEngine --import
    if ($Test -or $Balance) {
        $env:APPDATA = (New-Item -ItemType Directory -Force -Path '.work/test-profile').FullName
        $env:LOCALAPPDATA = $env:APPDATA
        if ($Test) { Invoke-GameEngine --script res://tests/smoke.gd }
        if ($Balance) { Invoke-GameEngine --script res://tests/balance.gd }
        $env:APPDATA = $oldAppData
        $env:LOCALAPPDATA = $oldLocal
    }
    if ($Export) {
        Invoke-GameEngine --export-release 'Windows Desktop' dist/StayF2P.exe
        Invoke-GameEngine --script res://tests/notices.gd
        Get-Item -LiteralPath 'dist/StayF2P.exe'
    }
} finally {
    $env:APPDATA = $oldAppData
    $env:LOCALAPPDATA = $oldLocal
    Pop-Location
}
