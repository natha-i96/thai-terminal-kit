<#
.SYNOPSIS
    Install Geist Mono + Anuphan Terminal fonts and configure Windows Terminal + PowerShell UTF-8 for Thai CLI/TUI usage.
.DESCRIPTION
    Per-user installation (no Administrator privileges required).
    Supports running locally (.\install.ps1) or directly via:
      irm https://raw.githubusercontent.com/natha-i96/thai-terminal-kit/main/install.ps1 | iex
#>

[CmdletBinding()]
param(
    [switch]$SkipTerminalConfig,
    [switch]$SkipPowerShellProfile,
    [switch]$SkipEnvAndGit,
    [int]$FontSize = 12,
    [string]$CellHeight = "1.45"
)

$ErrorActionPreference = 'Stop'

Write-Host ""
Write-Host "=== Thai Terminal Kit Installer ===" -ForegroundColor Cyan
Write-Host "Fonts: Geist Mono + Anuphan Terminal (SIL OFL 1.1)" -ForegroundColor Gray
Write-Host ""

# 1. Locate or download fonts directory
$cleanupTemp = $null
$rootDir = if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot "fonts\AnuphanTerminal"))) {
    $PSScriptRoot
} else {
    Write-Host "[1/5] Downloading thai-terminal-kit from GitHub..." -ForegroundColor Yellow
    $tempBase = Join-Path $env:TEMP ("thai-terminal-kit-" + [Guid]::NewGuid().ToString("N").Substring(0, 8))
    New-Item -ItemType Directory -Force -Path $tempBase | Out-Null
    $zipPath = Join-Path $tempBase "kit.zip"
    Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/natha-i96/thai-terminal-kit/archive/refs/heads/main.zip" -OutFile $zipPath
    Expand-Archive -Path $zipPath -DestinationPath $tempBase -Force
    $cleanupTemp = $tempBase
    Join-Path $tempBase "thai-terminal-kit-main"
}

