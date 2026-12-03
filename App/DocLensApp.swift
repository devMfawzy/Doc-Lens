import DocumentCore
import ExtractorFeature
import OnDeviceAI
import SwiftUI

@main
struct DocLensApp: App {
    @State private var dependencies = AppDependencies()

    var body: some Scene {
        WindowGroup {
            ExtractorScreen(viewModel: dependencies.extractor, onUseDemoMode: dependencies.switchToDemoMode)
                // New id = SwiftUI rebuilds the screen with the new view model.
                .id(dependencies.screenID)
        }
    }
}

// The only place that decides which analyzer the app uses.
@MainActor
@Observable
final class AppDependencies {
    private(set) var extractor: ExtractorViewModel
    private(set) var screenID = UUID()

    init() {
        // Add `-DemoAnalyzer` to the scheme's launch arguments to run without Apple Intelligence.
        let isDemoMode = ProcessInfo.processInfo.arguments.contains("-DemoAnalyzer")
        let analyzer: any DocumentAnalyzer = isDemoMode ? ScriptedAnalyzer() : FoundationModelsAnalyzer()
        extractor = ExtractorViewModel(analyzer: analyzer)
    }

    func switchToDemoMode() {
        extractor = ExtractorViewModel(analyzer: ScriptedAnalyzer())
        screenID = UUID()
    }
}
