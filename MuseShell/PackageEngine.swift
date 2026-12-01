import Foundation
import UIKit

/// リモートパッケージ（JSON）のモデル。
/// フォーマットの詳細は remote_apps/README.md を参照。
struct RemotePackage: Codable {
    var title: String?
    /// パッケージ読み込み時に実行するアクション列（任意）
    var onLoad: [PackageAction]?
    var elements: [PackageElement]
}

struct PackageElement: Codable {
    /// text / heading / button / textfield / image / divider / toggle
    var type: String
    var text: String?
    var label: String?
    /// textfield / toggle が読み書きする変数キー
    var key: String?
    var placeholder: String?
    /// image の URL
    var url: String?
    /// button のアクション列
    var actions: [PackageAction]?
}

struct PackageAction: Codable {
    /// notify / speak / haptic / openURL / http / runJS / setVar / getVar /
    /// increment / decrement / navigate / copy
    var type: String
    var title: String?
    var body: String?
    var delaySec: Double?
    var text: String?
    /// haptic のスタイル (light/medium/heavy/success/warning/error/selection)
    var style: String?
    var url: String?
    var method: String?
    var script: String?
    var key: String?
    var value: String?
    /// increment / decrement の量（省略時 1）
    var amount: Int?
    /// http の結果を画面に出すか
    var showResult: Bool?
}

/// パッケージのアクションを実行するランナー。実行ログは output に積む。
@MainActor
final class PackageRunner: ObservableObject {
    @Published var output: String = ""

    private let store = KVStore.shared

    func run(_ actions: [PackageAction], navigate: @escaping (String) -> Void) {
        for action in actions {
            execute(action, navigate: navigate)
        }
    }

    private func appendLog(_ line: String) {
        if output.isEmpty {
            output = line
        } else {
            output += "\n" + line
        }
    }

    private func execute(_ action: PackageAction, navigate: @escaping (String) -> Void) {
        switch action.type {
        case "notify":
            let title = store.substitute(action.title ?? "MuseShell")
            let body = store.substitute(action.body ?? "")
            NotifyHelper.schedule(title: title, body: body, delay: action.delaySec ?? 1)
            appendLog("通知を予約しました: \(title)")

        case "speak":
            let text = store.substitute(action.text ?? "")
            SpeechSynthService.shared.speak(text)
            appendLog("読み上げ: \(text)")

        case "haptic":
            // iPad はハプティクス非対応。無言で no-op にせず、理由をログに出す。
            if !HapticsHelper.play(action.style ?? "medium") {
                appendLog(HapticsHelper.unsupportedMessage)
            }

        case "openURL":
            if let raw = action.url, let url = URL(string: store.substitute(raw)) {
                UIApplication.shared.open(url)
                appendLog("URLを開きました: \(url.absoluteString)")
            } else {
                appendLog("openURL: URLが不正です")
            }

        case "http":
            let method = action.method ?? "GET"
            let url = store.substitute(action.url ?? "")
            let body = action.body.map { store.substitute($0) }
            let showResult = action.showResult ?? true
            appendLog("HTTP \(method) \(url) …")
            Task { [weak self] in
                do {
                    let result = try await HTTPHelper.fetch(method: method, urlString: url, body: body)
                    if showResult {
                        self?.appendLog(result)
                    } else {
                        self?.appendLog("HTTP完了")
                    }
                } catch {
                    self?.appendLog("HTTPエラー: \(error.localizedDescription)")
                }
            }

        case "runJS":
            guard let script = action.script else {
                appendLog("runJS: script がありません")
                return
            }
            let (result, exception) = JSEngine.shared.evaluate(script) { [weak self] line in
                self?.appendLog("[JS] \(line)")
            }
            if let exception {
                appendLog("JS例外: \(exception)")
            } else if !result.isEmpty {
                appendLog("JS結果: \(result)")
            }

        case "setVar":
            if let key = action.key {
                store.set(key, store.substitute(action.value ?? ""))
                appendLog("変数 \(key) = \(store.get(key) ?? "")")
            }

        case "getVar":
            if let key = action.key {
                appendLog("変数 \(key) = \(store.get(key) ?? "（未設定）")")
            }

        case "increment", "decrement":
            if let key = action.key {
                let amount = action.amount ?? 1
                let current = Int(store.get(key) ?? "") ?? 0
                let next = action.type == "increment" ? current + amount : current - amount
                store.set(key, String(next))
            }

        case "navigate":
            if let raw = action.url {
                let url = store.substitute(raw)
                navigate(url)
                appendLog("Webタブで開きます: \(url)")
            }

        case "copy":
            let text = store.substitute(action.text ?? "")
            UIPasteboard.general.string = text
            appendLog("コピーしました: \(text)")

        default:
            appendLog("未知のアクション: \(action.type)")
        }
    }
}
