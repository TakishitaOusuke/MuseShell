import SwiftUI

/// MuseShell のデザイントークン。
/// ダークグラファイト基調 + 単一アクセント（バーミリオン）。パステル・絵文字アイコンは使わない。
enum ShellTheme {
    /// バーミリオン (232, 64, 32)
    static let accent = Color(red: 232.0 / 255.0, green: 64.0 / 255.0, blue: 32.0 / 255.0)
    /// グラファイト背景 (24, 24, 27)
    static let background = Color(red: 24.0 / 255.0, green: 24.0 / 255.0, blue: 27.0 / 255.0)
    /// カード面 (38, 38, 43)
    static let surface = Color(red: 38.0 / 255.0, green: 38.0 / 255.0, blue: 43.0 / 255.0)
}
