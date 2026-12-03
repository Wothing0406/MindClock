import AVFoundation
import Flutter
import UIKit
import UserNotifications

/// Triển khai cầu nối báo thức iOS cho `mindclock/alarm_scheduler` (`BRIDGE_VERSION = 1`).
///
/// Ranh giới trung thực theo `docs/05-future/01-ios.md`:
/// - Dùng `UNUserNotificationCenter` (`UNCalendarNotificationTrigger`, `.timeSensitive` trên iOS 15+)
///   và `AVAudioPlayer` khi app đang hoạt động.
/// - KHÔNG giả lập quyền `USE_FULL_SCREEN_INTENT` vượt màn khóa như Android;
///   báo cáo rõ `supportsFullScreenIntent = false`.
final class MindClockAlarmSchedulerIos: NSObject, UNUserNotificationCenterDelegate {
  static let bridgeVersion = 1
  static let channelName = "mindclock/alarm_scheduler"
  private static let pendingRingDefaultsKey = "mindclock_ios_pending_ring_v1"

  private var audioPlayer: AVAudioPlayer?

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    let incomingVersion = (args["bridgeVersion"] as? NSNumber)?.intValue ?? Self.bridgeVersion
    guard incomingVersion == Self.bridgeVersion else {
      result([
        "bridgeVersion": Self.bridgeVersion,
        "isOsBridgeConnected": false,
        "errorCode": "UNSUPPORTED_BRIDGE_VERSION",
        "statusSummaryVi": "Phiên bản bridge iOS không khớp (kỳ vọng v\(Self.bridgeVersion)).",
      ])
      return
    }

