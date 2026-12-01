import SwiftUI

/// JSコンソールタブ: JavaScriptCore で JS を実行し、native ブリッジを試す。
struct JSConsoleView: View {
    @AppStorage("lastScript") private var script: String = JSConsoleView.defaultScript
    @State private var output: String = ""

    static let defaultScript = """
        // native ブリッジのデモ
        native.log('モデル: ' + native.deviceModel());
        native.log('OS: ' + native.osVersion());
        native.log('バッテリー: ' + native.batteryLevel());
        native.storageSet('memo', 'JSから保存した値');
        native.log('保存値: ' + native.storageGet('memo'));
        native.log('現在時刻: ' + native.now());
        'done';
        """

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                TextEditor(text: $script)
                    .font(.body.monospaced())
                    .padding(6)
                    .background(ShellTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .frame(maxHeight: .infinity)

                HStack {
                    Button {
                        runScript()
                    } label: {
                        Label("実行", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    Button("出力クリア") {
                        output = ""
                    }
                    .buttonStyle(.bordered)
                }

                ScrollView {
                    Text(output.isEmpty ? "（出力がここに出ます）" : output)
                        .font(.footnote.monospaced())
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .frame(maxHeight: .infinity)
                .padding(8)
                .background(ShellTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding()
            .background(ShellTheme.background)
            .navigationTitle("JSコンソール (JavaScriptCore)")
        }
    }

    private func append(_ line: String) {
        if output.isEmpty {
            output = line
        } else {
            output += "\n" + line
        }
    }

    private func runScript() {
        append("--- 実行 ---")
        let (result, exception) = JSEngine.shared.evaluate(script) { line in
            append(line)
        }
        if let exception {
            append("例外: \(exception)")
        } else if !result.isEmpty {
            append("=> \(result)")
        }
    }
}
