import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let alarmScheduler = MindClockAlarmSchedulerIos()
  private var platformBridges: MindClockPlatformBridgesIos?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = alarmScheduler
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MindClockIosBridges") else {
      return
    }
    let messenger = registrar.messenger()

    let alarmChannel = FlutterMethodChannel(
      name: MindClockAlarmSchedulerIos.channelName,
      binaryMessenger: messenger
    )
    alarmChannel.setMethodCallHandler { [weak self] call, result in
      self?.alarmScheduler.handle(call, result: result)
    }

    let speechChannel = FlutterMethodChannel(
      name: "mindclock/study_speech",
      binaryMessenger: messenger
    )
    let bridges = MindClockPlatformBridgesIos(speechChannel: speechChannel)
    self.platformBridges = bridges

    speechChannel.setMethodCallHandler { [weak bridges] call, result in
      bridges?.handleStudySpeech(call, result: result)
    }

    FlutterMethodChannel(
      name: "mindclock/study_focus",
      binaryMessenger: messenger
    ).setMethodCallHandler { [weak bridges] call, result in
      bridges?.handleStudyFocus(call, result: result)
    }

    FlutterMethodChannel(
      name: "mindclock/media_picker",
      binaryMessenger: messenger
    ).setMethodCallHandler { [weak bridges] call, result in
      bridges?.handleMediaPicker(call, result: result)
    }
  }
}
