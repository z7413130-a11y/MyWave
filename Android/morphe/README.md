# MyWave Android 0.6.0 — Native Navigation

This source overlay targets the supplied Spotify 9.2.4.2644 (148916300) APK, SHA256 `997b1abe9c5f47df677d3d2d8ec05d5333e968fa89f51cc1cddfc03aad7ec82c`, and upstream Morphe commit `81dd47540b02b4c02ffb2588392048e9322d1c5e`. MyWave is independently selectable; Spicetify extensions is an automatic dependency. No MyWave Settings entry, ActivityTracker injection, post-render tab insertion, or dialog fallback is used.

## Implementation

- Extend the native tab identity and insert the Wave model in the native raw and rendered collections, so Spotify renders its own bottom navigation. Insert between Search and Library; leave original tab identities unchanged. Use native Soundwave icon, English/Russian resources and native state.
- Register the exact `spotify:internal:mywave` route with the stock router and screen factory. The route has a distinct native root and a Fragment hosting the existing MyWave interface. Dispatch and active-state mapping use the native navigation chain. This is code intended for native routing, not a confirmed on-device implementation.
- Fail at patch time on incompatible method signatures, register layouts or resource table. Do not silently restore the old implementation.
- Keep the existing live-library bridge, playback commands and ranker. This version still operates on liked tracks, with the limitations of 0.5.2; it does not add AI or infinite queue.

## Build and verification

Replace `Android/morphe` in the MyWave repository with this directory, and replace `.github/workflows/android-morphe.yml`. Remove obsolete `MyWaveNavigation.java` and `MyWaveNavigationTest.java`. Do not change other platforms or the root license. The other included Android files are unchanged baseline components. Run **MyWave Android - Native navigation**; artifact name `MyWave-Android-Morphe-0.6.0`. CI compiles upstream, checks native bridge classes in the .mpp, and archives the corresponding modified source. If package authentication fails, use the repository secret `MORPHE_PACKAGES_TOKEN` with appropriate read access. Never publish the original Spotify APK.

Local validation: 22 JS tests pass, 25 navigation and 22 routing DEX checks pass against the supplied APK. Overlay applied successfully to a clean upstream snapshot; its Extensions registry and ActivityTracker remained unchanged. The actual Gradle compilation was attempted but could not start: the environment cannot resolve services.gradle.org to download Gradle 9.7.1. No .mpp was built here, no APK was patched or installed, and runtime navigation is not yet verified. CI and patching the exact original APK must succeed before testing on a phone. Keep a recoverable original installation and avoid deleting existing app data unnecessarily.

## License

Morphe native overlay is intended for use in the GPL-3.0 upstream bundle; its license is supplied separately. Preserve upstream notices and provide corresponding source when distributing the modified bundle. Existing independent core and repository MIT license are unchanged.
