# Browser preview (not shipped)

`flutter build web -t lib/demo/main_demo.dart --release --no-web-resources-cdn`

The preview runs the real screens on an in-memory SQLite database
(`web/sqlite3.wasm`, release of sqlite3.dart 3.9.3) with sample pages.
SQLCipher, ads, purchases, notifications, the widget, lock, voice and camera
are Android-only and are left out. The published copy is the artifact
"A004 · Bản chạy thử Pagebloom". `index.html` there wraps the app in a
360×800 phone frame and starts Flutter with `hostElement` (#screen).
