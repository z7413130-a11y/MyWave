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
