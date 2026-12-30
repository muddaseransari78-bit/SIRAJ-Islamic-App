# Notifications ke liye Android settings (dobara chalane se koi nuqsan nahi). Project folder me chalayen.
$ErrorActionPreference = 'Stop'
$m = 'android\app\src\main\AndroidManifest.xml'
$x = Get-Content $m -Raw
foreach ($p in 'INTERNET','POST_NOTIFICATIONS','RECEIVE_BOOT_COMPLETED','VIBRATE','ACCESS_COARSE_LOCATION','ACCESS_FINE_LOCATION','SCHEDULE_EXACT_ALARM','USE_FULL_SCREEN_INTENT') {
  if ($x -notmatch "android.permission.$p") {
    $perm = "`n    <uses-permission android:name=`"android.permission.$p`"/>"
    $x = $x -replace '(<manifest[^>]*>)', ('$1' + $perm)
  }
}
if ($x -notmatch 'ScheduledNotificationReceiver') {
  $rc = @"

        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
    </application>
"@
  $x = $x -replace '</application>', $rc
}
$x = $x -replace 'android:label="[^"]*"', 'android:label="SIRAJ"'
Set-Content $m $x

$kts = 'android\app\build.gradle.kts'
$grv = 'android\app\build.gradle'
if (Test-Path $kts) {
  $g = Get-Content $kts -Raw
  $g = $g -replace 'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 23'
  if ($g -notmatch 'isCoreLibraryDesugaringEnabled') {
    $g = $g -replace 'compileOptions\s*\{', "compileOptions {`n        isCoreLibraryDesugaringEnabled = true"
    $g += "`ndependencies {`n    coreLibraryDesugaring(`"com.android.tools:desugar_jdk_libs:2.0.4`")`n}`n"
  }
  Set-Content $kts $g
} elseif (Test-Path $grv) {
  $g = Get-Content $grv -Raw
  $g = $g -replace 'minSdkVersion\s+flutter\.minSdkVersion', 'minSdkVersion 23'
  if ($g -notmatch 'coreLibraryDesugaringEnabled') {
    $g = $g -replace 'compileOptions\s*\{', "compileOptions {`n        coreLibraryDesugaringEnabled true"
    $g += "`ndependencies {`n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'`n}`n"
  }
  Set-Content $grv $g
}
Write-Host 'Android patch mukammal.' -ForegroundColor Green

# azan sound: copy assets\audio\adhan.mp3 to android res\raw
if (Test-Path 'assets\audio\adhan.mp3') {
  New-Item -ItemType Directory -Force 'android\app\src\main\res\raw' | Out-Null
  Copy-Item 'assets\audio\adhan.mp3' 'android\app\src\main\res\raw\adhan.mp3' -Force
  Write-Host 'adhan.mp3 copy ho gayi.'
} else {
  Write-Host 'Note: assets\audio\adhan.mp3 nahi mili - azan ki awaz ke liye woh file rakh kar yeh script dobara chalayen.'
}
