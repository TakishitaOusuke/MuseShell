import Foundation
import UIKit
import UserNotifications
import AVFoundation
import CoreHaptics

/// ローカル通知のヘルパー（ランチャー / JSブリッジ / 道具箱で共用）。
enum NotifyHelper {
    static func requestPermission(completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                completion?(granted)
            }
        }
    }

    /// delay 秒後に通知を出す。未許可なら先に許可リクエストを送る。
    static func schedule(title: String, body: String, delay: TimeInterval) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            if settings.authorizationStatus == .notDetermined {
                requestPermission { _ in
                    addRequest(center: center, title: title, body: body, delay: delay)
                }
            } else {
                addRequest(center: center, title: title, body: body, delay: delay)
            }
        }
    }

    private static func addRequest(center: UNUserNotificationCenter, title: String, body: String, delay: TimeInterval) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(delay, 1), repeats: false)
        let request = UNNotificationRequest(
            identifier: "museshell.\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        center.add(request, withCompletionHandler: nil)
    }
}

/// 読み上げ（AVSpeechSynthesizer）。シンセサイザは保持し続ける必要があるためシングルトンで持つ。
final class SpeechSynthService {
    static let shared = SpeechSynthService()

    private let synthesizer = AVSpeechSynthesizer()

    private init() {}

    func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "ja-JP")
        DispatchQueue.main.async { [weak self] in
            self?.synthesizer.speak(utterance)
        }
    }

    func stop() {
        DispatchQueue.main.async { [weak self] in
            self?.synthesizer.stopSpeaking(at: .immediate)
        }
    }
}

/// ハプティクス。style: light / medium / heavy / success / warning / error / selection
///
/// 重要: iPad には Taptic Engine が搭載されておらず、振動ハードウェア自体が存在しない
/// （CHHapticEngine.capabilitiesForHardware().supportsHaptics == false。NativeProbe 実機検証で確認）。
/// そのため呼び出し前に必ず対応可否を確認し、非対応なら無言で no-op にせず
/// 呼び出し側がユーザーへ知らせられるよう false を返す。
enum HapticsHelper {
    /// このデバイスがハプティクスに対応しているか
    static var isSupported: Bool {
        CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }

    /// 非対応時にユーザーへ出す文言
    static let unsupportedMessage = "このデバイスはハプティクス非対応です"

    /// 振動を再生する。対応していれば true、非対応なら何もせず false を返す。
    @discardableResult
    static func play(_ style: String) -> Bool {
        guard isSupported else { return false }
        DispatchQueue.main.async {
            switch style.lowercased() {
            case "light":
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            case "heavy":
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            case "success":
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            case "warning":
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
            case "error":
                UINotificationFeedbackGenerator().notificationOccurred(.error)
            case "selection":
                UISelectionFeedbackGenerator().selectionChanged()
            default:
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
        }
        return true
    }
}

/// 簡易 HTTP クライアント。レスポンス本文を文字列で返す（長い場合は切り詰める）。
enum HTTPHelper {
    static let maxResultLength = 4000

    static func fetch(method: String, urlString: String, body: String?) async throws -> String {
        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = method.uppercased()
        request.timeoutInterval = 20
        if let body, !body.isEmpty {
            request.httpBody = body.data(using: .utf8)
            request.setValue("text/plain; charset=utf-8", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        var prefix = ""
        if let http = response as? HTTPURLResponse {
            prefix = "HTTP \(http.statusCode)\n"
        }
        let text = String(data: data, encoding: .utf8) ?? "（バイナリ応答: \(data.count) bytes）"
        let combined = prefix + text
        if combined.count > maxResultLength {
            return String(combined.prefix(maxResultLength)) + "\n…（以下省略）"
        }
        return combined
    }

    /// JS ブリッジ用の同期版。セマフォで URLSession の完了を待つ。
    /// 注意: 呼び出しスレッドを最大 timeout 秒ブロックする。メインスレッドから呼ぶ場合も
    /// URLSession の完了ハンドラは別キューで動くためデッドロックはしない。
    static func fetchSync(method: String, urlString: String, timeout: TimeInterval = 15) -> String {
        guard let url = URL(string: urlString) else {
            return "ERROR: URLが不正です"
        }
        var request = URLRequest(url: url)
        request.httpMethod = method.uppercased()
        request.timeoutInterval = timeout

        var result = "ERROR: タイムアウトしました"
        let semaphore = DispatchSemaphore(value: 0)
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            defer { semaphore.signal() }
            if let error {
                result = "ERROR: \(error.localizedDescription)"
                return
            }
            var prefix = ""
            if let http = response as? HTTPURLResponse {
                prefix = "HTTP \(http.statusCode)\n"
            }
            if let data {
                let text = String(data: data, encoding: .utf8) ?? "（バイナリ応答: \(data.count) bytes）"
                let combined = prefix + text
                result = combined.count > maxResultLength
                    ? String(combined.prefix(maxResultLength)) + "\n…（以下省略）"
                    : combined
            } else {
                result = prefix + "（応答なし）"
            }
        }
        task.resume()
        _ = semaphore.wait(timeout: .now() + timeout + 5)
        return result
    }
}
