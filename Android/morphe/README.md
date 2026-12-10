# MyWave Android 0.7.17 — Diffuse Wave Motion

Base: 0.7.15, derived from user-confirmed working 0.7.3 Standalone. Target: original Spotify 9.2.4.2644 (148916300).

## 0.7.17 changes

Replaces the outlined contours with overlapping filled, feathered, chromatic volumes. No strokes or traced rings. Cover hues and independent Spotify green paused state, transition durations, animation clock and player layout are preserved.

## 0.7.16 changes (history)

- Android-only wave renderer: a bounded, single persistent Canvas 2D surface, with a bright Spotify-inspired emerald cloud at pause and evolving soft luminous contours with artwork-derived colors during playback. Visual reference adapted from the supplied video, not a pixel-identical copy.
- A 760ms eased pause/resume morph and 900ms cover-color interpolation begin from the currently displayed state; failed/late palette requests do not reset it. Control intent drives only presentation, with reconciliation to confirmed player state. The animation phase is continuous across track changes and reversals. Existing cover color and transition switches remain functional; no PCM, microphone, or bass analyzer.
- Canvas capped at 420 × 540 pixels, frame rate limited to about 30 fps, invisible view suspends drawing, performance/reduced-motion modes stop ongoing motion. Existing UI controls, queue, AI, recommendations and desktop source are preserved.
- Regression checks: actual Canvas colors, 12 rapid updates, mid-transition reversals, visibility, performance/reduced motion and unchanged player control transition in Chromium. Physical Android WebView performance and matching the reference still require on-device testing.

## 0.7.15 changes

- A presentation-only cache warms the actual current cover from native metadata, then prefetches up to three upcoming tracks and one previous entry from the confirmed queue. Uses a bounded background worker pool for cover metadata, CDN image decoding, retry backoff and an account-scoped bounded cache. No queue writes or changes to recommendation data; ordinary current-track metadata enrichment remains intact. Covers not available in advance still load normally; no guarantee of instant artwork with slow networks or unknown upcoming tracks.
- Play/pause now uses a two-phase fade/scale transition based on the third video (roughly 0.3–0.35 seconds). The outgoing heading/control fades first; the new heading, artwork and compact controls appear with a short stagger. Existing final layout, buttons, orb and palette logic are unchanged. Motion is reduced when the system requests it.
- Local tests cover preload order, deduplication, account reset, URL validation, bounded concurrency and transition geometry. Actual Android WebView and Spotify network latency require device testing.

## 0.7.14 changes

- Start the control transition immediately after tapping Play/Pause, without fabricating the player state observed by the recommendation engine. Explicit pause/resume requests are serialized independently of long queue batches, then reconciled with fresh native snapshots. Rejected or unconfirmed requests restore the actual state. The visible morph is 520ms with softer easing.
- The plus button uses the Configure pill material. Native `CollectionService/Contains`, `Add` and `Remove` replace the previous Web API write. Use one explicit mutation and verify membership; never show a confirmed check mark on failure. Native wire field numbers and service methods were inspected in the exact target APK. Server/session behavior still requires device verification.
- Orb, palettes, gestures, recommendations, AI, queue ownership and desktop sources are unchanged.
- Tests: `test_play_transport.mjs`, `test_track_like.mjs`, `MyWaveCollectionTest.java`, updated browser CSS fixtures. These tests are not physical Android verification.

## 0.7.13 changes

- Keep the player composition mounted. On pause, restore the centered large green Play and “Моя волна”; on confirmed playback, crossfade to artwork, the full track title in the same heading style, green compact pause, existing mode control and Spotify-style circled add/check. Remove the subtitle and separate track title pill. AI stays reachable beside the artwork/Play.
- Gesture only: animate title and cover out to the edge, never hold the previous track partway across; confirmed native URI/UID changes animate in. On denial or timeout restore the actual current track. A single native skip followed by fresh, bounded state checks avoids stale in-flight snapshots. Existing engine player API and queue operations remain unchanged.
- Keep long mode names wrapped and filter panel touch-friendly. The orb and palette controller are unchanged. The existing Spotify library save API still requires session permissions.
- Browser tests cover generated CSS with mobile fixtures; actual APK, player response and Android WebView require physical verification. No guarantee that native previous-track restrictions disappear.

