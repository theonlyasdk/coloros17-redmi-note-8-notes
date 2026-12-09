# Running a ColorOS 17 Port on a Redmi Note 8 (ginkgo): What Slows It Down and How We Fixed It

These are notes from testing and tuning a [ColorOS](https://www.coloros.com/) 17 port (built from a OnePlus `PLK110` system image on top of a Xiaomi vendor and [Floppy Kernel](https://github.com/Floppy1280/floppy_kernel_ginkgo)) on a [Redmi Note 8 (ginkgo)](https://wiki.lineageos.org/devices/ginkgo/).

The goal was simple: figure out **why** a port that looks smooth in short clips feels laggy, drains battery, and stutters on older budget hardware, fix as much of it as possible first without root and then with root, and document everything cleanly before moving back to [LineageOS](https://lineageos.org/).

---

## The Hardware Reality

The Redmi Note 8 was released in 2019 with modest specs compared to the flagship phone ColorOS 17 was built for:

- **Processor:** Qualcomm Snapdragon 665 (4 performance Cortex-A73 cores up to 2.0 GHz + 4 efficiency Cortex-A53 cores up to 1.8 GHz)
- **Graphics:** Adreno 610 GPU
- **Memory:** 4 GB RAM (~3.55 GB usable by Android)
- **Storage:** eMMC 5.1 flash (much slower than modern UFS storage)
- **Display:** 1080x2340 at 60 Hz

ColorOS 17 on a modern OnePlus phone expects 12–24 GB of RAM, UFS storage, a 120 Hz+ display, and OnePlus hardware controllers. When you move that software onto a 4 GB eMMC device, several quiet problems add up.

---

## Why the Port Lagged and Drained Battery

When we inspected the running phone over [ADB (Android Debug Bridge)](https://developer.android.com/tools/adb), we found that the sluggishness was not just "heavy animations." It came from a few specific mismatches:

### 1. Nothing Was Compiled Ahead of Time
Android apps normally get partially compiled into native machine code by [Android Runtime (ART)](https://source.android.com/docs/core/runtime/configure) so they open quickly and scroll smoothly. On this port, out of nearly 300 packages, **zero** were compiled (`0` in `speed` or `speed-profile` mode). Even the status bar (`SystemUI`), launcher, settings, and Chrome were stuck in uncompiled `verify` mode, forcing the CPU to translate code on the fly every time you opened anything.

### 2. Heavy Background Services on 4 GB of RAM
With only two user apps installed ([Shizuku](https://shizuku.rikka.app/) and [Matte](https://github.com/nathanrodrigues2111/matte)), **3.4 GB out of 3.5 GB** of RAM was already full, leaving roughly 120 MB free and pushing almost 900 MB into compressed memory ([ZRAM](https://docs.kernel.org/admin-guide/blockdev/zram.html)).

A large chunk of that memory was taken by ColorOS background services that stay alive constantly:
- The Shelf / Assistant Screen (`com.coloros.assistantscreen`) alone ran **three separate processes** using roughly 380–540 MB of RAM.
- Tracing, telemetry, and AI profiling services (`onetrace`, `deepthinker`, `obrain`, `aiunit`, `aimemory`, `appsense`, `olc`, `smartsidebar`, `securepay`, and HeyTap store/search services) took roughly 100 MB each.
- Because `vm.swappiness` was set to `100` on a 3 GB ZRAM disk, the kernel's swap thread (`kswapd0`) constantly compressed and decompressed memory in the background, causing short UI freezes whenever an app needed memory.

### 3. A Missing Charger Hardware Service Caused a 3 ms CPU Loop
This was the biggest hidden battery drain. Inside `system_server` (Android's core system process), ColorOS's `OplusBatteryServiceFeature` kept trying to connect to a OnePlus `ICharger` hardware service that does not exist on a Xiaomi Redmi Note 8.

Instead of giving up after failing once, it retried and logged `getIChargerService fail` roughly **every 3 to 4 milliseconds**. Over 49 minutes of uptime, `system_server` burned more than **10 minutes of CPU time**, and Android's `servicemanager` burned over a minute of CPU just handling failed lookups.

### 4. Broken Thermal and Performance Daemons
The port included OnePlus background daemons looking for OnePlus hardware files:
- `horae` (Oplus's thermal daemon) kept failing to read `/proc/shell-temp` (which does not exist in the Xiaomi kernel) and misread skin temperature as `-40°C`.
- [SurfaceFlinger](https://source.android.com/docs/core/graphics/surfaceflinger-windowmanager) (the part of Android that puts frames on your screen) kept calling a Qualcomm Performance HAL 2.2 service that was missing in the Xiaomi vendor layer, while the actual power service on the phone was LineageOS's `libperfmgr`.

### 5. Conflicting Display Configs Made Graphics Work Harder
Two configuration files disagreed on how screen layers should be cached:
- ColorOS's `my_product/build.prop` enabled SurfaceFlinger's layer cache (`debug.sf.disable_client_composition_cache=0`).
- Xiaomi's `vendor/build.prop` loaded afterward and turned that cache **off** (`debug.sf.disable_client_composition_cache=1`).

Turning off that cache forced the Adreno 610 GPU to redraw unchanged screen layers over and over, leading to thousands of missed frames. On top of that, SurfaceFlinger's main rendering threads were being scheduled onto the phone's slower A53 efficiency cores instead of its faster A73 performance cores.

### 6. Real-Time Frosted Glass Blur Overwhelmed the GPU
ColorOS 17 uses multi-pass Kawase blur and layered [AGSL shaders](https://developer.android.com/develop/ui/views/graphics/agsl) for frosted glass panels, dialogs, and notification cards. On a flagship GPU this looks effortless, but on an Adreno 610 at 1080p, drawing large full-resolution blur passes caused frame times to jump past the 16.6 ms budget needed for 60 fps.

---

## What You Can Fix Without Root

You do **not** need root to get a large portion of the speed improvement. With just USB debugging and [ADB](https://developer.android.com/tools/adb):

1. **Compile the system UI and your apps ahead of time** using `cmd package compile` (`speed` for `SystemUI`, launcher, settings, Chrome, and core apps; `speed-profile` for everything else). This immediately cuts app launch stutter.
2. **Disable safe telemetry, AI profiling, and unused background services** via `pm disable-user --user 0`.
3. **Turn on Android's [Cached Apps Freezer](https://source.android.com/docs/core/perf/cached-apps-freezer)** (`use_freezer=true`) so background apps are paused instead of waking up the CPU.
4. **Make notifications readable with [Matte](https://github.com/nathanrodrigues2111/matte)** (if you don't want real-time blur): Matte sets `debug.systemui.gaussblur_level=3` and restarts `SystemUI` so notification cards become solid dark and readable without root.
5. **Keep animations on, just slightly snappier:** Leaving animation scales at `0.5x` and ColorOS app startup speed at `2` (Fast) keeps transitions smooth without making the UI feel abrupt.

*(Note: On this ColorOS 17 port, [Shizuku](https://shizuku.rikka.app/) runs over ADB, but ColorOS blocks ADB's `GRANT_RUNTIME_PERMISSIONS` permission because the usual "Disable permission monitoring" toggle is missing from Developer Options. You can still run ADB commands directly from a PC.)*

Ready-to-run script: [non-root-optimize.ps1](adb-scripts/non-root-optimize.ps1)

---

## What Needed Root (Magisk + Vector)

Non-root ADB cannot fix the protected ColorOS apps (ColorOS refuses `pm disable-user` and `pm uninstall` on allowlisted packages like Shelf, HeyTap Market, and OLC), and it cannot fix the boot-time hardware mismatches (`ICharger`, `horae`, `/vendor/build.prop` overrides, GPU clocks, or ZRAM).

To fix those, we rooted with [Magisk](https://github.com/topjohnwu/Magisk), enabled Zygisk, installed [Vector](https://github.com/JingMatrix/Vector) (an actively maintained [LSPosed](https://github.com/LSPosed/LSPosed) fork that supports newer Android versions), and added [PlayIntegrityFork](https://github.com/osm0sis/PlayIntegrityFork) so banking/Play Integrity checks could still be configured.

### 1. Systemless Magisk Module (`ginkgo_c17_perf`)
- **Boot properties ([post-fs-data.sh](magisk-module/post-fs-data.sh)):**
  - Re-enabled SurfaceFlinger's layer cache (`debug.sf.disable_client_composition_cache=0`) and window blur support (`ro.surface_flinger.supports_background_blur=1`).
  - Enabled USAP app pre-forking (`dalvik.vm.usap_pool_enabled=true`) for faster app cold starts.
  - Turned off `horae` (`persist.sys.horae.enable=0`), display tracing (`debug.sf.oplus_display_trace.enable=0`), Bluetooth HCI packet logging, and cleared the missing Qualcomm Perf HAL reference (`ro.vendor.extension_library`).
  - Silenced `OplusBatteryServiceFeature` debug log spam (`log.tag.OplusBatteryServiceFeature=S`).
- **Runtime tuning ([service.sh](magisk-module/service.sh)):**
  - Resized ZRAM from 3 GB down to **2 GB** (`lz4`), lowered `vm.swappiness` from `100` to `60`, lowered `vm.vfs_cache_pressure` to `60`, and tuned dirty writeback ratios (`5` / `15`) for smoother eMMC storage writes.
  - Switched the eMMC storage scheduler from `cfq` to `deadline` and raised read-ahead to `256` KB.
  - Adjusted the Linux [schedutil](https://docs.kernel.org/scheduler/schedutil.html) CPU governor's `down_rate_limit_us` from `2000` (2 ms) to `40000` (40 ms) so CPU cores don't drop speed in the middle of a single 16.6 ms scroll frame.
  - Pinned `surfaceflinger`, `RenderEngine`, `TimerDispatch`, and the hardware composer (`composer@2.4`) to the 2.0 GHz Cortex-A73 performance cores (`taskset -p f0`, CPUs 4–7).
  - Auto-started [Shizuku](https://shizuku.rikka.app/) on boot.

### 2. Fixing the 3 ms `ICharger` Loop ([icharger-fix](lsposed-hooks/icharger-fix/Hook.java))
Using Vector, we hooked `com.android.server.OplusBatteryServiceFeature.connectIChargerService()` inside the `android` system process and replaced it with a no-op. Once loaded, `system_server` stopped spamming `servicemanager` every 3 ms, and `servicemanager` dropped completely out of the top CPU consumers in `dumpsys cpuinfo`.

### 3. Making Real-Time Blur Smooth Without Disabling It ([blur-optimizer](lsposed-hooks/blur-optimizer/Hook.java) + [powerhint notes](magisk-module/powerhint-changes.md))
Instead of turning blur off, we attacked the GPU cost from three angles:
- **Render blur at 40% resolution and cap huge radii:** Our Vector hook intercepts `SurfaceControl.Transaction.setBackgroundBlurRadius`, `BackgroundBlurDrawable`, and ColorOS's `BlurParam`, scaling blur down to `0.40x` resolution (roughly **6.25x fewer pixels** for the GPU to shade, while looking virtually identical as frosted glass) and capping flagship radii (`0.55x`, max `42`).
- **Keep SurfaceFlinger & RenderEngine on big A73 cores** (`CPUs 4–7`) so blur commands never stall on efficiency cores.
- **Boost Adreno 610 during blur:** Raised `adrenoboost` to `3`, set the idle GPU floor to `600 MHz` (`min_pwrlevel=4`), and updated `/vendor/etc/powerhint.json` via a Magisk overlay so `EXPENSIVE_RENDERING` boosts GPU clocks to `900 MHz`, big CPU cores to `1.54 GHz`, and the GPU memory bus up during active blur rendering.

### 4. Root-Disabling Protected ColorOS Bloat
With root, we disabled the protected packages that ColorOS refused to disable over non-root ADB (`assistantscreen`, `smartsidebar`, `olc`, `ota`, `sau`, `heytap.*`, `nearme.instant.card`, `cosa`), raising available RAM after boot from ~1.0 GB to roughly **1.25 GB** and keeping ZRAM swap usage low (around 22–41 MB right after boot).

Scripts: [root-debloat.ps1](adb-scripts/root-debloat.ps1) and [restore-packages.ps1](adb-scripts/restore-packages.ps1)

---

## Measured Results (Before vs. After)

| What Was Measured | Stock Port Baseline | After All Fixes |
| :--- | :--- | :--- |
| **Compiled packages (`speed` / `speed-profile`)** | `0` (all 289 on `verify` / uncompiled) | `12` `speed` + `27` `speed-profile` |
| **`OplusBatteryServiceFeature` log/lookup loop** | `438` lines / 35s (3 ms loop) | `0` (hooked via `IChargerFix`) |
| **Broken `horae` & `oplus_gaia` daemons** | Running (polling missing `/proc/shell-temp`) | Stopped (`0` running) |
| **SurfaceFlinger layer cache (`disable_client_composition_cache`)** | `1` (disabled by `/vendor/build.prop`) | `0` (enabled) |
| **`RenderEngine` / `SurfaceFlinger` CPU cores** | Scheduled on little A53 cores (`1–3`) | Pinned to big A73 cores (`4–7`) |
| **ZRAM & Swap after boot** | 3.0 GB ZRAM, `swappiness=100` (~900 MB used in normal idle) | 2.0 GB ZRAM, `swappiness=60` (~41 MB used after boot) |
| **Notification shade / blur frame benchmark (`SystemUI`)** | `7.40%` janky frames (`99th` percentile: `85ms`) | `6.33%` janky frames (`99th` percentile: `69ms`, `50th` GPU: `13ms`, `90th` GPU: `16ms`) |

---

## Should You Stay on This Port or Go Back to LineageOS?

Even after fixing all of these issues, a cross-device port on a 2019 4 GB phone is still fighting mismatches between OnePlus's Android 17 system layer and Xiaomi's older vendor HALs (for example, missing audio effects, occasional telephony/MMS permission differences, and higher baseline RAM usage than stock AOSP).

- **Go back to [LineageOS for ginkgo](https://wiki.lineageos.org/devices/ginkgo/)** if you want a reliable daily driver with good battery life, clean hardware support, and lower memory usage.
- **Only stay on a ColorOS 17 port** for fun, testing, or filming/showcasing the UI—and expect to apply fixes like the ones in this repository if you want it to feel responsive.

---

## Repository Contents

- Pre-built downloads (`ginkgo_c17_perf-v1.0.zip`, `IChargerFix-v1.0.apk`, `BlurOptimizer-v1.0.apk`) are available on the [Releases page](https://github.com/theonlyasdk/coloros17-redmi-note-8-notes/releases/latest).
- [adb-scripts/](adb-scripts/) — Non-root ADB optimization script, root debloat script, and package restore script.
- [magisk-module/](magisk-module/) — The `ginkgo_c17_perf` Magisk module (`module.prop`, `post-fs-data.sh`, `service.sh`, and `powerhint.json` edit notes).
- [lsposed-hooks/](lsposed-hooks/) — Source code and build notes for `IChargerFix` and `BlurOptimizer` (for [Vector](https://github.com/JingMatrix/Vector) / LSPosed).
- [LICENSE](LICENSE) — MIT License.
