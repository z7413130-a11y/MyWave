# MyWave Android 0.6.1 — Native Navigation / Resource fix

This source overlay targets the supplied Spotify 9.2.4.2644 (148916300) APK, SHA256 `997b1abe9c5f47df677d3d2d8ec05d5333e968fa89f51cc1cddfc03aad7ec82c`, and upstream Morphe commit `81dd47540b02b4c02ffb2588392048e9322d1c5e`. MyWave is independently selectable; Spicetify extensions is an automatic dependency. No MyWave Settings entry, ActivityTracker injection, post-render tab insertion, or dialog fallback is used.

## Implementation

- Extend the native tab identity and insert the Wave model in the native raw and rendered collections, so Spotify renders its own bottom navigation. Insert between Search and Library; leave original tab identities unchanged. Use native Soundwave icon, stock string resource, English/Russian labels and native state.
- Register the exact `spotify:internal:mywave` route with the stock router and screen factory. The route has a distinct native root and a Fragment hosting the existing MyWave interface. Dispatch and active-state mapping use the native navigation chain. This is code intended for native routing, not a confirmed on-device implementation.
- Fail at patch time on incompatible method signatures, register layouts . Do not silently restore the old implementation.
- Keep the existing live-library bridge, playback commands and ranker. This version still operates on liked tracks, with the limitations of 0.5.2; it does not add AI or infinite queue.

## Build and verification

Replace `Android/morphe` in the MyWave repository with this directory, and replace `.github/workflows/android-morphe.yml`. Remove obsolete `MyWaveNavigation.java` and `MyWaveNavigationTest.java`. Do not change other platforms or the root license. The other included Android files are unchanged baseline components. Run **MyWave Android - Native navigation**; artifact name `MyWave-Android-Morphe-0.6.1`. CI compiles upstream, checks native bridge classes in the .mpp, and archives the corresponding modified source. If package authentication fails, use the repository secret `MORPHE_PACKAGES_TOKEN` with appropriate read access. Never publish the original Spotify APK.

## 0.6.1 resource hotfix

The phone log from Morphe Manager 2.10.2 / patcher 2.8.2 reported `XmlEncodeException` for `res/values/mywave.xml`: undefined string entry `mywave_navigation`. Removed the custom resource patch entirely. The tab now references the original APK's `string/mixing_transition_wave` (0x7f121cfb), verified directly in its binary `resources.arsc`. Its default value is `Wave` and Russian value is `Вейв`. A narrowly scoped native bottom-navigation string resolver delegates to Spotify's stock Compose resolver and converts only that ID's Russian `Вейв` to `Волна`. Other labels and the original mixing UI are not changed. No new XML files or resource IDs, no settings route, and no dynamic insertion. The native navigation/route and recommendation/playback implementations are unchanged apart from the label fix.

Local validation of 0.6.1: 23 Node tests passed; the overlay applied to clean upstream; the stock resource ID, English/Russian strings, public static Compose label resolver, exact invocation and registers were confirmed by `verify_label_resource.py` on the original user-supplied APK. The previous 25 navigation and 22 routing DEX checks also passed again. These are static/source checks only. The new .mpp has not been compiled or applied to Spotify here. Run GitHub Actions and then actual patching in Morphe Manager or a local matching CLI. Do not publish the original Spotify APK.

## License

Morphe native overlay is intended for use in the GPL-3.0 upstream bundle; its license is supplied separately. Preserve upstream notices and provide corresponding source when distributing the modified bundle. Existing independent core and repository MIT license are unchanged.
