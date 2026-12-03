#!/system/bin/sh
SKIPUNZIP=0
ui_print "- EeveeSpotify for Android"
ui_print "- Zygisk を有効化してください"
set_perm_recursive "$MODPATH" 0 0 0755 0644
