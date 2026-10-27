# Flux Mobile

Flutter client for **Flux** — a real-time social messaging app where real people talk and summon Aurex (AI) inline via `@ai`. State is handled with Riverpod; routing with GoRouter; everything talks to the backend in `../backend/` over REST (Dio) + WebSocket (`web_socket_channel`). The public web front end lives in `../web/`.

## Stack

| Layer | Choice |
|---|---|
| UI framework | Flutter (Dart SDK ^3.11.1) |
| State management | Riverpod 2.x + Riverpod codegen (`riverpod_annotation`/`riverpod_generator`) |
| Routing | GoRouter |
| Networking | Dio (REST) with auth + error interceptors, `web_socket_channel` for realtime |
| Secure storage | `flutter_secure_storage` for tokens |
| Models/serialization | `json_serializable`, `freezed` (run via `build_runner`) |
| Messaging & notifications | Firebase Core/Messaging + `flutter_local_notifications` |
| UX | `google_fonts`, `flutter_animate`, `shimmer`, `cached_network_image`, `connectivity_plus`, `intl` |
| Testing | `flutter_test` + `mocktail` |

## Getting started

Prerequisites: Flutter stable matching **Dart ^3.11.1**.

```bash
flutter pub get

# Codegen Riverpod providers / JSON adapters / freezed unions if generated files are missing:
dart run build_runner build --delete-conflicting-outputs

# Point at your backend (--dart-define controls it):
flutter run \
  --dart-define=API_BASE_URL=http://10.0.2.2:3000 \
  --dart-define=WS_URL=ws://10.0.2.2:3000
```

`API_BASE_URL` / `WS_URL` are read via `String.fromEnvironment` in
`lib/core/network/api_client.dart` and `lib/core/ws/ws_provider.dart`
(defaults target the LAN IP `192.168.0.107:3000`).

| Target | API_BASE_URL | WS_URL |
|---|---|---|
| Android emulator | `http://10.0.2.2:3000` | `ws://10.0.2.2:3000` |
| iOS simulator | `http://localhost:3000` | `ws://localhost:3000` |
| Phone on LAN | `http://<your-lan-ip>:3000` | `ws://<your-lan-ip>:3000` |
| Production | `https://api.flux.app` | `wss://api.flux.app` |

## Useful commands

```bash
flutter analyze          # static analysis
flutter test             # unit/widget tests (mocktail for fakes)
flutter pub run build_runner build --delete-conflicting-outputs
flutter build apk --dart-define=API_BASE_URL=... --dart-define=WS_URL=...
```

## Structure

```
lib/
  app/        App-wide module: router, theme, providers bootstrap, colors
  core/       Cross-cutting services: network (api_client, interceptors),
              ws plumbing, secure storage, FCM glue, error mapping
  features/   Feature modules (auth, conversations, friends, …) —
              each owns its data/providers/UI slice
  shared/     Shared widgets + primitives reused across features
  main.dart   Composition root
```

Dependencies siblings: backend REST endpoints documented in `../backend/README.md`;
design tokens mirrored from the web brand (`../web/` README).