try {
    # 2. Install fonts per-user (no Admin needed)
    Write-Host "[2/5] Installing fonts (per-user)..." -ForegroundColor Yellow
    $destDir = Join-Path $env:LOCALAPPDATA "Microsoft\Windows\Fonts"
    New-Item -ItemType Directory -Force -Path $destDir | Out-Null

    $regPath = "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts"
    if (-not (Test-Path $regPath)) {
        New-Item -Path $regPath -Force | Out-Null
    }

    if (-not ("ThaiTermFontApi" -as [type])) {
        Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class ThaiTermFontApi {
    [DllImport("gdi32.dll", CharSet = CharSet.Unicode)]
    public static extern int AddFontResourceW(string lpszFilename);
    [DllImport("user32.dll", CharSet = CharSet.Auto)]
    public static extern bool SendNotifyMessage(IntPtr hWnd, uint Msg, UIntPtr wParam, IntPtr lParam);
}
"@
    }

    $fontMap = @(
        @{ rel = "fonts\AnuphanTerminal\AnuphanTerminal-Regular.ttf"; name = "Anuphan Terminal (TrueType)" },
        @{ rel = "fonts\AnuphanTerminal\AnuphanTerminal-Bold.ttf";    name = "Anuphan Terminal Bold (TrueType)" },
        @{ rel = "fonts\GeistMono\GeistMono-Regular.ttf";             name = "Geist Mono (TrueType)" },
        @{ rel = "fonts\GeistMono\GeistMono-Italic.ttf";              name = "Geist Mono Italic (TrueType)" },
        @{ rel = "fonts\GeistMono\GeistMono-Medium.ttf";              name = "Geist Mono Medium (TrueType)" },
        @{ rel = "fonts\GeistMono\GeistMono-MediumItalic.ttf";        name = "Geist Mono Medium Italic (TrueType)" },
        @{ rel = "fonts\GeistMono\GeistMono-SemiBold.ttf";            name = "Geist Mono SemiBold (TrueType)" },
        @{ rel = "fonts\GeistMono\GeistMono-SemiBoldItalic.ttf";      name = "Geist Mono SemiBold Italic (TrueType)" },
        @{ rel = "fonts\GeistMono\GeistMono-Bold.ttf";                name = "Geist Mono Bold (TrueType)" },
        @{ rel = "fonts\GeistMono\GeistMono-BoldItalic.ttf";          name = "Geist Mono Bold Italic (TrueType)" }
    )

    foreach ($item in $fontMap) {
        $src = Join-Path $rootDir $item.rel
        if (-not (Test-Path $src)) {
            throw "Missing font file: $src"
        }
        $fileName = Split-Path $src -Leaf
        $dest = Join-Path $destDir $fileName
        try {
            Copy-Item -LiteralPath $src -Destination $dest -Force -ErrorAction Stop
        } catch {
            # If the font is currently locked by an open terminal, write with a versioned filename
            $base = [System.IO.Path]::GetFileNameWithoutExtension($fileName)
            $ext  = [System.IO.Path]::GetExtension($fileName)
            $dest = Join-Path $destDir ($base + "-" + (Get-Date -Format "yyyyMMddHHmmss") + $ext)
            Copy-Item -LiteralPath $src -Destination $dest -Force
        }
        Set-ItemProperty -Path $regPath -Name $item.name -Value $dest
        [void][ThaiTermFontApi]::AddFontResourceW($dest)
    }
    [void][ThaiTermFontApi]::SendNotifyMessage([IntPtr]0xffff, 0x001D, [UIntPtr]::Zero, [IntPtr]::Zero)
    Write-Host "      Installed Geist Mono (8 styles) + Anuphan Terminal (Regular, Bold)." -ForegroundColor Green

    # 3. Configure Windows Terminal settings.json
    if (-not $SkipTerminalConfig) {
        Write-Host "[3/5] Configuring Windows Terminal..." -ForegroundColor Yellow
        $wtCandidates = @(
            "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
            "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json",
            "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
        )
        $updatedAny = $false
        foreach ($wtPath in $wtCandidates) {
            if (-not (Test-Path $wtPath)) { continue }

            $bakPath = "$wtPath.thai-kit.bak"
            if (-not (Test-Path $bakPath)) {
                Copy-Item -LiteralPath $wtPath -Destination $bakPath -Force
            }

            $raw = Get-Content -LiteralPath $wtPath -Raw -Encoding UTF8
            # Strip simple full-line // comments if present before parsing
            $cleanJson = ($raw -split "`r?`n" | Where-Object { $_ -notmatch '^\s*//' }) -join "`n"
            $cfg = $cleanJson | ConvertFrom-Json

            $cfg | Add-Member -NotePropertyName "compatibility.textMeasurement" -NotePropertyValue "wcswidth" -Force

            if (-not $cfg.PSObject.Properties["profiles"]) {
                $cfg | Add-Member -NotePropertyName "profiles" -NotePropertyValue ([PSCustomObject]@{})
            }
            if (-not $cfg.profiles.PSObject.Properties["defaults"]) {
                $cfg.profiles | Add-Member -NotePropertyName "defaults" -NotePropertyValue ([PSCustomObject]@{})
            }

            $fontObj = [PSCustomObject]@{
                face       = "Geist Mono, Anuphan Terminal"
                size       = $FontSize
                cellHeight = $CellHeight
            }
            $cfg.profiles.defaults | Add-Member -NotePropertyName "font" -NotePropertyValue $fontObj -Force
            $cfg.profiles.defaults | Add-Member -NotePropertyName "padding" -NotePropertyValue "8, 10, 8, 10" -Force

            $outJson = $cfg | ConvertTo-Json -Depth 20
            [System.IO.File]::WriteAllText($wtPath, $outJson, [System.Text.UTF8Encoding]::new($false))
            Write-Host "      Updated: $wtPath" -ForegroundColor Green
            Write-Host "      Backup:  $bakPath" -ForegroundColor Gray
            $updatedAny = $true
        }
        if (-not $updatedAny) {
            Write-Host "      Windows Terminal settings.json not found (skipped). Set font manually to: Geist Mono, Anuphan Terminal" -ForegroundColor DarkYellow
        }
    } else {
        Write-Host "[3/5] Skipping Windows Terminal config (-SkipTerminalConfig)." -ForegroundColor Gray
    }

    # 4. Configure PowerShell UTF-8 profile (idempotent)
    if (-not $SkipPowerShellProfile) {
        Write-Host "[4/5] Configuring PowerShell UTF-8 profile..." -ForegroundColor Yellow

        $profileTargets = @($PROFILE.CurrentUserCurrentHost)
        if ($PSVersionTable.PSVersion.Major -lt 7 -and (Get-Command pwsh -ErrorAction SilentlyContinue)) {
            $pwshProf = & pwsh -NoProfile -Command '$PROFILE.CurrentUserCurrentHost' 2>$null
            if ($pwshProf) { $profileTargets += $pwshProf }
        }
        $profileTargets = $profileTargets | Select-Object -Unique

        $startMarker = "# >>> thai-terminal-kit >>>"
        $endMarker   = "# <<< thai-terminal-kit <<<"
        $editorLine  = if (Get-Command code -ErrorAction SilentlyContinue) {
            'if (-not $env:EDITOR) { $env:EDITOR = "code --wait" }'
        } else {
            '# Tip: set $env:EDITOR = "code --wait" for Ctrl+G external editor in CLI tools'
        }
        $block = @"
$startMarker
try {
    `$null = & chcp.com 65001 2>`$null
    `$utf8NoBom = [System.Text.UTF8Encoding]::new(`$false)
    [Console]::InputEncoding  = `$utf8NoBom
    [Console]::OutputEncoding = `$utf8NoBom
    `$OutputEncoding           = `$utf8NoBom
} catch {}
`$PSDefaultParameterValues['Out-File:Encoding']    = 'utf8'
`$PSDefaultParameterValues['Set-Content:Encoding'] = 'utf8'
`$PSDefaultParameterValues['Add-Content:Encoding'] = 'utf8'
`$PSDefaultParameterValues['Export-Csv:Encoding']  = 'utf8'
$editorLine
$endMarker
"@

        foreach ($profPath in $profileTargets) {
            $profDir = Split-Path $profPath -Parent
            if (-not (Test-Path $profDir)) {
                New-Item -ItemType Directory -Force -Path $profDir | Out-Null
            }
            $existing = if (Test-Path $profPath) { Get-Content -LiteralPath $profPath -Raw -Encoding UTF8 } else { "" }
            if ($null -eq $existing) { $existing = "" }

            $pattern = "(?s)$([regex]::Escape($startMarker)).*?$([regex]::Escape($endMarker))"
            if ($existing -match $pattern) {
                $updated = [regex]::Replace($existing, $pattern, $block)
            } elseif ([string]::IsNullOrWhiteSpace($existing)) {
                $updated = $block + "`r`n"
            } else {
                $updated = $existing.TrimEnd() + "`r`n`r`n" + $block + "`r`n"
            }
            [System.IO.File]::WriteAllText($profPath, $updated, [System.Text.UTF8Encoding]::new($false))
            Write-Host "      Updated profile: $profPath" -ForegroundColor Green
        }

        $ep = Get-ExecutionPolicy -Scope CurrentUser
        if ($ep -eq "Restricted" -or $ep -eq "Undefined") {
            $eff = Get-ExecutionPolicy
            if ($eff -eq "Restricted") {
                Write-Host "      Note: ExecutionPolicy is Restricted. Run once:" -ForegroundColor DarkYellow
                Write-Host "            Set-ExecutionPolicy -Scope CurrentUser RemoteSigned" -ForegroundColor White
            }
        }
    } else {
        Write-Host "[4/5] Skipping PowerShell profile (-SkipPowerShellProfile)." -ForegroundColor Gray
    }

    # 5. Configure Git UTF-8 and persistent User Environment Variables for CLI/Agent subprocesses
    if (-not $SkipEnvAndGit) {
        Write-Host "[5/5] Configuring Git UTF-8 & User environment variables..." -ForegroundColor Yellow
        if (Get-Command git -ErrorAction SilentlyContinue) {
            & git config --global core.quotepath false
            & git config --global i18n.commitEncoding utf-8
            & git config --global i18n.logOutputEncoding utf-8
            Write-Host "      Git UTF-8 configured (core.quotepath=false, commit/log=utf-8)." -ForegroundColor Green
        } else {
            Write-Host "      git not found (skipped git config)." -ForegroundColor Gray
        }

        if (-not [Environment]::GetEnvironmentVariable("PYTHONUTF8", "User")) {
            [Environment]::SetEnvironmentVariable("PYTHONUTF8", "1", "User")
        }
        if (-not [Environment]::GetEnvironmentVariable("LESSCHARSET", "User")) {
            [Environment]::SetEnvironmentVariable("LESSCHARSET", "utf-8", "User")
        }
        if ((Get-Command code -ErrorAction SilentlyContinue) -and -not [Environment]::GetEnvironmentVariable("EDITOR", "User")) {
            [Environment]::SetEnvironmentVariable("EDITOR", "code --wait", "User")
        }
        Write-Host "      User Env configured (PYTHONUTF8=1, LESSCHARSET=utf-8)." -ForegroundColor Green
    } else {
        Write-Host "[5/5] Skipping Git & User Env config (-SkipEnvAndGit)." -ForegroundColor Gray
    }

    Write-Host ""
    Write-Host "Done! Please close and reopen Windows Terminal to apply the new fonts & settings." -ForegroundColor Cyan
    Write-Host ""
} finally {
    if ($cleanupTemp -and (Test-Path $cleanupTemp)) {
        Remove-Item -LiteralPath $cleanupTemp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
