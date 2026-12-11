<#
.SYNOPSIS
    Remove Geist Mono + Anuphan Terminal per-user font registrations installed by thai-terminal-kit.
#>

$ErrorActionPreference = 'SilentlyContinue'
$regPath = "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts"

$names = @(
    "Anuphan Terminal (TrueType)",
    "Anuphan Terminal Bold (TrueType)",
    "Geist Mono (TrueType)",
    "Geist Mono Italic (TrueType)",
    "Geist Mono Medium (TrueType)",
    "Geist Mono Medium Italic (TrueType)",
    "Geist Mono SemiBold (TrueType)",
    "Geist Mono SemiBold Italic (TrueType)",
    "Geist Mono Bold (TrueType)",
    "Geist Mono Bold Italic (TrueType)"
)

foreach ($n in $names) {
    $val = (Get-ItemProperty -Path $regPath -Name $n -ErrorAction SilentlyContinue).$n
    if ($val) {
        Remove-ItemProperty -Path $regPath -Name $n -ErrorAction SilentlyContinue
        if (Test-Path $val) {
            Remove-Item -LiteralPath $val -Force -ErrorAction SilentlyContinue
        }
        Write-Host "Removed: $n" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "Fonts unregistered. To restore Windows Terminal settings, rename settings.json.thai-kit.bak back to settings.json." -ForegroundColor Cyan
