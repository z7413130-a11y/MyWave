# MyWave Android 0.7.6 — Standalone / PCM bass and statistics carousel

Base: user-confirmed working 0.7.3 Standalone. Target: original Spotify 9.2.4.2644 (148916300).

The standalone bundle has one public patch, MyWave. It removes the dependency on the named Spicetify extensions patch and all unrelated named patches from the staged upstream build. The pinned upstream project is still used as a build system and as licensed internal ABI/helper code (native player/router, settings row and track/artist menu primitives). Neither Spicetify marketplace nor its extension lifecycle is installed or started. The desktop-compatible `window.Spicetify` shim remains internal to MyWave; it does not require the Spicetify application or patch. GPLv3 upstream source/license and notices are retained.

The settings entry is now Spotify Settings → MyWave, directly. Only preferences open there; the Wave page opens through its native bottom tab. Scroll and centering fixes from 0.7.2 are unchanged. Only the two seed-menu hooks are retained from the former extensions patch; no upstream Home, Library, Search, shuffle, podcast, ads, Premium or theme hooks are installed. The native Wave navigation and account hooks are unchanged. Player and settings bridges are private unnamed dependencies, with the player bridge explicitly starting no upstream extensions.

CI verifies the generated public patch list, DEX package, private dependencies, and archives corresponding modified upstream source. Run `node --test Android/tests/*.test.mjs` and `python Android/morphe/test_desktop_port.py <pinned-upstream>` for local regression tests. Standalone source transform is checked against the exact upstream snapshot. Gradle compilation, actual APK patching and playback have not been verified locally. If stock Home/playback still fails with this bundle, the regression is not explained solely by the removed public Spicetify patch; investigate the remaining common navigation/router hooks or network/authentication via logs. Do not claim a fix before testing the device.

Artifact: MyWave-Android-Morphe-0.7.6-Standalone. In Morphe remove the old MyWave/Spicetify source (do not mix with the official Spicetify source), import the standalone `.mpp`, patch the original APK with MyWave only, then test stock Home and playback before opening Wave.

## 0.7.6 changes

- Replaced Visualizer with read-only PCM sampling on the verified `AudioDriver.write([BI)I` call. No MyWave microphone request. See `verify_pcm_driver.py` for the exact APK ABI checks.
- Replaced discrete statistics swipe with a native horizontal scroll-snap carousel. `test_stats_carousel_browser.py` is an optional mobile Chromium fixture test, not an Android device test.
- No change to desktop recommendation/AI/queue core, Spotify navigation, or standalone dependency policy. Local core, native transport, synthetic PCM and browser fixture tests passed; the Morphe bundle and on-device audio remain unverified.

## 0.7.5 changes

- The existing stock Settings root entry retains its original model and renderer; its leading icon now references Spotify's own `Soundwave` (`Lp/sbz;->c`) instead of `Gears`.
- The MyWave preferences screen is now an Android native view hierarchy, using actual `EncoreListRow`, `EncoreTitleView`, `EncoreSubtitleView`, `EncoreTextView` and `EncoreButton` classes already in Spotify. The list slots are populated through the same stock replacement helper (`p.tus1.t`) used by Encore itself. SwitchCompat and Material TextInputEditText already exist in the APK; sliders and selection dialogs use native Android controls. The page is still presented in a native settings dialog container; it is not a new fully registered stock Compose settings destination.
- The old HTML settings page is no longer packaged. The retained WebView is a hidden engine/transport only when preferences are open, and returns to the previous Wave frame/scroll when closed. Only settings open from the Spotify settings row; the Wave page itself remains in native navigation.
- Settings read/write the same account-scoped `my-wave-ui-070` values; the unmodified desktop AI API handles provider configuration, key storage, connection tests and deletion. The API key is never returned in settings snapshots. The obsolete Android bass permission action was removed in 0.7.6. All unrelated 0.7.4 layout changes are retained; bass and stats gestures were replaced in 0.7.6. The standalone architecture and native bottom tab/route/Spotify player integration are untouched.
- Local checks: 23 existing core tests, existing transport/queue/FFT/gesture checks, native settings transport checks with the original AI module and mocked HTTP, 20 read-only ABI checks against the actual supplied APK, Java source syntax and pinned upstream settings icon transform. Gradle compilation, Morphe patching, widget layout and real device behavior remain unverified. Run `python Android/morphe/verify_native_settings.py <original-apk>` to repeat the native widget ABI checks. If native widget construction fails, the screen reports an error rather than silently presenting the old HTML UI.

## 0.7.4 changes

