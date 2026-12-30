Put your azan recording here as:   assets/audio/adhan.mp3
(use a short file, 20-40 seconds, that you are allowed to use).
Then run patch_android.ps1 (Windows) or patch_android.sh once. It copies the file to
android/app/src/main/res/raw/adhan.mp3 so the notification can play it.
Without this file the prayer notification still comes, with the normal phone sound.
