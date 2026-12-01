# Original APK asset support

The original Adobe AIR client is not bundled or redistributed. A locally created resource ZIP can be imported from Downloads or selected using the Godot file chooser. It must contain manifest.json with schema=1 and sprites/<key>.png entries listed in original_pack.gd. A valid pack replaces the fallback room tiles, HUD, buttons, resource icons, loot graphics and portraits. The full-body characters are still fallback sprites; proprietary animation timelines are not interpreted yet.

For private builds, put the local ZIP at godot/original_assets.zip (gitignored). Do not commit the original APK or its proprietary assets. The runtime import keeps the ZIP in user://. Android document picker/storage access varies by OS and is not covered by the headless tests.
