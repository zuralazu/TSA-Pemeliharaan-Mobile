# Environment configuration

The app reads its backend URL from the `LOCAL_SERVER` key in the root `.env` file. `lib/main.dart` loads that file before calling `runApp`, and `lib/config/env.dart` exposes the value as `Env.baseUrl`.

Copy `.env.example` to `.env`, then set `LOCAL_SERVER` to the backend root address reachable from the emulator, without a trailing `/api`. The app appends `/api/...` itself, so `https://example.trycloudflare.com` is correct and `https://example.trycloudflare.com/api/` produces broken `/api//api/...` URLs. Keep `.env` local. Git ignores it.

When the backend runs locally behind a Cloudflare quick tunnel (`cloudflared tunnel --url http://localhost:8000`), the `trycloudflare.com` address changes every time the tunnel restarts. Update `LOCAL_SERVER` and restart the app after each restart.

Gradle sometimes reuses stale Flutter assets and code after `.env` or Dart changes, so the emulator keeps running the old build. If a change does not appear, delete `build/app/intermediates/flutter/debug` and `.dart_tool/flutter_build`, or run `flutter clean`, then run the app again.

The Dart code currently reads `LOCAL_SERVER` for backend endpoints, including registration and adding equipment. `DEV_BASE_URL` and `PROD_BASE_URL` are retained in `.env.example` for your environment workflow, but the app does not select them automatically yet.

For an Android emulator, `localhost` points to the emulator itself, not the development computer. Use the host address configured for your local backend.

`DEV_MASUK_KUNCI` enables the debug-only quick account switch. Set it to the same random value as `DEV_MASUK_KUNCI` in the backend `.env`. Leave it empty before building a release APK, because the `.env` asset ships inside the app.

The root `pubspec.yaml` declares `.env` as a Flutter asset. App assets can be extracted from a built app, so do not put passwords, API keys, or other private credentials in this file. `.env.example` lists the supported keys without values.

