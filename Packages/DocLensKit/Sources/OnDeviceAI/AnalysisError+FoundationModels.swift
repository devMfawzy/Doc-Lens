import DocumentCore
import Foundation
import FoundationModels
import OSLog

private let logger = Logger(subsystem: "com.devmfawzy.DocLens", category: "OnDeviceAI")

extension AnalysisError {
    /// Converts a Foundation Models error into an error the UI can show.
    init(convertingModelError error: any Error) {
        if let alreadyConverted = error as? AnalysisError {
            self = alreadyConverted
            return
        }
        guard let modelError = error as? LanguageModelError else {
            logger.error("Unexpected error: \(String(describing: error), privacy: .public)")
            self = .failed
            return
        }

        switch modelError {
        case .contextSizeExceeded: self = .tooLong
        case .guardrailViolation, .refusal: self = .contentBlocked
        case .unsupportedLanguageOrLocale: self = .unsupportedLanguage
        case .rateLimited, .timeout: self = .busy
        default:
            // Keep the real error in the logs, show something simple to the user.
            logger.error("Model error: \(String(describing: modelError), privacy: .public)")
            self = .failed
        }
    }
}
