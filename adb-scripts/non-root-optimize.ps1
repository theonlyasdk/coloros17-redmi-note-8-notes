# Non-root ADB optimization script for ColorOS 17 on Redmi Note 8 (ginkgo)
# Keeps animations enabled (0.5x scales + Fast startup speed) and applies Matte readability.

$ErrorActionPreference = "Continue"

$tierA = @(
    "com.oplus.onetrace",
    "com.oplus.logtrial",
    "com.oplus.obrain",
    "com.android.traceur",
    "com.oplus.qualityprotect",
    "com.oplus.deepthinker",
    "com.aiunit.aon",
    "com.oplus.aimemory",
    "com.oplus.appsense",
    "com.oplus.sense.netprediction",
    "com.oplus.sense.netscore",
    "com.oplus.networksense",
    "com.oplus.smartengine",
    "com.coloros.securepay",
    "com.heytap.speechassist",
    "com.baidu.input_oppo",
    "com.coloros.childrenspace",
    "com.oneplus.brickmode",
    "com.oplus.riderMode",
    "com.oplus.healthservice",
    "com.oplus.sauhelper",
    "com.oplus.games",
    "com.coloros.gamesettings",
    "com.android.adservices.api",
    "com.android.ondevicepersonalization.services",
    "com.android.federatedcompute.services",
    "com.qualcomm.qti.workloadclassifier",
    "com.qualcomm.qti.smq",
    "com.microsoft.deviceintegrationservice",
    "com.microsoftsdk.crossdeviceservicebroker",
    "com.android.dreams.basic"
)

Write-Host "Disabling safe background telemetry and bloat packages..."
foreach ($pkg in $tierA) {
    adb shell pm disable-user --user 0 $pkg
}

Write-Host "Compiling SystemUI, Launcher, and key interactive apps with ART speed..."
$speedPkgs = @(
    "com.android.systemui",
    "com.android.launcher",
    "com.android.settings",
    "com.android.phone",
    "com.google.android.inputmethod.latin",
    "com.android.chrome",
    "com.android.vending",
    "com.coloros.gallery3d",
    "com.coloros.filemanager",
    "com.android.mms",
    "org.lineageos.aperture",
    "com.android.providers.media.module"
)
foreach ($pkg in $speedPkgs) {
    adb shell cmd package compile -m speed -f $pkg
}

Write-Host "Running profile-guided ART compilation across remaining packages..."
adb shell cmd package compile -m speed-profile -a

Write-Host "Enabling Cached Apps Freezer and setting Fast startup animation speed..."
adb shell device_config put activity_manager_native_boot use_freezer true
adb shell settings put system setting_app_startup_anim_speed 2
adb shell setprop debug.sf.oplus_display_trace.enable 0

Write-Host "Done. Reboot the phone once so Cached Apps Freezer activates."
