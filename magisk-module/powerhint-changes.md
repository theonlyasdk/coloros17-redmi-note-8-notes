# PowerHAL (`powerhint.json`) Changes for Blur & Smooth Rendering

On this ROM, `/vendor/etc/powerhint.json` (used by `android.hardware.power-service.lineage-libperfmgr`) only raised `GPUMinFreq` to `600000000` (600 MHz) during `EXPENSIVE_RENDERING` and did not boost big CPU cores or the GPU memory bus.

To overlay it systemlessly with Magisk:
1. Copy `/vendor/etc/powerhint.json` to `/data/adb/modules/ginkgo_c17_perf/system/vendor/etc/powerhint.json`.
2. Under `Actions`, change the `EXPENSIVE_RENDERING` `GPUMinFreq` entry from `600000000` to `900000000` (900 MHz).
3. Add these actions to the `Actions` array:

```json
{
  "PowerHint": "EXPENSIVE_RENDERING",
  "Node": "GPUBusMinFreq",
  "Duration": 0,
  "Value": "5195"
},
{
  "PowerHint": "EXPENSIVE_RENDERING",
  "Node": "GPUForceClkOn",
  "Duration": 0,
  "Value": "1"
},
{
  "PowerHint": "EXPENSIVE_RENDERING",
  "Node": "GPUForceRailOn",
  "Duration": 0,
  "Value": "1"
},
{
  "PowerHint": "EXPENSIVE_RENDERING",
  "Node": "CPUBigClusterMinFreq",
  "Duration": 0,
  "Value": "1536000"
}
```