- Native overlay bounds are inspected at layout changes. The WebView is inset above recognized mini-player/navigation views; when the mini-player cannot be identified, a conservative 176 CSS px scroll reserve is kept. Actual bounds on HONOR are not yet verified.
- The existing four statistics pages switch via horizontal finger gestures, without hijacking vertical scrolling or a horizontally scrollable activity graph. The original statistics calculations are unchanged.
- The expanded filter panel is closer to its trigger without moving the orb stage. No filter behavior changed.
- Enable Android bass reaction in Spotify Settings → MyWave → Appearance and animation. In 0.7.6, the exact local Spotify AudioDriver.write([BI)I AudioTrack call delegates to the original write, preserves its arguments/result/position and only observes accepted PCM. Bounded PCM copies are analyzed on a worker, not retained or transmitted. No microphone permission is requested by MyWave. PCM 16-bit/float only; remote/offload/other output paths may not supply PCM. If no sample is available, the existing Spotify timeline (rhythm, not bass) or free movement is used. On-device hook timing, audio driver process and playback remain unverified.
- 0.7.6 statistics: four mounted pages in a horizontal CSS scroll-snap carousel with native drag and momentum. Current section indicator follows the scroll. Fixed ring silhouette and slower attack/release remove bass-induced rotation and scaling.
- Desktop source, AI, queue and native navigation are unchanged; standalone only. Tests exercise FFT math, gesture decisions and existing source/transport checks. Build and actual device validation are separate.

## Prior 0.7.2 documentation (historical)

# MyWave Android 0.7.2 — Mobile UI & native library

Target: Spotify 9.2.4.2644 (148916300), unchanged 0.9.3 desktop engine/AI/source. This is a source candidate; not a compiled or device-verified APK.

- Removed the settings gear and fullscreen action from the mobile React header. No fullscreen action on mobile. Actual preferences now open from Spotify Settings → Spicetify → MyWave, with no route to the Wave screen from preferences. A single WebView preserves the engine and account settings; native Back closes preferences, restoring Wave scroll position when applicable.
- A dedicated viewport-height vertical scroll container, ancestor touch-intercept protection, safe-area padding and bottom clearance for the native navigation bar. Heading, subtitle and playback controls are centered in a stage of exactly the same height as the wave animation; expanded controls extend below it.
- Added the desktop engine's previously missing `RootlistAPI` and `PlaylistAPI` via the pinned upstream native YourLibrary and Playlist services. No ranking or playback policy changes. State polling runs on a separate executor from serialized player mutations, so waiting for GetState cannot occupy the mutation worker. Errors preserve a sanitized service/method and HTTP status where available; no tokens logged.
- Stock Home/playlist playback failure **not confirmed fixed**. The report and screenshots do not prove whether the problem is due to the patched APK, Spotify account/service, old client compatibility, or network. Do not mark the release verified just because CI builds an MPP. Compare original APK, Spicetify-only and MyWave-only (with dependencies) on the same connection/account and log `adb logcat -s MyWave Spicetify` plus the original app errors. Do not bypass Spotify playback restrictions or rewrite stock Home data. Native routes unchanged from 0.7.1, unrelated optional patches off by default.

Tests: run `node --test Android/tests/*.test.mjs` and `python Android/morphe/test_desktop_port.py <pinned-upstream>`. CI `.github/workflows/android-morphe.yml` builds MyWave-Android-Morphe-0.7.2. User-device checks: stock Home, Search, Library and playback; native Wave, vertical scrolling, settings from Spotify, AI and queue. A successful build alone is insufficient.

## Prior version notes (historical)

# MyWave Android 0.7.1 — native session and stock-screen isolation

Base: Android 0.7.0 / desktop 0.9.3 AI Beta. Target remains Spotify 9.2.4.2644 (148916300).

## Changes

- Account identification no longer waits for the external Web API `/v1/me`. The MyWave-only patch observes the canonical username returned by the existing authenticated `NativeSession.getCanonicalUsername()` call in Spotify's user-directory service (`p.w5m1`), then clears it on that service's shutdown. No authentication is altered, no token is exported, no dummy user is fabricated. A connected native router and the observed active account are both required. The account lifecycle revision and router identity guard requests and isolate persisted profile data. Other Spotify Web API calls still use the real session and may fail if unavailable.
- The mobile gate now presents a visible, centered connection status and retry action when there is no verified session, instead of a clipped line. The native page's top padding uses the real window inset, visible window frame, cutout and a status-bar-height fallback. The original full desktop presentation appears only once an account is available, so no fake account data or profile writes are introduced.
- The upstream bundle previously enabled several unrelated optional patches by default, including Home pins and Home/Browse section filtering. Their defaults are now off; the Spicetify extensions dependency is still applied when selecting MyWave. **Reset Morphe selections and select only MyWave** (automatic dependencies are expected). Old selection preferences may survive a source update. No extra Home, Library, ad, theme or Premium changes should be selected for this test.
- Native Wave tab and route implementation is retained. The cause of the stock Home/Library content failure has not been conclusively isolated. There is no claim that removing optional modifications fixes a backend/network/authentication failure or a defect in the shared navigation. Device comparison is required if the failure remains.
- The desktop engine, recommendation, AI and queue logic and desktop source files are unchanged.

## Verification

23 existing Node tests, the JVM queue codec and account lifecycle tests, a mocked JavaScript native-account adapter test, exact original APK identity ABI check, JS syntax and desktop byte containment checks passed locally. The account ABI can be checked with `python Android/morphe/verify_account.py <original.apk>`. These are not a compiled MPP or a device test. Gradle/Morphe patching and actual Home, Library, Wave and playback behavior must still be verified.

## Build

Use `.github/workflows/android-morphe.yml`, artifact `MyWave-Android-Morphe-0.7.1`. Install only MyWave and its dependencies. Test stock Home and Library before opening Wave, then Wave and back to Home/Library, sign-out/in or switch-account, and playback. If stock screens still fail, compare an original APK and Spicetify-only APK on the same connection and collect logs rather than inventing additional patches.

## Previous version architecture and limits

# MyWave Android 0.7.0 — desktop-source port (build candidate)

Target: Spotify 9.2.4.2644 (148916300), ARM64, Morphe patcher 2.8.2, Spicetify Android 1.4.0 pinned to `81dd47540b02b4c02ffb2588392048e9322d1c5e`. Native navigation and the stock label resource are retained from 0.6.1 (the user's screenshot confirmed the Wave tab and page opened). The old 200-track live-preview HTML is no longer packaged.

## Real desktop source

`Android/desktop-093` contains the exact supplied 0.9.3 AI Beta `extension.js` and `style.css`, unchanged. `build_desktop.py` extracts the original engine, AI module, usage and detailed stats, original preferences and main React components. It removes only the desktop sidebar/Mini shell, desktop updater and Windows-only local bass helper UI. It mounts the original UI inside the already native Wave destination and adds mobile-only CSS, safe-area inset and internal settings button. This is not a new recommendation engine. The original source includes all existing filters and AI modes, genre/artist/day cards, learning/history and stats. The desktop build is not modified.

React 18.3.1 and ReactDOM 18.3.1 are bundled locally by CI. The WebView is restricted to the packaged page, with allowed album image hosts and controlled native HTTP. `MyWavePort.java` and `android-adapter.js` map the desktop Spicetify APIs to the actual Android core bridge: current player state, Liked Songs pages and metadata, catalog REST, lyrics/radio requests, playback, AddToQueue and revision-aware SetQueue, AI requests and MusicBrainz. The desktop queue owner and ranker remain byte-identical. Native menu hooks use Spotify's existing track/artist menu mechanism and dispatch to the desktop engine's existing menu callbacks. No Wave settings entry, dialog, fake track or new XML resource is installed. The settings button is **inside** the Wave page for its own AI and appearance controls.

## Known limits / verification

- This is a source candidate, not an installed or compiled APK. Local environment lacks Android SDK and React 18 runtime. The CI workflow must compile the new sources and package `.mpp`. Device execution is not proven. The original desktop-specific GraphQL bridge is not implemented; its pre-existing REST/native fallbacks are used when available. REST, internal radio/lyrics, queue mutation and AI network acceptance must be validated on the device. Actual availability depends on the Spotify session and region/API permissions. No fabricated data or dummy success.
- Account-scoped preferences require native Web API `/me`. If it fails, UI does not start the engine under a made-up identity. Windows-only bass helper, updater and sidebar mini panel are not included. Native Spotify's own mini-player remains available; background wave behavior relies on Android WebView scheduling and requires device testing.
- Home regression: the screenshot establishes that the stock Home destination opens but its content fails. It does not identify a networking or routing exception. Stock route checks continue through original handlers for non-Wave URIs, and the added analytics helper is now null-safe. This does **not** prove the Home error is fixed. Test stock Home before Wave, after Wave, and (if it fails) with Spicetify-only/stock APK, on the same connection. No speculative Home API rewriting or change to other tabs. Capture Android logcat if the problem persists.

## Local checks performed

- `node --test Android/tests/*.test.mjs`: 23 prior regression tests passed (old prototype-specific tests are historical, not proof of new runtime).
- `python3 Android/morphe/test_desktop_port.py <pinned-upstream>`: desktop engine and AI byte containment, original UI components, JavaScript syntax, upstream menu anchors, and actual JVM queue wire codec tests passed. Queue test preserves a manual track with the same URI but different UID and keeps unknown metadata/previous entries; rejects removal without revision.
- Desktop `extension.js` SHA-256 `b99fda7a2c706478971c80525fc74fd4cdae03f50e0a4dfd38b72b873971d471`; `style.css` SHA-256 `b220bb7061bd743658bf9828c8fee2b2cbef4060a64eadf519ae50b52522fbd3`.

## Build and device gate

Use `.github/workflows/android-morphe.yml` in a clean checkout. It installs the pinned React runtime, tests, injects the code into upstream, builds `.mpp`, verifies native symbols and archives the corresponding source. Do not mark the release verified until a real device has loaded Home, Wave, Search and Library; checked playback, queue refill/manual queue preservation, saved AI key and filters after restart, AI and context menu launches, stats, and app restart. For test patching choose only MyWave and automatically selected dependencies initially. Keep Windows untouched.
