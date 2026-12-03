import DocumentCore
import SwiftUI
import UIKit

/// Shown instead of the editor when the model can't run. Each reason gets its own fix.
struct AvailabilityNotice: View {
    let reason: AnalyzerAvailability.Reason
    let onCheckAgain: () -> Void
    let onUseDemoMode: (() -> Void)?
    @Environment(\.openURL) private var openURL

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: iconName)
        } description: {
            Text(explanation)
        } actions: {
            if reason == .appleIntelligenceNotEnabled,
               let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                Button("Open Settings") { openURL(settingsURL) }
                    .buttonStyle(.borderedProminent)
            }
            if reason == .modelNotReady || reason == .unknown {
                Button("Check again", action: onCheckAgain)
                    .buttonStyle(.borderedProminent)
            }
            if let onUseDemoMode {
                Button("Try demo mode", action: onUseDemoMode)
                    .buttonStyle(.bordered)
            }
        }
    }

    private var title: String {
        switch reason {
        case .deviceNotEligible: "Device not supported"
        case .appleIntelligenceNotEnabled: "Turn on Apple Intelligence"
        case .modelNotReady: "Model is getting ready"
        case .unknown: "Model unavailable"
        }
    }

    private var explanation: String {
        switch reason {
        case .deviceNotEligible:
            "DocLens needs a device that supports Apple Intelligence."
        case .appleIntelligenceNotEnabled:
            "DocLens runs fully on your device. Turn on Apple Intelligence in Settings to use it."
        case .modelNotReady:
            "The on-device model is still downloading. This can take a few minutes."
        case .unknown:
            "The on-device model can't run right now. Please try again later."
        }
    }

    private var iconName: String {
        switch reason {
        case .deviceNotEligible: "iphone.slash"
        case .appleIntelligenceNotEnabled: "apple.intelligence"
        case .modelNotReady: "arrow.down.circle"
        case .unknown: "exclamationmark.triangle"
        }
    }
}
