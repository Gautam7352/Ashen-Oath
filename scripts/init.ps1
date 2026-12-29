# Ashen-Oath: environment bootstrap & health check for autonomous agents.
# Safe to run at the start of every session. Fails fast with actionable output.

$ErrorActionPreference = "Stop"

Write-Host "== Ashen-Oath init ==" -ForegroundColor Cyan

$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    Write-Host "Repo root: $repoRoot"

    $branch = git branch --show-current 2>$null
    if ([string]::IsNullOrWhiteSpace($branch)) { $branch = "(detached or unborn)" }
    Write-Host "Git branch: $branch"

    $status = git status --short
    if ($status) {
        Write-Host "Working tree has uncommitted changes:" -ForegroundColor Yellow
        $status | ForEach-Object { Write-Host "  $_" }
    } else {
        Write-Host "Working tree: clean"
    }

    $required = @(
        "AGENTS.md",
        ".agent\feature_list.json",
        ".agent\progress.md",
        "scripts\verify.ps1"
    )
    $missing = @()
    foreach ($rel in $required) {
        if (-not (Test-Path (Join-Path $repoRoot $rel))) {
            $missing += $rel
        }
    }
    if ($missing.Count -gt 0) {
        Write-Host "Missing required harness files:" -ForegroundColor Red
        $missing | ForEach-Object { Write-Host "  $_" }
        exit 1
    }

    # Stack check: Godot 4.x (GDScript)
    $godotPath = (Get-Command godot4, godot -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $godotPath) {
        $wingetGodot = Get-ChildItem -Path "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Filter "Godot*_console.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $wingetGodot) {
            $wingetGodot = Get-ChildItem -Path "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Filter "Godot*.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        }
        if ($wingetGodot) { $godotPath = $wingetGodot.FullName }
    }
    if ($godotPath) {
        Write-Host "Godot CLI: $godotPath" -ForegroundColor Green
    } else {
        Write-Host "Godot CLI: NOT INSTALLED (needed for AO-002 scaffold & headless verify)" -ForegroundColor Yellow
        Write-Host "  Install suggestion: winget install GodotEngine.GodotEngine" -ForegroundColor DarkGray
    }

    Write-Host "Harness files: OK" -ForegroundColor Green
    Write-Host "Next: read .agent/progress.md and run scripts/verify.ps1 after changes."
    exit 0
}
finally {
    Pop-Location
}
