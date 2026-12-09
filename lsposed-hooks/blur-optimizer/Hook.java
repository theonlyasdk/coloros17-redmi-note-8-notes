package com.ginkgo.bluroptimizer;

import android.view.SurfaceControl;
import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

public class Hook implements IXposedHookLoadPackage {
    private static int scaleRadius(int r) {
        if (r <= 0) return r;
        int scaled = Math.round(r * 0.55f);
        if (scaled < 12) scaled = Math.min(r, 12);
        if (scaled > 42) scaled = 42;
        return scaled;
    }

    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpparam) throws Throwable {
        if (!"android".equals(lpparam.packageName)
                && !"com.android.systemui".equals(lpparam.packageName)
                && !"com.android.launcher".equals(lpparam.packageName)) {
            return;
        }

        try {
            XposedHelpers.findAndHookMethod(
                "android.view.SurfaceControl$Transaction",
                lpparam.classLoader,
                "setBackgroundBlurRadius",
                SurfaceControl.class, int.class,
                new XC_MethodHook() {
                    @Override
                    protected void beforeHookedMethod(MethodHookParam param) {
                        int r = (Integer) param.args[1];
                        if (r > 0) {
                            param.args[1] = scaleRadius(r);
                            try {
                                XposedHelpers.callMethod(param.thisObject, "setBackgroundBlurScale", param.args[0], 0.40f);
                            } catch (Throwable ignored) {}
                        }
                    }
                }
            );
        } catch (Throwable ignored) {}

        try {
            XposedHelpers.findAndHookMethod(
                "android.view.SurfaceControl$Transaction",
                lpparam.classLoader,
                "setBackgroundBlurRadius",
                SurfaceControl.class, int.class, float[].class,
                new XC_MethodHook() {
                    @Override
                    protected void beforeHookedMethod(MethodHookParam param) {
                        int r = (Integer) param.args[1];
                        if (r > 0) {
                            param.args[1] = scaleRadius(r);
                            try {
                                XposedHelpers.callMethod(param.thisObject, "setBackgroundBlurScale", param.args[0], 0.40f);
                            } catch (Throwable ignored) {}
                        }
                    }
                }
            );
        } catch (Throwable ignored) {}

        for (String m : new String[]{"setBlurRadius", "setBackgroundBlurRadius"}) {
            try {
                XposedHelpers.findAndHookMethod(
                    "com.android.internal.graphics.drawable.BackgroundBlurDrawable",
                    lpparam.classLoader,
                    m,
                    int.class,
                    new XC_MethodHook() {
                        @Override
                        protected void beforeHookedMethod(MethodHookParam param) {
                            int r = (Integer) param.args[0];
                            if (r > 0) param.args[0] = scaleRadius(r);
                        }
                    }
                );
            } catch (Throwable ignored) {}
        }

        if ("com.android.systemui".equals(lpparam.packageName) || "com.android.launcher".equals(lpparam.packageName)) {
            try {
                Class<?> blurParamCls = XposedHelpers.findClass("com.oplus.posteffect.BlurParam", lpparam.classLoader);
                XposedBridge.hookAllConstructors(blurParamCls, new XC_MethodHook() {
                    @Override
                    protected void afterHookedMethod(MethodHookParam param) {
                        try {
                            int r = XposedHelpers.getIntField(param.thisObject, "blurRadius");
                            if (r > 0) XposedHelpers.setIntField(param.thisObject, "blurRadius", scaleRadius(r));
                        } catch (Throwable ignored) {}
                    }
                });
            } catch (Throwable ignored) {}

            try {
                Class<?> gaussCls = XposedHelpers.findClass("com.oplus.effectengine.blur.OplusGaussianBlurRendererImpl", lpparam.classLoader);
                XposedBridge.hookAllMethods(gaussCls, "setParam", new XC_MethodHook() {
                    @Override
                    protected void afterHookedMethod(MethodHookParam param) {
                        try {
                            int r = XposedHelpers.getIntField(param.thisObject, "radius");
                            if (r > 0) XposedHelpers.setIntField(param.thisObject, "radius", scaleRadius(r));
                        } catch (Throwable ignored) {}
                    }
                });
            } catch (Throwable ignored) {}
        }
    }
}