## 0.7.12 changes

- When the active wave has a current track, show its album art, a compact pause/resume button, full title and save/remove-from-library control. The original central Play stays for the inactive wave. Configure and AI remain available below the track row.
- Horizontal touch gestures move the track content, never the orb; on confirmed track changes the new content animates in. Cancelled or unconfirmed gestures return to center. Existing next/previous commands and restrictions are preserved.
- Library mutations use the documented Spotify `/v1/me/library` PUT/DELETE endpoint and the existing authenticated native session, require a successful server response, and do not expose credentials to the WebView. Availability depends on Spotify granting the session the required library scope; not verified on-device.
- Background, original palette hooks/runtime, waveform sizing, ranking, queue ownership, AI and native navigation remain unchanged. No Spicetify patch dependency.
- Local generated CSS fixtures and gesture tests: `python3 Android/morphe/test_now_playing_browser.py`. No APK or on-device claim.

## Retained 0.7.10 changes

- Android-only hero controls restyled to match the supplied reference: centered 88 CSS px green play/pause button, larger transport icon, a separate centered 260 px dark mode/configuration pill beneath it, full multiline context title with a close action. AI retains its existing button to the right of the play button only when enabled; it does not shift the centered layout. No change to handlers, recommendations, queue, audio or desktop snapshot.
- Adjusted feedback lift and expanded tune sizing to keep the taller controls reachable.

## Retained 0.7.9 changes

- Replace the Android inherited color-property animation with fixed palette banks; each color cloud keeps a static gradient mask and fades its color overlay, the core and stage glow crossfade independent gradient layers. Keep the existing cloud elements and animation clock; latest pending palette wins. Preserve the previous palette through missing images, failed loads and canceled requests. Only Android generated presentation changes, not the desktop snapshot.
- Increase cloud motion by varying amplitude, rotation and playback speed; keep the outer ring stationary, no bass analysis or audio hook.
- Use native ContextPlayer SkipPrev with command options binding the current playback ID and no seek-to-start; check native context/player skip restrictions and report unavailable history or native error. Do not invent previous tracks or alter the queue. Left swipe is next, right is previous, consistent with the earlier explicit gesture mapping. Physical Spotify playback remains to be verified.
- Wrap mode text and preserve its close action. Make Configure panel mobile width with touch-sized controls, wrapped chips, larger touch targets and a reachable reset/done footer.
- Tests: `python3 Android/morphe/test_palette_mobile_browser.py` checks the actual CSS and palette controller on Chromium with rapid changes, stable animation object, multiline mode label, and touch controls at 320–430 CSS pixels. Queue tests validate the exact serialized SkipPrev request and restriction handling. Physical Android WebView and player commands are not tested locally.

## Retained 0.7.8 changes

- Raise AI request and notices toward the existing hero controls, including narrow keyboard-sized viewport, with no change to the orb geometry. Preserve vertical scrolling and original notice/input appearance.
- Keep the last valid cover palette when metadata or image loading is temporarily unavailable; retain the CSS color transitions. The visual envelope no longer resets on track changes, and short playback-state interruptions no longer abruptly brake cloud animation. Idle visual frame work is stopped after the envelope settles; native page visibility and intersection checks pause offscreen motion. These address source-level causes of flicker; physical Android WebView behavior still needs verification.
- Remove blur and animation intensity sliders, their native UI handlers and accepted preference keys; retain default intensity 70 and blur 60 (previous custom values are ignored on Android). Retain the independent Spotify timing-based rhythm option, not bass analysis.
- Suppress unchanged visual statistics snapshots, stabilize the UI session interval, avoid repeated synchronous layout measurement for statistics scroll and coalesce native inset updates per animation frame. Keep underlying playback/account/queue polling and algorithms intact.
- Remove desktop Mini/fullscreen/header presentation branches, unused button/icon helpers and the unreachable desktop profile fallback from the generated JS; exclude sidebar-only CSS and unambiguously unused desktop selector rules from the generated CSS. Preserve the unmodified desktop source snapshot for provenance and the React runtime it requires. The historical preview/test modules are not included in the live patch and are retained for existing tests.

