# Vector (LSPosed) Hook Modules

These two small modules were built for [Vector](https://github.com/JingMatrix/Vector) (Zygisk LSPosed):

1. **`icharger-fix/` (`com.ginkgo.ichargerfix`)**
   - **Scope:** `android` (`system_server`)
   - **What it fixes:** Hooks `com.android.server.OplusBatteryServiceFeature.connectIChargerService()` and turns it into a no-op so `system_server` stops polling `servicemanager` every ~3 ms for a missing OnePlus `ICharger` HAL.

2. **`blur-optimizer/` (`com.ginkgo.bluroptimizer`)**
   - **Scope:** `android`, `com.android.systemui`, `com.android.launcher`
   - **What it fixes:** Hooks `SurfaceControl.Transaction.setBackgroundBlurRadius`, `BackgroundBlurDrawable`, and ColorOS's `BlurParam` / `OplusGaussianBlurRendererImpl` to render blur at `0.40x` scale and cap large flagship radii (`0.55x`, max `42`) for smoother 60 fps rendering on Adreno 610.

## Building an APK from Source

Each folder needs only `javac`, Android SDK `android.jar` (`platforms/android-35/android.jar`), and Android `build-tools` (`d8`, `aapt2`, `zipalign`, `apksigner`), plus minimal `compileOnly` stubs for `de.robv.android.xposed.*` (since Vector provides the Xposed API at runtime).
