# Re-enables packages disabled by either non-root-optimize.ps1 or root-debloat.ps1.
# Pass specific package names as arguments, or run with no arguments to check all disabled packages.

param(
    [string[]]$Packages
)

if (-not $Packages -or $Packages.Count -eq 0) {
    Write-Host "Currently disabled packages on the device:"
    adb shell pm list packages -d
    Write-Host "`nUsage: .\restore-packages.ps1 com.heytap.themestore com.coloros.smartsidebar"
    exit 0
}

foreach ($pkg in $Packages) {
    adb shell "su -c 'pm enable $pkg'" 2>$null
    if ($LASTEXITCODE -ne 0) {
        adb shell pm enable $pkg
    }
}
