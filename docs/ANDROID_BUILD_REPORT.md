# Android build
- File: BattleBakait.apk, 95879350 bytes, package com.battlebakait.game, version 1.0.0
- SHA-256: d4f303f3401a499323e17c77239454a0b8b5ab67c2185985cd2bdc74e4ae6d68
- Android 7.0 (API 24) or newer, target API 36, arm64-v8a and armeabi-v7a, landscape
- Checked: signature v2 and v3 valid, page-aligned, launcher entry present, only network permissions requested
- Signed with a throwaway test key that is not in Git. Google Play needs your own key, and an app signed with a new key cannot update this one: uninstall first.
- **Not tested on a phone, tablet or emulator.**
- To export again, set GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD, then run `godot --headless --export-release Android build/BattleBakait.apk`
