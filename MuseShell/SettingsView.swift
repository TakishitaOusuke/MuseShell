import SwiftUI

/// 設定タブ: パッケージURL / WebホームURL、注意書き、バージョン表示。
struct SettingsView: View {
    @AppStorage("packageURL") private var packageURL: String = ""
    @AppStorage("webHomeURL") private var webHomeURL: String = "https://example.com"
    @ObservedObject private var store = KVStore.shared

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "-"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "-"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("ランチャー") {
                    TextField("パッケージJSONのURL", text: $packageURL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Text("ランチャータブの取得先URLと同じ設定です。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Web") {
                    TextField("ホームURL", text: $webHomeURL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }

                Section("保存中の変数") {
                    if store.values.isEmpty {
                        Text("（なし）")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(store.values.sorted(by: { $0.key < $1.key }), id: \.key) { key, value in
                            LabeledContent(key, value: value)
                        }
                    }
                }

                Section("署名の有効期限について") {
                    Text("このアプリは無料の個人開発用署名でインストールされています。署名は7日で切れ、切れるとアプリが起動できなくなります。期限前に Sideloadly で入れ直すか、SideStore の自動更新で再署名してください（データは保持されます）。")
                        .font(.footnote)
                }

                Section("リモートパッケージの注意") {
                    Text("ランチャーとJSコンソールは、外部から取得した定義やスクリプトを実行できます。読み込むのは自分のサーバー（自宅・会社のネットワーク内や Tailscale 経由）にあるものだけにしてください。不特定の公開URLのパッケージは読み込まないでください。")
                        .font(.footnote)
                }

                Section("アプリ情報") {
                    LabeledContent("アプリ", value: "MuseShell")
                    LabeledContent("バージョン", value: appVersion)
                    LabeledContent("Bundle ID", value: "com.takishita.museshell")
                    LabeledContent("ハプティクス", value: HapticsHelper.isSupported ? "対応" : "非対応")
                }
            }
            .navigationTitle("設定")
        }
    }
}
