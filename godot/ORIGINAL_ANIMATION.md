# Original AIR data restoration (local pack)

Version 429 animation streams from the supplied APK use per-frame display-list layers: alpha followed by a 2D affine transform when visible. The runtime reads the locally converted little-endian float32 frames and original texture atlas rectangles. It does not execute SWF code.

The restored pack contains 1,056 decoded timelines / 39,162 frames, original atlas PNGs and 133 extracted MP3 sounds. The renderer uses the original layer order and transformations. Playback is currently set to 24 FPS (source timing not verified). Default clothing, dynamic slot substitution, custom tints, and some multi-frame texture regions are still incomplete. The premium type uses the base rat timeline until a correct customization mapping is recovered.

Import the locally generated The-Rats-restored-assets.zip via the existing Resources button. No proprietary APK asset is committed to this public repository. Existing small resource packs still work. Server logic and the full original scene hierarchy are not recovered by this animation decoder.
