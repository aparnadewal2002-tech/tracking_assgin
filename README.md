# Driver location tracking

A small Flutter app that records a driver's position, keeps those points on the phone when the network is down, and uploads them when the connection returns. GPS is simulated, and the server is an in-memory fake, so the whole flow can be demoed without a backend or a location fix.

## Features

- Start and stop tracking. A new point is produced every 3 seconds.
- Each point is written to SQLite before any upload is attempted.
- Pending points survive an app restart.
- An in-app **Simulate offline** switch, saved across restarts.
- Automatic sync when the app is online again, plus a **Sync Now** button.
- Failed uploads stay on disk, retry with a longer wait each time, and are never deleted just because the server failed.
- The same point id is never stored twice on the fake server.

## Setup

Use Flutter 3.47 or newer (Dart 3.13). This project will not resolve on older SDKs.

```bash
flutter pub get
flutter run
flutter test
```

`flutter analyze` should report no issues.

## How to demo

1. Tap **Start Tracking**. Points show up newest first and turn green after they sync.
2. Turn on **Simulate offline**. New points stay orange (pending).
3. Force-stop the app and open it again. The orange points are still there, and the switch is still on.
4. Turn **Simulate offline** off. Those points sync on their own. You do not need **Sync Now**.

About one upload in five fails on purpose (`failureRate` is 0.2). A failed row shows a retry count, then goes green after a later attempt.

## Architecture

The screen never talks to SQLite or the fake API. It sends events and draws states.

```text
HomeScreen
  |  events (start, stop, sync, simulate offline)
  v
TrackingBloc          SyncBloc
  |                     |
  v                     v
LocationRepository  ----+----  the only type that sees both disk and network
  |                          |
  v                          v
LocationLocalDataSource    MockApiClient
(sqflite)                  (in-memory fake)
```

BLoC is used with events and states, not Cubit. Every button and every GPS tick is an event, so the path from tap to database row is easy to follow and to test. Streams do not emit states themselves. The GPS timer and the connectivity stream call `add(...)`, and the event handler emits.

`main.dart` builds the data objects once and passes them in. There is no service locator.

## Offline-first and duplicate prevention

A point is saved locally first, with a UUID created at that moment. The id does not change later.

- If the phone is offline, the row stays `pending`.
- If the upload succeeds, the row is marked synced.
- If the upload fails, or the app never sees the success, the row stays pending and the same id is sent again.
- SQLite ignores a second insert of an id that is already there (`ConflictAlgorithm.ignore`).
- The fake server keeps a set of accepted ids. A repeat POST increments `duplicateAttempts` and does not add a second copy.

That is why a lost response cannot create two locations for one sample.

## Retry strategy

After a failed sync, if points are still pending and the app is online, the next try waits `1 << attempt` seconds: 2s, then 4s, then 8s. It stops after 3 attempts or if the app is offline.

Waiting longer each time gives a struggling server room to recover and avoids burning battery on a tight retry loop. Synced rows are not sent again. A later sync only reads pending rows, 20 at a time.

## Testing

```bash
flutter test
```

- `test/location_repository_test.dart` uses an in-memory database, a mocked connectivity service, and the real `MockApiClient` with `failureRate` set to 0 or 1. It covers offline save, a successful sync, a failed upload that stays pending, and a repeated id that the server stores once.
- `test/sync_bloc_test.dart` checks that coming online calls `syncPending` and moves `isSyncing` from true back to false.

## Assumptions and limitations

- GPS is a timer, not the device location. The path starts at 26.8467, 80.9462 and then takes a small random step.
- `MockApiClient` lives in process memory. Accepted ids disappear when the process dies. SQLite does not.
- The mock waits one second and fails about 20% of uploads unless a test sets `failureRate`.
- There is no real HTTP server and no accounts. The map is OpenStreetMap, drawn with flutter_map.
- Tracking runs only while the app is in the foreground. Background location is described below and is not implemented.

## Background GPS on Android and iOS

This build does not run tracking after the user leaves the app. A production driver app would, and the platform rules are different on each side.

### Android

Tracking that must continue with the screen off belongs in a foreground service, with a notification the driver can see (for example through `flutter_background_service`, or geolocator's foreground notification). That is what keeps the process from being treated as an idle background app.

The permission sequence is: fine location first, then background location on Android 10 and newer, and the location foreground-service permission on Android 14.

Many phones (Xiaomi, Oppo, and similar) still kill the service under aggressive battery saving. The app has to send the driver to the system screen where that restriction can be turned off. There is no reliable API that does it for them.

If the driver swipes the app away, some OEMs kill the service anyway. `START_STICKY` asks the system to recreate it, a boot receiver can start it again after reboot, and WorkManager can still run a periodic sync if live tracking was killed.

### iOS

The app needs the Location updates background mode, `allowsBackgroundLocationUpdates`, and Always permission, with clear `Info.plist` purpose strings.

Significant-location-change monitoring can relaunch an app the system itself suspended or terminated. If the driver force-quits the app, iOS will not resume ordinary background location. Only significant-change or region monitoring can wake it, so the trail can have gaps. The practical instruction is to leave the app running during a trip.

`distanceFilter` and a coarser accuracy setting cut battery use when the vehicle is stopped or moving slowly.

### When the network drops

GPS does not need the internet, so points can still be captured. Each one is written to the local database immediately. Upload waits until connectivity returns: `connectivity_plus` while the app is open, WorkManager on Android, or `BGTaskScheduler` on iOS, with the same retry rules.

To save battery and data, uploads should be batched, a distance filter should drop tiny moves, and the sample rate should slow down when the driver is stationary.
# tracking_assgin
# tracking_assgin
