import Foundation

/// ランチャーの変数（setVar/getVar）と JS ブリッジ（storageGet/storageSet）が共有する
/// キー・バリュー保存。UserDefaults に永続化し、@Published で SwiftUI へ即時反映する。
final class KVStore: ObservableObject {
    static let shared = KVStore()

    @Published private(set) var values: [String: String] = [:]

    private let prefix = "museshell.kv."
    private let defaults = UserDefaults.standard

    init() {
        var loaded: [String: String] = [:]
        for (key, value) in defaults.dictionaryRepresentation() {
            if key.hasPrefix(prefix), let stringValue = value as? String {
                loaded[String(key.dropFirst(prefix.count))] = stringValue
            }
        }
        values = loaded
    }

    func get(_ key: String) -> String? {
        values[key]
    }

    func get(_ key: String, default defaultValue: String) -> String {
        values[key] ?? defaultValue
    }

    func set(_ key: String, _ value: String) {
        values[key] = value
        defaults.set(value, forKey: prefix + key)
    }

    func remove(_ key: String) {
        values.removeValue(forKey: key)
        defaults.removeObject(forKey: prefix + key)
    }

    /// テンプレート文字列内の {{key}} を保存値で置換する。未保存キーは空文字になる。
    func substitute(_ template: String) -> String {
        var result = template
        // {{...}} を走査して置換する（正規表現に頼らない単純な実装）
        while let openRange = result.range(of: "{{"),
              let closeRange = result.range(of: "}}", range: openRange.upperBound..<result.endIndex) {
            let keyStart = openRange.upperBound
            let keyEnd = closeRange.lowerBound
            let key = String(result[keyStart..<keyEnd]).trimmingCharacters(in: .whitespaces)
            let replacement = values[key] ?? ""
            result.replaceSubrange(openRange.lowerBound..<closeRange.upperBound, with: replacement)
        }
        return result
    }
}
