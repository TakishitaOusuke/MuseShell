import Foundation
import JavaScriptCore
import UIKit

/// JS から見える `native` オブジェクトの定義。
/// JavaScriptCore の JSExport では、ラベルなし引数の Swift メソッドが
/// そのまま同名の JS 関数として公開される（例: notify(_:_:) → native.notify(a, b)）。
@objc protocol NativeBridgeJSExport: JSExport {
    func log(_ message: String)
    func notify(_ title: String, _ body: String)
    func speak(_ text: String)
    /// ハプティクスを再生する。非対応デバイス（iPad 等）では false を返し、
    /// コンソールにも非対応であることを出す。対応していれば true。
    func haptic() -> Bool
    /// 同期 GET。呼び出しスレッドをブロックする（HTTPHelper.fetchSync 参照）。
    func fetchSync(_ url: String) -> String
    func deviceModel() -> String
    func osVersion() -> String
    func batteryLevel() -> Double
    func storageGet(_ key: String) -> String?
    func storageSet(_ key: String, _ value: String)
    func clipboardSet(_ text: String)
    func clipboardGet() -> String
    func now() -> String
}

@objc final class NativeBridge: NSObject, NativeBridgeJSExport {
    /// native.log() と、ハプティクス非対応などの知らせの出力先（コンソール表示用）
    var logHandler: ((String) -> Void)?

    func log(_ message: String) {
        logHandler?(message)
    }

    func notify(_ title: String, _ body: String) {
        NotifyHelper.schedule(title: title, body: body, delay: 1)
    }

    func speak(_ text: String) {
        SpeechSynthService.shared.speak(text)
    }

    func haptic() -> Bool {
        // iPad には振動ハードウェアが無い。無言で失敗せず、コンソールへ明示する。
        let played = HapticsHelper.play("medium")
        if !played {
            logHandler?(HapticsHelper.unsupportedMessage)
        }
        return played
    }

    func fetchSync(_ url: String) -> String {
        HTTPHelper.fetchSync(method: "GET", urlString: url)
    }

    func deviceModel() -> String {
        UIDevice.current.model
    }

    func osVersion() -> String {
        "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
    }

    func batteryLevel() -> Double {
        UIDevice.current.isBatteryMonitoringEnabled = true
        return Double(UIDevice.current.batteryLevel)
    }

    func storageGet(_ key: String) -> String? {
        KVStore.shared.get(key)
    }

    func storageSet(_ key: String, _ value: String) {
        KVStore.shared.set(key, value)
    }

    func clipboardSet(_ text: String) {
        DispatchQueue.main.async {
            UIPasteboard.general.string = text
        }
    }

    func clipboardGet() -> String {
        UIPasteboard.general.string ?? ""
    }

    func now() -> String {
        let formatter = ISO8601DateFormatter()
        return formatter.string(from: Date())
    }
}

/// JavaScriptCore のラッパー。`native` ブリッジを注入した JSContext を1つ保持する。
/// JSContext はスレッドセーフではないため、評価は常にメインスレッドから行うこと
/// （コンソールの実行ボタンとランチャーのアクションはどちらも UI 起点＝メインスレッド）。
final class JSEngine {
    static let shared = JSEngine()

    let bridge = NativeBridge()
    private let context: JSContext

    init() {
        context = JSContext()
        context.setObject(bridge, forKeyedSubscript: "native" as NSString)
    }

    /// スクリプトを評価し、(結果文字列, 例外メッセージ) を返す。
    /// log は native.log() の出力を受け取るハンドラ。
    func evaluate(_ script: String, log: @escaping (String) -> Void) -> (result: String, exception: String?) {
        bridge.logHandler = log
        var exceptionMessage: String?
        context.exceptionHandler = { _, exception in
            exceptionMessage = exception?.toString() ?? "不明な例外"
        }
        let value = context.evaluateScript(script)
        context.exceptionHandler = nil
        bridge.logHandler = nil

        if let exceptionMessage {
            return ("", exceptionMessage)
        }
        guard let value, !value.isUndefined, !value.isNull else {
            return ("", nil)
        }
        return (value.toString() ?? "", nil)
    }
}
