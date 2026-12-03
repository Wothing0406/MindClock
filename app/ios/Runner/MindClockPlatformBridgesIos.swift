import AudioToolbox
import AVFoundation
import Flutter
import UIKit
import UserNotifications

/// Cầu nối Study Focus, Speech/TTS và Media Audio trên iOS (`mindclock/study_focus`,
/// `mindclock/study_speech`, `mindclock/media_picker`).
final class MindClockPlatformBridgesIos: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
  private static let studyReminderId = "mindclock_study_reminder"

  private let speechChannel: FlutterMethodChannel
  private let synthesizer = AVSpeechSynthesizer()
  private var speechPlayer: AVAudioPlayer?
  private var previewPlayer: AVAudioPlayer?
  private var activeUtteranceId: String?

  init(speechChannel: FlutterMethodChannel) {
    self.speechChannel = speechChannel
    super.init()
    self.synthesizer.delegate = self
  }

  func handleStudyFocus(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "openDigitalWellbeingFocusSettings":
      if let url = URL(string: UIApplication.openSettingsURLString) {
        DispatchQueue.main.async { UIApplication.shared.open(url) }
      }
      result([
        "opened": true,
        "target": "system_settings",
        "messageVi": "iOS không cho phép app tự khóa app khác; bạn tự bật chế độ Tập trung (Focus) trong Cài đặt iPhone.",
      ])

    case "getNotificationPermissionStatus":
      UNUserNotificationCenter.current().getNotificationSettings { settings in
        let status: String
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
          status = "granted"
        case .denied:
          status = "denied"
        default:
          status = "unknown"
        }
        DispatchQueue.main.async { result(["status": status]) }
      }

    case "requestNotificationPermission":
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
        DispatchQueue.main.async { result(["status": granted ? "granted" : "denied"]) }
      }

    case "showSingleStudyReminder":
      let args = call.arguments as? [String: Any] ?? [:]
      let content = UNMutableNotificationContent()
      content.title = args["titleVi"] as? String ?? "Đang giữ phiên học MindClock"
      content.body = args["bodyVi"] as? String ?? "Quay lại bàn học khi sẵn sàng nhé."
      content.sound = nil
      let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
      let req = UNNotificationRequest(identifier: Self.studyReminderId, content: content, trigger: trigger)
      UNUserNotificationCenter.current().add(req) { _ in
        DispatchQueue.main.async { result(nil) }
      }

    case "cancelStudyReminder":
      UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.studyReminderId])
      UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [Self.studyReminderId])
      result(nil)

    case "playSessionEndCue":
      AudioServicesPlaySystemSound(1005)
      result(nil)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func handleStudySpeech(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "speak":
      let id = args["id"] as? String ?? "utterance"
      let text = (args["text"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      guard !text.isEmpty else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "Thiếu nội dung đọc.", details: nil))
        return
      }
      stopCurrentSpeech(notifyStopped: false)
      activeUtteranceId = id
      let utterance = AVSpeechUtterance(string: text)
      utterance.voice = AVSpeechSynthesisVoice(language: "vi-VN")
      synthesizer.speak(utterance)
      result(nil)

    case "playWav":
      let id = args["id"] as? String ?? "wav"
      guard let typedData = args["wav"] as? FlutterStandardTypedData else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "Dữ liệu âm thanh iOS không hợp lệ.", details: nil))
        return
      }
      stopCurrentSpeech(notifyStopped: false)
      do {
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try AVAudioSession.sharedInstance().setActive(true)
        let player = try AVAudioPlayer(data: typedData.data)
        player.delegate = self
        activeUtteranceId = id
        speechPlayer = player
        if player.play() {
          emitSpeechState(id: id, state: "started")
          result(nil)
        } else {
          emitSpeechState(id: id, state: "error", messageVi: "Không phát được âm thanh trên iOS.")
          result(nil)
        }
      } catch {
        emitSpeechState(id: id, state: "error", messageVi: error.localizedDescription)
        result(nil)
      }

    case "stop":
      stopCurrentSpeech(notifyStopped: true)
      result(nil)

    case "recognizeQuestion":
      result(FlutterError(
        code: "SPEECH_UNAVAILABLE",
        message: "Chưa bật bộ nhận giọng nói SFSpeechRecognizer trên bản iOS sơ khởi; bạn vẫn nhập chữ bình thường.",
        details: nil
      ))

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func handleMediaPicker(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "pickAvatarImage", "pickAlarmAudio":
      // Cần hoàn tất PHPickerViewController / UIDocumentPickerViewController trên Xcode & iPhone thật.
      result([
        "picked": false,
        "cancelled": true,
        "errorMessageVi": "Trình chọn tệp iOS cần chạy và kiểm trên máy iPhone thật.",
      ])

    case "previewAudio":
      previewPlayer?.stop()
      previewPlayer = nil
      if let customPath = args["customSoundPath"] as? String, !customPath.isEmpty {
        let url = URL(fileURLWithPath: customPath)
        if let player = try? AVAudioPlayer(contentsOf: url) {
          let loop = args["loop"] as? Bool ?? false
          player.numberOfLoops = loop ? -1 : 0
          previewPlayer = player
          result(["playing": player.play()])
          return
        }
      }
      AudioServicesPlaySystemSound(1005)
      result(["playing": false])

    case "stopAudioPreview":
      previewPlayer?.stop()
      previewPlayer = nil
      result(nil)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func stopCurrentSpeech(notifyStopped: Bool) {
    if synthesizer.isSpeaking {
      synthesizer.stopSpeaking(at: .immediate)
    }
    if let player = speechPlayer, player.isPlaying {
      player.stop()
    }
    speechPlayer = nil
    if notifyStopped, let id = activeUtteranceId {
      emitSpeechState(id: id, state: "stopped")
    }
    activeUtteranceId = nil
  }

  private func emitSpeechState(id: String, state: String, messageVi: String? = nil) {
    var payload: [String: Any] = ["id": id, "state": state]
    if let msg = messageVi { payload["messageVi"] = msg }
    DispatchQueue.main.async {
      self.speechChannel.invokeMethod("speechState", arguments: payload)
    }
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
    if let id = activeUtteranceId { emitSpeechState(id: id, state: "started") }
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    if let id = activeUtteranceId { emitSpeechState(id: id, state: "done") }
    activeUtteranceId = nil
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
    if let id = activeUtteranceId { emitSpeechState(id: id, state: "stopped") }
    activeUtteranceId = nil
  }

  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    if player == speechPlayer, let id = activeUtteranceId {
      emitSpeechState(id: id, state: flag ? "done" : "error")
      activeUtteranceId = nil
      speechPlayer = nil
    }
  }
}
