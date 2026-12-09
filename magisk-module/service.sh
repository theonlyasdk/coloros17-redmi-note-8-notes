#!/system/bin/sh
while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 2
done

stop horae 2>/dev/null
stop oplus_gaia 2>/dev/null

# Resize ZRAM from 3 GB to 2 GB (lz4)
swapoff /dev/block/zram0 2>/dev/null
echo 1 > /sys/block/zram0/reset 2>/dev/null
echo lz4 > /sys/block/zram0/comp_algorithm 2>/dev/null
echo 2147483648 > /sys/block/zram0/disksize 2>/dev/null
mkswap /dev/block/zram0 2>/dev/null
swapon /dev/block/zram0 2>/dev/null

# Memory & I/O tuning
echo 60 > /proc/sys/vm/swappiness 2>/dev/null
echo 60 > /proc/sys/vm/vfs_cache_pressure 2>/dev/null
echo 5 > /proc/sys/vm/dirty_background_ratio 2>/dev/null
echo 15 > /proc/sys/vm/dirty_ratio 2>/dev/null
echo deadline > /sys/block/mmcblk0/queue/scheduler 2>/dev/null
echo 256 > /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null

# Schedutil max smoothness tuning
echo 0 > /sys/devices/system/cpu/cpufreq/policy0/schedutil/up_rate_limit_us 2>/dev/null
echo 40000 > /sys/devices/system/cpu/cpufreq/policy0/schedutil/down_rate_limit_us 2>/dev/null
echo 0 > /sys/devices/system/cpu/cpufreq/policy4/schedutil/up_rate_limit_us 2>/dev/null
echo 40000 > /sys/devices/system/cpu/cpufreq/policy4/schedutil/down_rate_limit_us 2>/dev/null

# Adreno 610 max smoothness (600 MHz floor, adrenoboost=3, 500ms idle timer)
echo 3 > /sys/class/kgsl/kgsl-3d0/devfreq/adrenoboost 2>/dev/null
echo 500 > /sys/class/kgsl/kgsl-3d0/idle_timer 2>/dev/null
echo 4 > /sys/class/kgsl/kgsl-3d0/min_pwrlevel 2>/dev/null
echo 600000000 > /sys/class/kgsl/kgsl-3d0/devfreq/min_freq 2>/dev/null

# Pin SurfaceFlinger critical rendering threads & HWC to big A73 cores (4-7)
SF_PID=$(pidof surfaceflinger)
if [ -n "$SF_PID" ]; then
  for TID in $(ls /proc/$SF_PID/task/); do
    COMM=$(cat /proc/$SF_PID/task/$TID/comm 2>/dev/null)
    case "$COMM" in
      surfaceflinger|RenderEngine|TimerDispatch|app|HwcAsyncWorker)
        taskset -p f0 "$TID" >/dev/null 2>&1
        ;;
    esac
  done
fi
HWC_PID=$(pidof android.hardware.graphics.composer@2.4-service)
[ -n "$HWC_PID" ] && taskset -p f0 "$HWC_PID" >/dev/null 2>&1

SHIZUKU_LIB=$(find /data/app -name "libshizuku.so" 2>/dev/null | head -n 1)
if [ -n "$SHIZUKU_LIB" ]; then
  "$SHIZUKU_LIB" >/dev/null 2>&1
fi
