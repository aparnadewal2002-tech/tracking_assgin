# Driver Location Tracking & Offline Sync

Small Flutter assessment app: simulated GPS → SQLite-first storage → mock REST upload with retries and stable IDs. Built so a reviewer can follow the flow in one pass.

**Stack:** Flutter · material_ui · BLoC (events + states, no Cubit) · sqflite · connectivity_plus · in-memory mock API

---

## Assessment checklist

| Requirement | Status | Where to look |
|-------------|--------|---------------|
| 1. Location tracking (start/stop, GPS updates, status + list) | Done | `lib/logic/tracking/`, `lib/data/services/gps_simulator.dart`, `lib/ui/home_screen.dart` |
| 2. Offline storage (save when offline, survive restart) | Done | `lib/data/local/location_local_data_source.dart` |
| 3. Auto sync, retries, no duplicate submissions | Done | `lib/logic/sync/`, `lib/data/repositories/location_repository.dart`, `lib/data/remote/mock_api_client.dart` |
| 4. Maintainable architecture (UI / logic / data) | Done | `lib/ui` → `lib/logic` → `lib/data` |
| 5. Automated tests | Done | `test/location_repository_test.dart`, `test/sync_bloc_test.dart` |
| 6. Background GPS explanation | Done | [Background GPS](#background-gps-on-android-and-ios) below |

Extras for the demo (not required by the brief): splash, order accept prompt, live OpenStreetMap route, Android foreground-service keep-alive while tracking.

---

## Setup

Flutter **3.47+** / Dart **3.13+** (see `pubspec.yaml` SDK constraint).

```bash
flutter pub get
flutter run
flutter test
flutter analyze
```

---

## How to demo

1. Tap **Start Tracking**. A point is produced every **3 seconds**. Newest points appear first; they turn green after sync.
2. Turn on **Simulate offline**. New points stay orange (pending). The switch is saved in SQLite.
3. Force-stop the app and open it again. Orange points are still there, and **Simulate offline** is still on.
4. Turn **Simulate offline** off (or tap **Sync Now**). Pending points upload automatically.

About one upload in five fails on purpose (`MockApiClient.failureRate = 0.2`). A failed row shows a retry count, then goes green after a later attempt.

---

## Architecture

The screen never talks to SQLite or the fake API. It sends events and draws states.

```mermaid
graph LR
  UI["HomeScreen"] --> TrackingBloc["TrackingBloc"]
  UI --> SyncBloc["SyncBloc"]
  TrackingBloc --> Repo["LocationRepository"]
  SyncBloc --> Repo
  Repo --> LocalDS["LocationLocalDataSource"]
  Repo --> MockAPI["MockApiClient"]
```

```text
lib/
  ui/       screens + widgets
  logic/    TrackingBloc, SyncBloc (+ splash/order for demo polish)
  data/     models, sqflite, mock API, repository, GPS + connectivity
```

BLoC uses events and states (Equatable), not Cubit. Streams never call `emit` — the GPS timer and connectivity stream call `add(...)`, and the handler emits. `main.dart` builds dependencies once and passes them in (no service locator).

---

## Runtime flow

```mermaid
graph TD
  startNode["StartTracking"] --> gps["GpsSimulator tick every 3s"]
  gps --> save["Save UUID row to SQLite first"]
  save --> online{"Online?"}
  online -->|no| pending["Stay pending"]
  online -->|yes| upload["MockApiClient.upload"]
  upload -->|ok| synced["Mark synced"]
  upload -->|fail| retry["Backoff 2s / 4s / 8s"]
  pending --> reconnect["Connectivity returns or Sync Now"]
  reconnect --> upload
```

### Offline-first and duplicate prevention

A point is saved locally first, with a **UUID created at that moment**. The id never changes.

- Offline → row stays `pending`
- Upload success → row marked synced
- Upload fail / lost response → row stays pending; same id is sent again
- SQLite uses `ConflictAlgorithm.ignore` on duplicate ids
- Mock server keeps a set of accepted ids; a repeat POST increments `duplicateAttempts` and does not store a second copy

### Retry strategy

After a failed sync, while points are pending and the app is online, the next try waits `1 << attempt` seconds: **2s → 4s → 8s**, then stops after 3 attempts. Synced rows are not sent again. Sync reads pending rows **20 at a time**.

---

## Testing

```bash
flutter test
```

| File | Covers |
|------|--------|
| `test/location_repository_test.dart` | Offline save, successful sync, failed upload + retry count, duplicate id on the mock server |
| `test/sync_bloc_test.dart` | Coming online calls `syncPending` and clears `isSyncing` |
| `test/widget_test.dart` | Status card labels; pending tile + retry count |

---

## Assumptions and limitations

- GPS is a timer along a fixed Lucknow route (`lib/data/trip_route.dart`), not device location.
- `MockApiClient` is in-process memory. Accepted ids reset when the process dies; SQLite does not.
- There is no real HTTP server and no accounts.
- Simulated GPS and pending sync are the assessment focus. A light native keep-alive runs while tracking is on (Android foreground notification / iOS location updates) so minimize/lock does not immediately kill the process. **Force-close still ends tracking**; points and the trip cursor remain on disk for the next launch. Full production background GPS is described below and is not required by the brief.

---

## Background GPS on Android and iOS

This section is the brief’s written explanation (actual production background tracking is not required).

### Android

Continuous tracking with the screen off belongs in a **foreground service** with a visible notification (e.g. `flutter_background_service` or geolocator’s foreground notification). That keeps the process from being treated as an idle background app.

Permission sequence: fine location → background location (Android 10+) → location foreground-service permission (Android 14+).

Aggressive OEMs (Xiaomi, Oppo, etc.) may still kill the service; the driver must disable battery restrictions in system settings. After swipe-away, `START_STICKY`, a boot receiver, and **WorkManager** for periodic sync cover recovery when live tracking was killed.

### iOS

Needs the **Location updates** background mode, `allowsBackgroundLocationUpdates`, Always permission, and clear `Info.plist` purpose strings.

**Significant-location-change** can relaunch an app the system suspended or terminated. If the driver **force-quits**, iOS will not resume ordinary background location — only significant-change or region monitoring can wake it, so gaps are expected. Practical guidance: leave the app running during a trip.

Use `distanceFilter` and coarser accuracy when stopped or moving slowly to save battery.

### When the network drops

GPS does not need the internet. Write each point to the local database immediately. Upload when connectivity returns (`connectivity_plus` while open; WorkManager / `BGTaskScheduler` in production), with the same retry and stable-id rules. Batch uploads, drop tiny moves with a distance filter, and slow the sample rate when stationary.
