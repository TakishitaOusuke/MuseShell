import SwiftUI

/// ランチャータブ: サーバー上のパッケージJSONを取得し、定義どおりに画面を組み立てる。
struct LauncherView: View {
    @EnvironmentObject private var appState: AppState
    @AppStorage("packageURL") private var packageURL: String = ""
    @StateObject private var runner = PackageRunner()
    @ObservedObject private var store = KVStore.shared

    @State private var package: RemotePackage?
    @State private var statusText: String = "同梱サンプル、またはURLからパッケージを取得してください"
    @State private var isLoading: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                fetchBar
                Divider()
                packageArea
                if !runner.output.isEmpty {
                    Divider()
                    outputArea
                }
            }
            .background(ShellTheme.background)
            .navigationTitle(package?.title ?? "ランチャー")
        }
    }

    private var fetchBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                TextField("パッケージJSONのURL", text: $packageURL)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                Button {
                    fetchPackage()
                } label: {
                    if isLoading {
                        ProgressView()
                    } else {
                        Text("取得")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isLoading || packageURL.isEmpty)
            }
            HStack {
                Button("同梱サンプルを読み込む") {
                    loadPackage(from: SamplePackage.json, source: "同梱サンプル")
                }
                .buttonStyle(.bordered)
                Spacer()
                Text(statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding()
    }

    @ViewBuilder
    private var packageArea: some View {
        if let package {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(package.elements.enumerated()), id: \.offset) { _, element in
                        PackageElementRow(element: element, runner: runner) {
                            appState.navigateToWeb($0)
                        }
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            VStack(spacing: 12) {
                Image(systemName: "square.grid.2x2")
                    .font(.system(size: 44))
                    .foregroundStyle(.secondary)
                Text("パッケージが読み込まれていません")
                    .foregroundStyle(.secondary)
                Text("「同梱サンプルを読み込む」ですぐに試せます。\n自分のサーバーに置いたJSONのURLでも読み込めます。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var outputArea: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("実行ログ")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("クリア") {
                    runner.output = ""
                }
                .font(.caption)
            }
            ScrollView {
                Text(runner.output)
                    .font(.footnote.monospaced())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .frame(maxHeight: 130)
        }
        .padding(8)
        .background(ShellTheme.surface)
    }

    private func fetchPackage() {
        guard let url = URL(string: packageURL) else {
            statusText = "URLが不正です"
            return
        }
        isLoading = true
        statusText = "取得中…"
        Task {
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                let text = String(data: data, encoding: .utf8) ?? ""
                await MainActor.run {
                    isLoading = false
                    loadPackage(from: text, source: url.absoluteString)
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    statusText = "取得失敗: \(error.localizedDescription)"
                }
            }
        }
    }

    private func loadPackage(from jsonText: String, source: String) {
        guard let data = jsonText.data(using: .utf8) else {
            statusText = "JSONの変換に失敗しました"
            return
        }
        do {
            let decoded = try JSONDecoder().decode(RemotePackage.self, from: data)
            package = decoded
            statusText = "読み込みました（\(source)）"
            if let onLoad = decoded.onLoad {
                runner.run(onLoad) { appState.navigateToWeb($0) }
            }
        } catch {
            statusText = "JSONの解析に失敗: \(error.localizedDescription)"
        }
    }
}

/// パッケージの要素1行分を描くビュー。
private struct PackageElementRow: View {
    let element: PackageElement
    @ObservedObject var runner: PackageRunner
    let navigate: (String) -> Void
    @ObservedObject private var store = KVStore.shared

    var body: some View {
        switch element.type {
        case "heading":
            Text(store.substitute(element.text ?? ""))
                .font(.title3)
                .fontWeight(.semibold)
        case "text":
            Text(store.substitute(element.text ?? ""))
                .font(.body)
        case "divider":
            Divider()
        case "button":
            Button {
                if let actions = element.actions {
                    runner.run(actions, navigate: navigate)
                }
            } label: {
                Text(element.label ?? "ボタン")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        case "textfield":
            if let key = element.key {
                PackageTextFieldRow(label: element.label ?? key, placeholder: element.placeholder ?? "", varKey: key)
            }
        case "toggle":
            if let key = element.key {
                PackageToggleRow(label: element.label ?? key, varKey: key)
            }
        case "image":
            if let raw = element.url, let url = URL(string: store.substitute(raw)) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                    case .failure:
                        Image(systemName: "photo")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                    default:
                        ProgressView()
                    }
                }
                .frame(maxWidth: .infinity)
            }
        default:
            Text("未知の要素: \(element.type)")
                .font(.footnote)
                .foregroundStyle(.red)
        }
    }
}

/// textfield 要素: 入力欄＋保存ボタン。保存で変数へ書き込む。
private struct PackageTextFieldRow: View {
    let label: String
    let placeholder: String
    let varKey: String
    @State private var text: String = ""
    @ObservedObject private var store = KVStore.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack {
                TextField(placeholder, text: $text)
                    .textFieldStyle(.roundedBorder)
                Button("保存") {
                    store.set(varKey, text)
                }
                .buttonStyle(.bordered)
            }
        }
        .onAppear {
            text = store.get(varKey) ?? ""
        }
    }
}

/// toggle 要素: 変数（"true"/"false"）の状態表示と切替。
private struct PackageToggleRow: View {
    let label: String
    let varKey: String
    @ObservedObject private var store = KVStore.shared

    var body: some View {
        Toggle(isOn: Binding(
            get: { store.get(varKey) == "true" },
            set: { store.set(varKey, $0 ? "true" : "false") }
        )) {
            Text(label)
        }
    }
}
