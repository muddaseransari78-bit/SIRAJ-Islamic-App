#!/usr/bin/env bash
# Mac/Linux: Android settings patch (idempotent). Python3 chahiye.
set -e
python3 - <<'PY'
import re,os
m='android/app/src/main/AndroidManifest.xml'; x=open(m).read()
for p in ['INTERNET','POST_NOTIFICATIONS','RECEIVE_BOOT_COMPLETED','VIBRATE','ACCESS_COARSE_LOCATION','ACCESS_FINE_LOCATION','SCHEDULE_EXACT_ALARM','USE_FULL_SCREEN_INTENT']:
    if 'android.permission.'+p not in x:
        x=re.sub(r'(<manifest[^>]*>)',lambda mo:mo.group(1)+'\n    <uses-permission android:name="android.permission.%s"/>'%p,x,1)
if 'ScheduledNotificationReceiver' not in x:
    rc='''
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
    </application>'''
    x=x.replace('</application>',rc,1)
x=re.sub(r'android:label="[^"]*"','android:label="SIRAJ"',x)
open(m,'w').write(x)
for f,kts in (('android/app/build.gradle.kts',True),('android/app/build.gradle',False)):
    if not os.path.exists(f): continue
    g=open(f).read()
    g=re.sub(r'minSdk\s*=\s*flutter\.minSdkVersion','minSdk = 23',g)
    g=re.sub(r'minSdkVersion\s+flutter\.minSdkVersion','minSdkVersion 23',g)
    if 'oreLibraryDesugaring' not in g:
        if kts:
            g=re.sub(r'compileOptions\s*\{','compileOptions {\n        isCoreLibraryDesugaringEnabled = true',g,1)
            g+='\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")\n}\n'
        else:
            g=re.sub(r'compileOptions\s*\{','compileOptions {\n        coreLibraryDesugaringEnabled true',g,1)
            g+="\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'\n}\n"
    open(f,'w').write(g)
    break
import shutil
src='assets/audio/adhan.mp3'
if os.path.exists(src):
    os.makedirs('android/app/src/main/res/raw',exist_ok=True)
    shutil.copyfile(src,'android/app/src/main/res/raw/adhan.mp3')
    print('adhan.mp3 copy ho gayi.')
else:
    print('Note: assets/audio/adhan.mp3 nahi mili - azan ki awaz ke liye woh file rakh kar yeh script dobara chalayen.')
print('Android patch mukammal.')
PY
