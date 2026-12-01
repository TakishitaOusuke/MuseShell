import SwiftUI
import UIKit
import CoreMotion

/// デバイス情報（NativeProbe の DeviceTab と同じ手法）。
struct DeviceInfoView: View {
    @State private var batteryLevel: Float = UIDevice.current.batteryLevel
    @State private var batteryState: UIDevice.BatteryState = UIDevice.current.batteryState

    private let refreshTimer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    private var machineIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        return mirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
    }

    private var storageInfo: (total: Int64, free: Int64)? {
        guard let attributes = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
              let total = attributes[.systemSize] as? NSNumber,
              let free = attributes[.systemFreeSize] as? NSNumber else {
            return nil
        }
        return (total.int64Value, free.int64Value)
    }

    private var batteryStateText: String {
        switch batteryState {
        case .charging: return "充電中"
        case .full: return "満充電"
        case .unplugged: return "バッテリー駆動中"
        default: return "不明"
        }
    }

    var body: some View {
        List {
            Section("デバイス") {
                LabeledContent("モデル", value: UIDevice.current.model)
                LabeledContent("機種ID", value: machineIdentifier)
                LabeledContent("名前", value: UIDevice.current.name)
                LabeledContent("OS", value: "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)")
            }

            Section("バッテリー") {
                if batteryLevel >= 0 {
                    LabeledContent("残量", value: "\(Int(batteryLevel * 100))%")
                } else {
                    LabeledContent("残量", value: "取得不可")
                }
                LabeledContent("状態", value: batteryStateText)
            }

            Section("ストレージ") {
                if let storage = storageInfo {
                    LabeledContent("総容量", value: ByteCountFormatter.string(fromByteCount: storage.total, countStyle: .file))
                    LabeledContent("空き容量", value: ByteCountFormatter.string(fromByteCount: storage.free, countStyle: .file))
                    LabeledContent("使用量", value: ByteCountFormatter.string(fromByteCount: storage.total - storage.free, countStyle: .file))
                } else {
                    Text("取得できませんでした")
                        .foregroundStyle(.secondary)
                }
            }

            Section("画面") {
                let bounds = UIScreen.main.bounds
                LabeledContent("解像度 (pt)", value: "\(Int(bounds.width)) × \(Int(bounds.height))")
                LabeledContent("スケール", value: String(format: "%.1f", UIScreen.main.scale))
            }

            Section("ハードウェア機能") {
                // iPad には Taptic Engine が無く、振動自体が発生しない（実機確認済み）。
                // 「押しても反応しないボタン」を置く代わりに、対応可否をここで明示する。
                LabeledContent("ハプティクス", value: HapticsHelper.isSupported ? "対応" : "非対応")
                if !HapticsHelper.isSupported {
                    Text("このデバイスには振動ハードウェア（Taptic Engine）が搭載されていないため、ハプティクスは動作しません。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("デバイス情報")
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            batteryLevel = UIDevice.current.batteryLevel
            batteryState = UIDevice.current.batteryState
        }
        .onReceive(refreshTimer) { _ in
            batteryLevel = UIDevice.current.batteryLevel
            batteryState = UIDevice.current.batteryState
        }
    }
}

/// CoreMotion の加速度・ジャイロのライブ表示（約10Hz）。
struct MotionView: View {
    @StateObject private var motion = MotionViewModel()

    var body: some View {
        List {
            Section("加速度 (G)") {
                valueRow("X", motion.accelX)
                valueRow("Y", motion.accelY)
                valueRow("Z", motion.accelZ)
            }

            Section("ジャイロ (rad/s)") {
                valueRow("X", motion.gyroX)
                valueRow("Y", motion.gyroY)
                valueRow("Z", motion.gyroZ)
            }

            Section {
                if motion.isRunning {
                    Button("停止", role: .destructive) {
                        motion.stop()
                    }
                } else {
                    Button("計測開始") {
                        motion.start()
                    }
                }
                if let error = motion.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.footnote)
                }
            }
        }
        .navigationTitle("モーションセンサー (CoreMotion)")
        .onAppear {
            motion.start()
        }
        .onDisappear {
            motion.stop()
        }
    }

    private func valueRow(_ axis: String, _ value: Double) -> some View {
        HStack {
            Text(axis)
                .font(.body.monospacedDigit())
                .frame(width: 24, alignment: .leading)
            ProgressView(value: min(abs(value), 2.0), total: 2.0)
            Text(String(format: "%+.3f", value))
                .font(.body.monospacedDigit())
                .frame(width: 90, alignment: .trailing)
        }
    }
}

@MainActor
private final class MotionViewModel: ObservableObject {
    @Published var accelX: Double = 0
    @Published var accelY: Double = 0
    @Published var accelZ: Double = 0
    @Published var gyroX: Double = 0
    @Published var gyroY: Double = 0
    @Published var gyroZ: Double = 0
    @Published var isRunning: Bool = false
    @Published var errorMessage: String?

    private let manager = CMMotionManager()
    private let queue = OperationQueue()

    func start() {
        guard !isRunning else { return }
        errorMessage = nil

        manager.accelerometerUpdateInterval = 0.1
        manager.gyroUpdateInterval = 0.1

        if manager.isAccelerometerAvailable {
            manager.startAccelerometerUpdates(to: queue) { [weak self] data, _ in
                guard let data else { return }
                let x = data.acceleration.x
                let y = data.acceleration.y
                let z = data.acceleration.z
                Task { @MainActor in
                    self?.accelX = x
                    self?.accelY = y
                    self?.accelZ = z
                }
            }
        } else {
            errorMessage = "加速度センサーが利用できません"
        }

        if manager.isGyroAvailable {
            manager.startGyroUpdates(to: queue) { [weak self] data, _ in
                guard let data else { return }
                let x = data.rotationRate.x
                let y = data.rotationRate.y
                let z = data.rotationRate.z
                Task { @MainActor in
                    self?.gyroX = x
                    self?.gyroY = y
                    self?.gyroZ = z
                }
            }
        } else {
            errorMessage = "ジャイロが利用できません"
        }

        isRunning = true
    }

    func stop() {
        manager.stopAccelerometerUpdates()
        manager.stopGyroUpdates()
        isRunning = false
    }
}
