# DocLens

Paste an email, invoice, or agreement and get a summary plus the key facts (date, amount,
people, tasks), fully on-device, with Apple's **Foundation Models** framework.
No API keys, no network, the text never leaves the phone.

## Modules

```
App (composition root: picks the analyzer)
 ├─ ExtractorFeature   SwiftUI screen + view model
 │   └─ DocumentCore   DocumentAnalyzer protocol, errors, fake analyzer
 └─ OnDeviceAI         Foundation Models implementation of DocumentAnalyzer
     └─ DocumentCore
```

- `DocumentCore` and `ExtractorFeature` don't import FoundationModels. The UI only knows the
  `DocumentAnalyzer` protocol.
- `ScriptedAnalyzer` is a fake used for previews, tests, and demo mode.

## Foundation Models usage

| Feature | API |
|---|---|
| Availability screens | `SystemLanguageModel.default.availability` |
| Streamed summary | `LanguageModelSession(instructions:)` + `streamResponse(to:)` |
| Key facts | `respond(to:generating:)` with a `@Generable` struct, `@Guide` descriptions and `.maximumCount`, greedy sampling |
| Faster first answer | `prewarm()` when the screen appears |
| Prompt injection | Document goes in the prompt inside `<document>` tags, never in the instructions |
| Errors | `LanguageModelError` mapped to app errors in `OnDeviceAI` |

## Run

Requires Xcode 27 and iOS 27.

```sh
brew install xcodegen   # once
xcodegen generate
open DocLens.xcodeproj
```

- **DocLens** scheme: uses the on-device model (Apple Intelligence must be on).
- **DocLens (Demo)** scheme: runs with `-DemoAnalyzer`, no model needed.

Tests: `⌘U` in Xcode, or

```sh
cd Packages/DocLensKit
xcodebuild -scheme DocLensKit-Package -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
```
