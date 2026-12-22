# Architecture
- apps/client: Flutter UI only.
- packages/: pure Dart logic shared by both platforms.
- native/: platform adapters (Kotlin, Rust/C++).
- Orchestration lives in packages, never in the UI.
- Remote control requires paired, authenticated, encrypted sessions.
