import SwiftUI
import PencilKit
import UIKit
import UserNotifications

/// PencilKit お絵描き（NativeProbe の DrawTab と同じ構成）。
struct DrawView: View {
    @State private var canvasView = PKCanvasView()
    @State private var strokeCount: Int = 0
    @State private var isEraser: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            DrawCanvasView(canvasView: canvasView, strokeCount: $strokeCount)
                .background(Color.white)

            HStack(spacing: 16) {
                Text("ストローク数: \(strokeCount)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer()

                Button(isEraser ? "ペンに切替" : "消しゴムに切替") {
                    isEraser.toggle()
                    applyTool()
                }

                Button("クリア", role: .destructive) {
                    canvasView.drawing = PKDrawing()
                    strokeCount = 0
                }
            }
            .padding()
        }
        .navigationTitle("お絵描き (PencilKit)")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            applyTool()
        }
    }

    private func applyTool() {
        if isEraser {
            canvasView.tool = PKEraserTool(.bitmap)
        } else {
            canvasView.tool = PKInkingTool(.pen, color: .black, width: 5)
        }
    }
}

private struct DrawCanvasView: UIViewRepresentable {
    let canvasView: PKCanvasView
    @Binding var strokeCount: Int

    func makeCoordinator() -> Coordinator {
        Coordinator(strokeCount: $strokeCount)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.delegate = context.coordinator
        canvasView.drawingPolicy = .anyInput
        canvasView.backgroundColor = .white
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        @Binding var strokeCount: Int

        init(strokeCount: Binding<Int>) {
            _strokeCount = strokeCount
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            strokeCount = canvasView.drawing.strokes.count
        }
    }
}

/// 通知テスト + ハプティクス状態表示。
/// iPad はハプティクス非対応のため、テストボタンは対応デバイスでのみ表示し、
/// 非対応時は状態の説明だけを出す（押しても無反応なボタンを置かない）。
struct NotifyHapticsView: View {
    @State private var notificationStatus: String = "未確認"

    var body: some View {
        List {
            Section("ローカル通知") {
                Button("通知の許可をリクエスト") {
                    NotifyHelper.requestPermission { granted in
                        notificationStatus = granted ? "許可されました" : "許可されませんでした"
                    }
                }
                Button("5秒後にテスト通知を送る") {
                    NotifyHelper.schedule(title: "MuseShell", body: "ローカル通知のテストです。", delay: 5)
                    notificationStatus = "5秒後に通知します（バックグラウンドで見やすいです）"
                }
                LabeledContent("状態", value: notificationStatus)
            }

            Section("ハプティクス") {
                LabeledContent("対応状況", value: HapticsHelper.isSupported ? "対応" : "非対応")
                if HapticsHelper.isSupported {
                    Button("インパクト: 軽い") {
                        HapticsHelper.play("light")
                    }
                    Button("インパクト: 普通") {
                        HapticsHelper.play("medium")
                    }
                    Button("インパクト: 強い") {
                        HapticsHelper.play("heavy")
                    }
                    Button("通知フィードバック: 成功") {
                        HapticsHelper.play("success")
                    }
                    Button("選択フィードバック") {
                        HapticsHelper.play("selection")
                    }
                } else {
                    Text(HapticsHelper.unsupportedMessage + "（iPad には Taptic Engine が搭載されていません）")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("通知とハプティクス")
    }
}
