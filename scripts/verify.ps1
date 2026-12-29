# Ashen-Oath: deterministic verification gate.
# Agents MUST run this before marking any feature or task complete.
# Exits 0 only when all enabled checks pass.

$ErrorActionPreference = "Stop"
$failures = @()

$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    Write-Host "== Ashen-Oath verify ==" -ForegroundColor Cyan

    # 1. Validate .agent/feature_list.json is parseable and follows the default-fail contract
    $featureFile = Join-Path $repoRoot ".agent\feature_list.json"
    if (Test-Path $featureFile) {
        try {
            $data = Get-Content -Raw -Path $featureFile | ConvertFrom-Json
            if ($null -eq $data.features) {
                $failures += "feature_list.json is missing top-level 'features' array."
            } else {
                $allowedStatuses = @("not_started", "in_progress", "failing", "passing", "blocked")
                $ids = @{}
                foreach ($f in $data.features) {
                    if ([string]::IsNullOrWhiteSpace($f.id)) {
                        $failures += "A feature entry is missing 'id'."
                    } elseif ($ids.ContainsKey($f.id)) {
                        $failures += "Duplicate feature id: $($f.id)"
                    } else {
                        $ids[$f.id] = $true
                    }
                    if ($allowedStatuses -notcontains $f.status) {
                        $failures += "Feature '$($f.id)' has invalid status '$($f.status)'."
                    }
                    if ($f.status -eq "passing" -and [string]::IsNullOrWhiteSpace($f.evidence)) {
                        $failures += "Feature '$($f.id)' is 'passing' without verification 'evidence'."
                    }
                }
                Write-Host "[OK] feature_list.json valid ($($data.features.Count) features)" -ForegroundColor Green
            }
        } catch {
            $failures += "feature_list.json failed to parse: $($_.Exception.Message)"
        }
    } else {
        $failures += "Missing .agent/feature_list.json"
    }

    # 2. Check AGENTS.md instruction budget (keep lean: <= 120 lines)
    $agentsPath = Join-Path $repoRoot "AGENTS.md"
    if (Test-Path $agentsPath) {
        $lineCount = (Get-Content -Path $agentsPath).Count
        if ($lineCount -gt 120) {
            $failures += "AGENTS.md has $lineCount lines (budget: <= 120). Move details into docs/ or .agent/workflows.md."
        } else {
            Write-Host "[OK] AGENTS.md budget ($lineCount / 120 lines)" -ForegroundColor Green
        }
    } else {
        $failures += "Missing AGENTS.md"
    }

    # 3. Quick secret-file hygiene check (never track .env / keys)
    $trackedSecrets = git ls-files 2>$null | Where-Object { $_ -match '(^|/)\.env($|\.)' -and $_ -notmatch '\.env\.example$' }
    if ($trackedSecrets) {
        $failures += "Tracked secret env file(s) detected: $($trackedSecrets -join ', ')"
    } else {
        Write-Host "[OK] No tracked .env secret files" -ForegroundColor Green
    }

    # 4. Stack-specific checks: Godot 4.x (GDScript)
    $projectGodot = Join-Path $repoRoot "project.godot"
    $godotPath = (Get-Command godot_console, godot4, godot -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $godotPath) {
        $wingetGodot = Get-ChildItem -Path "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Filter "Godot*_console.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $wingetGodot) {
            $wingetGodot = Get-ChildItem -Path "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Filter "Godot*.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        }
        if ($wingetGodot) { $godotPath = $wingetGodot.FullName }
    }
    if (Test-Path $projectGodot) {
        if (-not $godotPath) {
            $failures += "project.godot exists, but Godot 4 CLI is not installed."
        } else {
            $prevEap = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            $bootOutput = (& $godotPath --headless --quit --path $repoRoot 2>&1) | Out-String
            $bootCode = $LASTEXITCODE
            $ErrorActionPreference = $prevEap
            if ($bootCode -ne 0 -or $bootOutput -match "SCRIPT ERROR|Parse Error|Failed to load script") {
                $failures += "Godot headless boot check failed.`n$bootOutput"
            } else {
                Write-Host "[OK] Godot headless boot check passed (zero script errors)" -ForegroundColor Green
            }

            $unitTests = Join-Path $repoRoot "tests\run_tests.gd"
            if (Test-Path $unitTests) {
                & $godotPath --headless --path $repoRoot -s res://tests/run_tests.gd
                if ($LASTEXITCODE -ne 0) {
                    $failures += "GDScript unit tests failed (exit $LASTEXITCODE)."
                } else {
                    Write-Host "[OK] GDScript unit tests passed" -ForegroundColor Green
                }
            }
        }
    } else {
        Write-Host "[INFO] No project.godot yet (pre-scaffold); skipping Godot headless checks." -ForegroundColor DarkGray
    }

    if ($failures.Count -gt 0) {
        Write-Host ""
        Write-Host "Verification FAILED ($($failures.Count) issue(s)):" -ForegroundColor Red
        $failures | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
        exit 1
    }

    Write-Host ""
    Write-Host "Verification PASSED." -ForegroundColor Green
    exit 0
}
finally {
    Pop-Location
}
