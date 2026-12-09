#!/system/bin/sh
resetprop -n ro.surface_flinger.supports_background_blur 1
resetprop -n debug.sf.disable_client_composition_cache 0
resetprop -n debug.sf.oplus_display_trace.enable 0
resetprop -n debug.sf.late.app.duration 11500000
resetprop -n debug.sf.earlyGl.app.duration 13500000
resetprop -n debug.sf.enable_adpf_cpu_hint 1
resetprop -n debug.renderengine.blur_cache true
resetprop -n debug.systemui.gaussblur_level -1
resetprop -n persist.sys.oplus.anim_level 1
resetprop -d ro.vendor.extension_library
resetprop -n dalvik.vm.usap_pool_enabled true
resetprop -n persist.sys.horae.enable 0
resetprop -n persist.sys.oplus.bt.cache_hcilog_mode 0
resetprop -n persist.sys.oplus.bt.switch_log.enable false
resetprop -n persist.sys.oplus.bt.diagnose_tool_on false
resetprop -n log.tag.OplusBatteryServiceFeature S
