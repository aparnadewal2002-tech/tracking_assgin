import CoreLocation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, CLLocationManagerDelegate {
  private let locationManager = CLLocationManager()
  private var tracking = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    locationManager.delegate = self
    locationManager.desiredAccuracy = kCLLocationAccuracyBest
    locationManager.distanceFilter = 25
    locationManager.activityType = .automotiveNavigation
    locationManager.pausesLocationUpdatesAutomatically = false
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "com.example.tracking/background",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(nil)
        return
      }
      switch call.method {
      case "start":
        self.startTracking()
        result(nil)
      case "stop":
        self.stopTracking()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func startTracking() {
    tracking = true
    locationManager.requestAlwaysAuthorization()
    locationManager.startUpdatingLocation()
    enableBackgroundUpdatesIfAllowed()
  }

  private func stopTracking() {
    tracking = false
    locationManager.stopUpdatingLocation()
    locationManager.allowsBackgroundLocationUpdates = false
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    if tracking {
      enableBackgroundUpdatesIfAllowed()
      manager.startUpdatingLocation()
    }
  }

  /// Background location is rejected until the driver has allowed it.
  private func enableBackgroundUpdatesIfAllowed() {
    let status = locationManager.authorizationStatus
    if status == .authorizedAlways || status == .authorizedWhenInUse {
      locationManager.allowsBackgroundLocationUpdates = true
    }
  }
}