    switch call.method {
    case "checkCapabilities":
      result([
        "bridgeVersion": Self.bridgeVersion,
        "isOsBridgeConnected": true,
        "supportsExactAlarm": true,
        "supportsFullScreenIntent": false,
        "errorCode": "OK",
        "statusSummaryVi": "iOS dùng UNUserNotificationCenter (không tự mở qua màn khóa như Android).",
      ])

    case "getPermissionStatus":
      readPermissionSnapshot { snapshot in
        result(snapshot)
      }

    case "scheduleAlarm":
      scheduleAlarm(payload: args, result: result)

    case "cancelAlarm":
      let alarmId = args["alarmId"] as? String ?? ""
      if !alarmId.isEmpty {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [alarmId])
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [alarmId])
      }
      readPermissionSnapshot { snapshot in
        result([
          "bridgeVersion": Self.bridgeVersion,
          "status": "savedConfigOnly",
          "errorCode": "OK",
          "messageVi": "Đã hủy thông báo báo thức trên iOS.",
          "permissionSnapshot": snapshot,
        ])
      }

    case "snoozeAlarm":
      let mode = args["mode"] as? String ?? "normal"
      if mode == "challenge" {
        readPermissionSnapshot { snapshot in
          result([
            "bridgeVersion": Self.bridgeVersion,
            "status": "osFailed",
            "errorCode": "INVALID_ARGUMENT",
            "messageVi": "Báo thức thử thách không cho phép Hoãn.",
            "permissionSnapshot": snapshot,
          ])
        }
        return
      }
      scheduleSnoozeNotification(payload: args, result: result)

    case "emergencyStop":
      stopSoundAndNotifications()
      readPermissionSnapshot { snapshot in
        result([
          "bridgeVersion": Self.bridgeVersion,
          "status": "savedConfigOnly",
          "errorCode": "OK",
          "messageVi": "Đã dừng chuông và hủy thông báo chờ trên iOS.",
          "permissionSnapshot": snapshot,
        ])
      }

    case "openPermissionSettings":
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
        DispatchQueue.main.async {
          if !granted, let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsUrl)
          }
          self.readPermissionSnapshot { snapshot in
            result([
              "bridgeVersion": Self.bridgeVersion,
              "opened": true,
              "permissionSnapshot": snapshot,
            ])
          }
        }
      }

    case "consumePendingRingLaunch":
      let saved = UserDefaults.standard.dictionary(forKey: Self.pendingRingDefaultsKey)
      UserDefaults.standard.removeObject(forKey: Self.pendingRingDefaultsKey)
      result(saved)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func readPermissionSnapshot(_ completion: @escaping ([String: Any]) -> Void) {
    UNUserNotificationCenter.current().getNotificationSettings { settings in
      let notifState: String
      switch settings.authorizationStatus {
      case .authorized, .provisional, .ephemeral:
        notifState = "granted"
      case .denied:
        notifState = "denied"
      case .notDetermined:
        notifState = "unknown"
      @unknown default:
        notifState = "unknown"
      }
      DispatchQueue.main.async {
        completion([
          "bridgeVersion": Self.bridgeVersion,
          "isOsBridgeConnected": true,
          "notifications": notifState,
          "exactAlarm": notifState,
          "fullScreenIntent": "denied",
        ])
      }
    }
  }

  private func scheduleAlarm(payload: [String: Any], result: @escaping FlutterResult) {
    guard let alarmId = payload["id"] as? String,
          !alarmId.isEmpty,
          let hour = (payload["hour"] as? NSNumber)?.intValue,
          let minute = (payload["minute"] as? NSNumber)?.intValue else {
      readPermissionSnapshot { snapshot in
        result([
          "bridgeVersion": Self.bridgeVersion,
          "status": "osFailed",
          "errorCode": "INVALID_ARGUMENT",
          "messageVi": "Thiếu ID hoặc giờ báo thức hợp lệ.",
          "permissionSnapshot": snapshot,
        ])
      }
      return
    }

    readPermissionSnapshot { snapshot in
      let notifState = snapshot["notifications"] as? String ?? "unknown"
      guard notifState == "granted" else {
        result([
          "bridgeVersion": Self.bridgeVersion,
          "status": "osPermissionMissing",
          "errorCode": "PERMISSION_NOTIFICATION_DENIED",
          "messageVi": "Cần cấp quyền Thông báo iOS để đặt chuông báo thức.",
          "permissionSnapshot": snapshot,
        ])
        return
      }

      let content = UNMutableNotificationContent()
      let label = payload["label"] as? String ?? "Báo thức MindClock"
      let mode = payload["mode"] as? String ?? "normal"
      content.title = mode == "challenge" ? "Báo thức Thử thách · MindClock" : "Báo thức MindClock"
      content.body = label
      content.sound = .default
      if #available(iOS 15.0, *) {
        content.interruptionLevel = .timeSensitive
      }
      content.userInfo = [
        "alarmId": alarmId,
        "formattedTime": String(format: "%02d:%02d", hour, minute),
        "mode": mode,
        "label": label,
        "subjectCode": payload["subjectCode"] as? String ?? "",
      ]

      var components = DateComponents()
      components.hour = hour
      components.minute = minute
      let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
      let request = UNNotificationRequest(identifier: alarmId, content: content, trigger: trigger)

      UNUserNotificationCenter.current().add(request) { error in
        DispatchQueue.main.async {
          if let error = error {
            result([
              "bridgeVersion": Self.bridgeVersion,
              "status": "osFailed",
              "errorCode": "OS_SCHEDULE_FAILED",
              "messageVi": "Không lập lịch được trên iOS: \(error.localizedDescription)",
              "permissionSnapshot": snapshot,
            ])
          } else {
            let nextMillis = Int64((trigger.nextTriggerDate()?.timeIntervalSince1970 ?? 0) * 1000)
            result([
              "bridgeVersion": Self.bridgeVersion,
              "status": "scheduledReady",
              "errorCode": "OK",
              "messageVi": "Đã đặt lịch thông báo iOS Time-Sensitive lúc \(String(format: "%02d:%02d", hour, minute)).",
              "scheduledNextEpochMillis": nextMillis,
              "permissionSnapshot": snapshot,
            ])
          }
        }
      }
    }
  }

  private func scheduleSnoozeNotification(payload: [String: Any], result: @escaping FlutterResult) {
    let alarmId = payload["alarmId"] as? String ?? "mindclock_snooze"
    let snoozeMinutes = max(1, (payload["snoozeMinutes"] as? NSNumber)?.intValue ?? 5)
    let content = UNMutableNotificationContent()
    content.title = "Nhắc lại báo thức · MindClock"
    content.body = "Hoãn \(snoozeMinutes) phút đã hết."
    content.sound = .default
    if #available(iOS 15.0, *) {
      content.interruptionLevel = .timeSensitive
    }
    let trigger = UNTimeIntervalNotificationTrigger(
      timeInterval: TimeInterval(snoozeMinutes * 60),
      repeats: false
    )
    let req = UNNotificationRequest(identifier: "\(alarmId)_snooze", content: content, trigger: trigger)
    UNUserNotificationCenter.current().add(req) { error in
      self.readPermissionSnapshot { snapshot in
        result([
          "bridgeVersion": Self.bridgeVersion,
          "status": error == nil ? "scheduledReady" : "osFailed",
          "errorCode": error == nil ? "OK" : "OS_SCHEDULE_FAILED",
          "messageVi": error == nil ? "Đã hoãn \(snoozeMinutes) phút trên iOS." : "Lỗi hoãn báo thức iOS.",
          "permissionSnapshot": snapshot,
        ])
      }
    }
  }

  private func stopSoundAndNotifications() {
    audioPlayer?.stop()
    audioPlayer = nil
    UNUserNotificationCenter.current().removeAllDeliveredNotifications()
    UserDefaults.standard.removeObject(forKey: Self.pendingRingDefaultsKey)
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .sound, .list])
    } else {
      completionHandler([.alert, .sound])
    }
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let info = response.notification.request.content.userInfo
    if let alarmId = info["alarmId"] as? String, !alarmId.isEmpty {
      UserDefaults.standard.set([
        "alarmId": alarmId,
        "formattedTime": info["formattedTime"] as? String ?? "06:00",
        "mode": info["mode"] as? String ?? "normal",
        "label": info["label"] as? String ?? "Báo thức MindClock",
        "subjectCode": info["subjectCode"] as? String ?? "",
        "triggeredAtEpochMillis": Int64(Date().timeIntervalSince1970 * 1000),
      ], forKey: Self.pendingRingDefaultsKey)
    }
    completionHandler()
  }
}
