# MyWave Android 0.7.7 — Standalone mobile UI

Base: 0.7.6, derived from user-confirmed working 0.7.3 Standalone. Target: original Spotify 9.2.4.2644 (148916300).

## Changes

- Settings: native Android controls styled after the supplied Spotify settings reference, using the existing `SpotifyStyle` helper, Spotify font/icon resources where present, 52×32dp Spotify-style switches, outline when off and dark thumb when on, bold section headings, section dividers, and title/description rows. Search in the header filters the actual MyWave settings. AI settings save through the original account-scoped engine; AI actions remain available in AI mode. Settings use the existing full-screen native dialog shell; they are not registered as a stock Compose destination. The existing Soundwave settings entry is unchanged.
- Wave: remove the branding header completely; enlarge the ring and hero. Left/right touch swipes on the hero call the existing player `next`/`back` commands; vertical scroll and button taps are preserved. No new queue logic.
- Bottom gradient: non-interactive overlay fades lower content only while it is visible near the bottom of the initial Wave viewport, disappearing when the user scrolls. No permanent dimming of the shelves.
- Statistics: four mounted scroll-snap pages; the activity chart no longer owns a separate horizontal scroller, and its columns fit the page. Horizontal drags inside cards and the chart move the outer lane; vertical scrolling still works. Statistics calculations unchanged.
- Remove Android bass acquisition completely: no `MyWaveBass`/`MyWaveBassSpectrum`, no AudioDriver write hook, no permission, no native lease or PCM transport, no Android bass switch. An old `localBass` value is ignored. The independent, optional Spotify timeline rhythm animation and smooth color/cloud motion remain; this is not bass analysis.
- Original desktop 0.9.3 AI source, ranking and recommendation engine, queue ownership, AI and native Wave navigation are unchanged. The standalone public patch remains MyWave only (no Spicetify extensions dependency). The pinned upstream project supplies licensed internal ABI and build helpers; GPLv3 upstream license/notices are retained. The desktop-compatible `window.Spicetify` shim is internal only.

## Build and verification

Run `node --test Android/tests/*.test.mjs` and `python3 Android/morphe/test_desktop_port.py <pinned-upstream>`. Run `python3 Android/morphe/test_stats_carousel_browser.py` and `python3 Android/morphe/test_hero_browser.py` with Playwright/Chromium for mobile fixtures. These tests are not Android-device tests. CI `.github/workflows/android-morphe.yml` compiles the patched pinned upstream, verifies the single public patch and absence of obsolete bass code, and archives corresponding source. Artifact name: `MyWave-Android-Morphe-0.7.7-Standalone`.

When updating the repository, remove obsolete files `Android/morphe/MyWaveBass.java`, `MyWaveBassSpectrum.java`, `MyWaveBassSpectrumTest.java`, `verify_pcm_driver.py` and `test_touch_bass.mjs` from that directory. The clean staged upstream build copies only the remaining files.

Use a clean source selection in Morphe: import only the standalone bundle, select MyWave, patch the original APK and install. Test stock Home/Search/Library/playback first, then Wave, gesture direction, scrolling from every statistics card, gradient behavior, settings and AI. Android WebView behavior and settings visuals on the physical phone and Gradle/MPP compilation are not verified locally. No claim of device parity before these tests.

Known existing limitations: native bridge API availability depends on the Spotify session/region; desktop-specific GraphQL features and Windows helper are not provided on Android. No account is fabricated. The original account-scoped settings and AI credential mechanism remain unchanged. The native mini-player stays available. A successful CI build is not sufficient evidence of device behavior.
