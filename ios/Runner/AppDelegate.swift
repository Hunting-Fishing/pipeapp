import AVFoundation
import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let menuSpeech = AVSpeechSynthesizer()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = registrar(forPlugin: "PipeBuyerMenuSpeech") {
      let channel = FlutterMethodChannel(
        name: "pipebuyer/menu_speech", binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { [weak self] call, result in
        guard let speech = self?.menuSpeech else {
          result(FlutterError(code: "unavailable", message: "Menu audio is unavailable", details: nil))
          return
        }
        switch call.method {
        case "speak":
          guard let text = call.arguments as? String, !text.isEmpty else {
            result(FlutterError(code: "invalid_text", message: "Menu text is required", details: nil))
            return
          }
          speech.stopSpeaking(at: .immediate)
          let utterance = AVSpeechUtterance(string: text)
          utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
          speech.speak(utterance)
          result(nil)
        case "stop":
          speech.stopSpeaking(at: .immediate)
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
