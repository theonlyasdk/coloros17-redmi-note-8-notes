package com.ginkgo.ichargerfix;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodReplacement;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

public class Hook implements IXposedHookLoadPackage {
    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpparam) throws Throwable {
        if (!"android".equals(lpparam.packageName)) return;
        XposedHelpers.findAndHookMethod(
            "com.android.server.OplusBatteryServiceFeature",
            lpparam.classLoader,
            "connectIChargerService",
            XC_MethodReplacement.DO_NOTHING
        );
    }
}
