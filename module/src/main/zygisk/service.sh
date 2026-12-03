#!/system/bin/sh
MODDIR=${0%/*}
until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 1; done
mkdir -p /storage/emulated/0/Android/data/com.eevee.android/files
chmod 0777 /storage/emulated/0/Android/data/com.eevee.android/files
