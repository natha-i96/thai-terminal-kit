<#
.SYNOPSIS
    Diagnose Thai language readiness across Windows Terminal, PowerShell, Git, Env, and VS Code / Cursor.
.DESCRIPTION
    Run locally (.\doctor.ps1) or directly via:
      irm https://raw.githubusercontent.com/natha-i96/thai-terminal-kit/main/doctor.ps1 | iex
#>

$ErrorActionPreference = 'SilentlyContinue'

$pass = 0
$warn = 0
$fail = 0

function Report-Check {
    param(
        [ValidateSet('PASS','WARN','FAIL')]
        [string]$Status,
        [string]$Area,
        [string]$Detail,
        [string]$Fix = ""
    )
    switch ($Status) {
        'PASS' { $script:pass++; $color = 'Green';  $tag = '[PASS]' }
        'WARN' { $script:warn++; $color = 'Yellow'; $tag = '[WARN]' }
        'FAIL' { $script:fail++; $color = 'Red';    $tag = '[FAIL]' }
    }
    Write-Host ("{0,-6} {1,-24} {2}" -f $tag, $Area, $Detail) -ForegroundColor $color
    if ($Fix) {
        Write-Host ("       -> Fix: {0}" -f $Fix) -ForegroundColor DarkGray
    }
}

Write-Host ""
Write-Host "=== Thai Terminal Kit Doctor (v2.0) ===" -ForegroundColor Cyan
Write-Host ""

# 1. Code page & Console encoding
$cpRaw = (& chcp.com 2>$null) -join ' '
if ($cpRaw -match '65001') {
    Report-Check PASS "Console Code Page" "UTF-8 (65001)"
} else {
    Report-Check FAIL "Console Code Page" "Not UTF-8 ($cpRaw)" "Run .\install.ps1 or add 'chcp 65001' to PowerShell profile"
}

$inCp  = [Console]::InputEncoding.CodePage
$outCp = [Console]::OutputEncoding.CodePage
if ($inCp -eq 65001 -and $outCp -eq 65001) {
    Report-Check PASS "Console Input/Output" "Input=65001, Output=65001"
} else {
    Report-Check FAIL "Console Input/Output" "Input=$inCp, Output=$outCp" "Set [Console]::InputEncoding and OutputEncoding to UTF-8 in `$PROFILE"
}

# 2. Installed Fonts (DirectWrite check via PresentationCore, fallback to registry)
$fontNames = @()
try {
    Add-Type -AssemblyName PresentationCore -ErrorAction Stop
    $fontNames = [System.Windows.Media.Fonts]::SystemFontFamilies | ForEach-Object { $_.Source }
} catch {
    $regFonts = Get-ItemProperty "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts" -ErrorAction SilentlyContinue
    if ($regFonts) { $fontNames = $regFonts.PSObject.Properties.Name }
}

$hasGeist   = ($fontNames | Where-Object { $_ -match '^Geist Mono' }).Count -gt 0
$hasAnuphan = ($fontNames | Where-Object { $_ -match '^Anuphan Terminal' }).Count -gt 0
if ($hasGeist -and $hasAnuphan) {
    Report-Check PASS "Fonts (Geist+Anuphan)" "Geist Mono & Anuphan Terminal installed"
} else {
    $missing = @()
    if (-not $hasGeist)   { $missing += "Geist Mono" }
    if (-not $hasAnuphan) { $missing += "Anuphan Terminal" }
    Report-Check FAIL "Fonts (Geist+Anuphan)" ("Missing: " + ($missing -join ", ")) "Run .\install.ps1 to install fonts"
}

# 3. Windows Terminal settings
$wtPaths = @(
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json",
    "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
)
$foundWt = $wtPaths | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($foundWt) {
    try {
        $raw = Get-Content -LiteralPath $foundWt -Raw -Encoding UTF8
        $clean = ($raw -split "`r?`n" | Where-Object { $_ -notmatch '^\s*//' }) -join "`n"
        $cfg = $clean | ConvertFrom-Json

        $tm = $cfg.'compatibility.textMeasurement'
        if ($tm -eq 'wcswidth') {
            Report-Check PASS "WT textMeasurement" "wcswidth (2-cell Sara Am cursor alignment)"
        } else {
            $shown = if ($tm) { $tm } else { "default (graphemes)" }
            Report-Check WARN "WT textMeasurement" "$shown (Sara Am U+0E33 may drift cursor in CLI/TUI)" 'Set "compatibility.textMeasurement": "wcswidth" in WT settings.json'
        }

        $face = $cfg.profiles.defaults.font.face
        $ch   = $cfg.profiles.defaults.font.cellHeight
        if ($face -match 'Anuphan Terminal' -and $ch) {
            Report-Check PASS "WT Font & LineHeight" "face='$face', cellHeight='$ch'"
        } else {
            Report-Check WARN "WT Font & LineHeight" "face='$face', cellHeight='$ch'" "Run .\install.ps1 to set 'Geist Mono, Anuphan Terminal' & cellHeight '1.45'"
        }
    } catch {
        Report-Check WARN "WT settings.json" "Could not parse $foundWt" "Check JSON syntax in Windows Terminal settings"
    }
} else {
    Report-Check WARN "Windows Terminal" "settings.json not found (not installed?)"
}

