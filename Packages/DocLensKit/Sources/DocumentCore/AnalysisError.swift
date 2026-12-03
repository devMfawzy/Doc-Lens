import Foundation

/// Errors shown to the user. Each analyzer converts its own errors into these,
/// so the UI doesn't need to import FoundationModels.
public enum AnalysisError: Error, Equatable, LocalizedError {
    case unavailable
    case tooLong
    case contentBlocked
    case unsupportedLanguage
    case busy
    case failed

    public var errorDescription: String? {
        switch self {
        case .unavailable: "The on-device model isn't available right now."
        case .tooLong: "This text is too long to analyze in one go. Try a shorter part."
        case .contentBlocked: "This text can't be analyzed because of safety rules."
        case .unsupportedLanguage: "This language isn't supported yet."
        case .busy: "The model is busy. Please try again in a moment."
        case .failed: "Something went wrong. Please try again."
        }
    }
}
