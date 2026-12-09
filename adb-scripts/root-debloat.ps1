# Root-only debloat for ColorOS-protected packages (requires Magisk/KernelSU su access).
# Optional: remove com.heytap.themestore or com.coloros.smartsidebar if you actively use them.

$protectedPkgs = @(
    "com.coloros.assistantscreen",
    "com.coloros.smartsidebar",
    "com.oplus.olc",
    "com.oplus.ota",
    "com.oplus.sau",
    "com.heytap.market",
    "com.heytap.quicksearchbox",
    "com.heytap.themestore",
    "com.nearme.instant.card",
    "com.oplus.cosa"
)

foreach ($pkg in $protectedPkgs) {
    adb shell "su -c 'pm disable $pkg; am force-stop $pkg 2>/dev/null'"
}
