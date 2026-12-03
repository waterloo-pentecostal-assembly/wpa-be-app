import UIKit
import Flutter
import firebase_app_check

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  // Firebase is configured from Dart (Firebase.initializeApp in bootstrap.dart).
  // Do not call FirebaseApp.configure() here: configuring natively first makes
  // App Check initialise with its default DeviceCheck provider before Dart can
  // select the flavour's provider (AppleDebugProvider in dev).
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // UIScene lifecycle (required on iOS 27+): the FlutterEngine is created
  // implicitly by the scene's FlutterViewController, so plugins are
  // registered here instead of in didFinishLaunching.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    let registry = engineBridge.pluginRegistry
    // App Check must register before firebase_core. Registering firebase_core
    // calls FirebaseApp.configure() (GoogleService-Info.plist is bundled),
    // which creates App Check eagerly with whatever provider factory is set
    // at that moment. The App Check plugin installs the factory that honours
    // Dart's `providerApple` when it registers; GeneratedPluginRegistrant
    // registers it after firebase_core, so without this every token request
    // goes to DeviceCheck regardless of flavour.
    // See https://github.com/firebase/flutterfire/issues/18613.
    // Registering it again below is harmless (the plugin is a singleton).
    if let registrar = registry.registrar(forPlugin: "FirebaseAppCheckPlugin.early") {
      FirebaseAppCheckPlugin.register(with: registrar)
    }
    GeneratedPluginRegistrant.register(with: registry)
  }
}
