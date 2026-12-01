import SwiftUI
import WebKit

/// Web タブ: URLバー付き WKWebView。ランチャーの navigate アクションでも開ける。
struct WebTabView: View {
    @EnvironmentObject private var appState: AppState
    @AppStorage("webHomeURL") private var webHomeURL: String = "https://example.com"
    @State private var addressText: String = ""
    @State private var requestURL: String = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    TextField("URL", text: $addressText)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .onSubmit {
                            load(addressText)
                        }
                    Button("開く") {
                        load(addressText)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(8)

                Divider()

                WebView(requestURL: requestURL)
            }
            .navigationTitle("Web")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if requestURL.isEmpty {
                    addressText = webHomeURL
                    requestURL = webHomeURL
                }
            }
            .onChange(of: appState.webTargetURL) { newValue in
                guard !newValue.isEmpty else { return }
                addressText = newValue
                requestURL = newValue
            }
        }
    }

    private func load(_ raw: String) {
        var text = raw.trimmingCharacters(in: .whitespaces)
        if !text.isEmpty, !text.contains("://") {
            text = "https://" + text
        }
        addressText = text
        requestURL = text
        if !text.isEmpty {
            webHomeURL = text
        }
    }
}

private struct WebView: UIViewRepresentable {
    let requestURL: String

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        context.coordinator.lastLoaded = requestURL
        if let url = URL(string: requestURL), !requestURL.isEmpty {
            webView.load(URLRequest(url: url))
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard !requestURL.isEmpty, requestURL != context.coordinator.lastLoaded else { return }
        context.coordinator.lastLoaded = requestURL
        if let url = URL(string: requestURL) {
            webView.load(URLRequest(url: url))
        }
    }

    final class Coordinator {
        var lastLoaded: String = ""
    }
}