## Retained 0.7.7 behavior

- Settings: native Android controls styled after the supplied Spotify settings reference, using the existing `SpotifyStyle` helper, Spotify font/icon resources where present, 52×32dp Spotify-style switches, outline when off and dark thumb when on, bold section headings, section dividers, and title/description rows. Search in the header filters the actual MyWave settings. AI settings save through the original account-scoped engine; AI actions remain available in AI mode. Settings use the existing full-screen native dialog shell; they are not registered as a stock Compose destination. The existing Soundwave settings entry is unchanged.
- Wave: remove the branding header completely; enlarge the ring and hero. Left/right touch swipes on the hero call the existing player `next`/`back` commands; vertical scroll and button taps are preserved. No new queue logic.
- Bottom gradient: non-interactive overlay fades lower content only while it is visible near the bottom of the initial Wave viewport, disappearing when the user scrolls. No permanent dimming of the shelves.
- Statistics: four mounted scroll-snap pages; the activity chart no longer owns a separate horizontal scroller, and its columns fit the page. Horizontal drags inside cards and the chart move the outer lane; vertical scrolling still works. Statistics calculations unchanged.
- Remove Android bass acquisition completely: no `MyWaveBass`/`MyWaveBassSpectrum`, no AudioDriver write hook, no permission, no native lease or PCM transport, no Android bass switch. An old `localBass` value is ignored. The independent, optional Spotify timeline rhythm animation and smooth color/cloud motion remain; this is not bass analysis.
- Original desktop 0.9.3 AI source, ranking and recommendation engine, queue ownership, AI and native Wave navigation are unchanged. The standalone public patch remains MyWave only (no Spicetify extensions dependency). The pinned upstream project supplies licensed internal ABI and build helpers; GPLv3 upstream license/notices are retained. The desktop-compatible `window.Spicetify` shim is internal only.

## Build and verification

`python3 Android/morphe/test_centered_hero_browser.py` checks the centered controls, AI-on/off layout, full mode labels and sizes at 320–430 CSS px in Chromium.

Run `node --test Android/tests/*.test.mjs` and `python3 Android/morphe/test_desktop_port.py <pinned-upstream>`. Run `python3 Android/morphe/test_stats_carousel_browser.py` and `python3 Android/morphe/test_hero_browser.py` and `python3 Android/morphe/test_feedback_browser.py` with Playwright/Chromium for mobile fixtures. These tests are not Android-device tests. CI `.github/workflows/android-morphe.yml` compiles the patched pinned upstream, verifies the single public patch and absence of obsolete bass code, and archives corresponding source. Artifact name: `MyWave-Android-Morphe-0.7.17-Standalone`.

When updating the repository, remove obsolete files `Android/morphe/MyWaveBass.java`, `MyWaveBassSpectrum.java`, `MyWaveBassSpectrumTest.java`, `verify_pcm_driver.py` and `test_touch_bass.mjs` from that directory. The clean staged upstream build copies only the remaining files.

Use a clean source selection in Morphe: import only the standalone bundle, select MyWave, patch the original APK and install. Test stock Home/Search/Library/playback first, then Wave, gesture direction, scrolling from every statistics card, gradient behavior, settings and AI. Android WebView behavior and settings visuals on the physical phone and Gradle/MPP compilation are not verified locally. No claim of device parity before these tests.

Known existing limitations: native bridge API availability depends on the Spotify session/region; desktop-specific GraphQL features and Windows helper are not provided on Android. No account is fabricated. The original account-scoped settings and AI credential mechanism remain unchanged. The native mini-player stays available. A successful CI build is not sufficient evidence of device behavior.
