import SwiftUI

/// 道具箱タブ: ネイティブ機能のデモ集へのメニュー。
struct ToolboxView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("センサーと情報") {
                    NavigationLink {
                        DeviceInfoView()
                    } label: {
                        Label("デバイス情報", systemImage: "ipad")
                    }
                    NavigationLink {
                        MotionView()
                    } label: {
                        Label("モーションセンサー", systemImage: "gyroscope")
                    }
                }

                Section("音声") {
                    NavigationLink {
                        SpeechRecognitionView()
                    } label: {
                        Label("音声認識（日本語）", systemImage: "mic")
                    }
                    NavigationLink {
                        TTSView()
                    } label: {
                        Label("読み上げ", systemImage: "speaker.wave.2")
                    }
                }

                Section("画像") {
                    NavigationLink {
                        OCRView()
                    } label: {
                        Label("写真OCR", systemImage: "text.viewfinder")
                    }
                    NavigationLink {
                        CameraCaptureView()
                    } label: {
                        Label("カメラ撮影", systemImage: "camera")
                    }
                    NavigationLink {
                        DrawView()
                    } label: {
                        Label("お絵描き (PencilKit)", systemImage: "pencil.and.scribble")
                    }
                }

                Section("フィードバックと通知") {
                    NavigationLink {
                        NotifyHapticsView()
                    } label: {
                        Label("通知とハプティクス", systemImage: "hand.tap")
                    }
                }
            }
            .navigationTitle("道具箱")
        }
    }
}