# 4. PowerShell Version & PSReadLine
$psVer = $PSVersionTable.PSVersion
$psrl  = (Get-Module PSReadLine | Select-Object -First 1).Version
if (-not $psrl) {
    $psrl = (Get-Module -ListAvailable PSReadLine | Sort-Object Version -Descending | Select-Object -First 1).Version
}
if ($psVer.Major -ge 7) {
    Report-Check PASS "PowerShell & PSReadLine" "PS $psVer, PSReadLine $psrl"
} elseif ($psrl -and $psrl -ge [Version]"2.2.0") {
    Report-Check PASS "PowerShell & PSReadLine" "PS $psVer, PSReadLine $psrl"
} else {
    Report-Check WARN "PowerShell & PSReadLine" "PS $psVer, PSReadLine $psrl (older Thai paste/edit support)" "Install PowerShell 7: winget install Microsoft.PowerShell"
}

# 5. ExecutionPolicy
$ep = Get-ExecutionPolicy
if ($ep -eq 'Restricted') {
    Report-Check FAIL "ExecutionPolicy" "Restricted (PowerShell profile will not load)" "Set-ExecutionPolicy -Scope CurrentUser RemoteSigned"
} else {
    Report-Check PASS "ExecutionPolicy" "$ep"
}

# 6. Git UTF-8 settings
if (Get-Command git -ErrorAction SilentlyContinue) {
    $qp = (& git config --global core.quotepath 2>$null)
    $ce = (& git config --global i18n.commitEncoding 2>$null)
    $le = (& git config --global i18n.logOutputEncoding 2>$null)
    if ($qp -eq 'false' -and $ce -eq 'utf-8' -and $le -eq 'utf-8') {
        Report-Check PASS "Git UTF-8 Config" "core.quotepath=false, commit/log=utf-8"
    } else {
        Report-Check WARN "Git UTF-8 Config" "quotepath='$qp', commit='$ce', log='$le'" "Run .\install.ps1 to configure Git UTF-8 for Thai filenames & logs"
    }
} else {
    Report-Check WARN "Git UTF-8 Config" "git not installed (skipped)"
}

# 7. User Environment Variables
$pyUtf8 = [Environment]::GetEnvironmentVariable("PYTHONUTF8", "User")
$lessCh = [Environment]::GetEnvironmentVariable("LESSCHARSET", "User")
$langEv = [Environment]::GetEnvironmentVariable("LANG", "User")
$edEv   = [Environment]::GetEnvironmentVariable("EDITOR", "User")
if ($pyUtf8 -eq '1' -and $lessCh -eq 'utf-8' -and $langEv -match 'UTF-8') {
    Report-Check PASS "User Env (UTF-8)" "PYTHONUTF8=$pyUtf8, LESSCHARSET=$lessCh, LANG=$langEv, EDITOR='$edEv'"
} else {
    Report-Check WARN "User Env (UTF-8)" "PYTHONUTF8='$pyUtf8', LESSCHARSET='$lessCh', LANG='$langEv', EDITOR='$edEv'" "Run .\install.ps1 to set persistent UTF-8 User Env variables"
}

# 8. VS Code / Cursor Integrated Terminal
$ideTargets = @(
    @{ name = "VS Code"; path = "$env:APPDATA\Code\User\settings.json" },
    @{ name = "Cursor";  path = "$env:APPDATA\Cursor\User\settings.json" }
)
foreach ($ide in $ideTargets) {
    if (-not (Test-Path $ide.path)) { continue }
    $raw = Get-Content -LiteralPath $ide.path -Raw -Encoding UTF8
    $hasFont = $raw -match 'Anuphan Terminal'
    $hasLH   = $raw -match '"terminal\.integrated\.lineHeight"'
    if ($hasFont -and $hasLH) {
        Report-Check PASS "$($ide.name) Terminal" "Configured with Anuphan Terminal + lineHeight"
    } else {
        Report-Check WARN "$($ide.name) Terminal" "Not configured for Thai terminal kit yet" "Run .\install.ps1 to configure $($ide.name) integrated terminal"
    }
}

Write-Host ""
Write-Host ("Summary: {0} passed, {1} warnings, {2} failed" -f $pass, $warn, $fail) -ForegroundColor Cyan
Write-Host ""
Write-Host "Visual Thai test line:" -ForegroundColor Gray
$thaiSample = [System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String("ICDguYDguIHguKEg4LmA4Lin4Lil4LiyIOC5gOC4niDguYTguJsg4LmE4Lih4LmI4LmA4Lib4LmH4LiZIHwg4LiB4LizIOC4l+C4syDguIjguLPguIHguLHguJQg4LiZ4LmJ4LizIHwg4Lit4Liw4LmE4LijIOC4h+C4sOC4h+C4syDguKPguLHguIHguKnguLIg4LmE4LiB4LmIIHwg4LiN4Li14LmI4Lib4Li44LmI4LiZIOC4geC4leC4seC4jeC4jeC4uSDguITguLjguJMg4LiT4LiT"))
Write-Host $thaiSample -ForegroundColor White
Write-Host ""
