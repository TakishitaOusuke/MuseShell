import Foundation
import SwiftUI

/// タブ横断の共有状態。ランチャーの navigate アクションから Web タブを開くために使う。
@MainActor
final class AppState: ObservableObject {
    /// 選択中タブ: 0=ランチャー, 1=JSコンソール, 2=道具箱, 3=Web, 4=設定
    @Published var selectedTab: Int = 0
    /// Web タブに「このURLを開け」と伝えるための受け渡し用プロパティ
    @Published var webTargetURL: String = ""

    func navigateToWeb(_ url: String) {
        webTargetURL = url
        selectedTab = 3
    }
}
