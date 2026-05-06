# CLAUDE.md

## WHAT

PitaCam is a native iOS app for taking better group selfies with the back ultra-wide camera.

The app detects faces in real time, calculates a Pita Score, gives non-verbal sound and haptic guidance for left, right, up, and down corrections, and automatically captures when the composition is good.

The app has a free plan with ads and a one-time Remove Ads purchase. The paid plan removes ads only. All camera, scoring, haptic, sound, score display, watermark, save, and share features are available to free users.

## WHY

Back-camera 0.5x group selfies are hard because the user cannot see the screen while taking the photo.

The product solves this by converting composition quality into sensory feedback:

- Sound represents score and vertical/directional cues.
- Haptics represent direction and confirmation.
- Auto capture removes the need to guess the best timing.
- Pita Score makes the result understandable.
- Share output helps the product spread naturally.

The app must feel like a camera utility, not a social network, not a paid AI tool, and not a photo editing app.

## HOW

### Technical Stack

- Platform: iOS
- Minimum OS: iOS 17.0
- Language: Swift
- UI: SwiftUI
- Camera: AVFoundation
- Face detection: Vision
- Haptics: Core Haptics
- Motion: Core Motion
- Audio: AVFoundation
- Purchase: StoreKit 2
- Ads: `AdProvider` abstraction with optional real SDK implementation
- Persistence:
  - `UserDefaults` for settings and simple state
  - lightweight local storage for capture metadata if needed
- Photo saving:
  - Photos framework

### Directory Structure

```text
PitaCam/
  App/
    PitaCamApp.swift
    AppEnvironment.swift

  Features/
    Camera/
      CameraView.swift
      CameraViewModel.swift
      CameraSessionController.swift
      CameraPermissionView.swift
      CameraPreviewView.swift
      CaptureButton.swift
      TargetCountPicker.swift

    Preview/
      ResultPreviewView.swift
      ResultPreviewViewModel.swift
      ShareImageRenderer.swift
      PhotoLibrarySaver.swift

    Settings/
      SettingsView.swift
      SettingsViewModel.swift

    Purchase/
      PurchaseManager.swift
      PurchaseState.swift
      StoreKitProductIDs.swift

    Ads/
      AdProvider.swift
      MockAdProvider.swift
      AdBannerView.swift

    Review/
      ReviewPromptManager.swift
      ReviewPromptState.swift

  Core/
    Scoring/
      PitaScoreCalculator.swift
      PitaScoreConstants.swift
      PitaScoreComponents.swift
      DirectionCueCalculator.swift
      DirectionCue.swift

    Vision/
      FaceDetectionService.swift
      DetectedFace.swift
      VisionBoundingBoxConverter.swift

    Feedback/
      AudioFeedbackEngine.swift
      HapticFeedbackEngine.swift
      FeedbackCoordinator.swift

    Motion/
      MotionStabilityService.swift

    Settings/
      AppSettings.swift
      AppSettingsStore.swift

    Models/
      CaptureSessionModel.swift
      FrameAnalysis.swift
      CaptureResult.swift
      ShareExport.swift

    Utilities/
      Clamp.swift
      TimeWindowBuffer.swift
      ImageRenderer.swift

  Resources/
    Assets.xcassets
    Info.plist
    Localizable.xcstrings

  Tests/
    PitaScoreCalculatorTests.swift
    DirectionCueCalculatorTests.swift
    SettingsInversionTests.swift
    PurchaseStateTests.swift
    ReviewPromptEligibilityTests.swift
```

### Design Intent

#### Camera Layer

Camera code must be isolated from SwiftUI views.

`CameraSessionController` owns:

- camera selection
- capture session setup
- preview output
- video data output
- photo output
- session lifecycle

`CameraViewModel` owns:

- current Pita Score
- current direction cue
- current target count
- auto capture state
- preview navigation state

This separation prevents SwiftUI lifecycle changes from corrupting camera state.

#### Scoring Layer

`PitaScoreCalculator` must be pure Swift.

Input:

- detected faces
- expected face count
- brightness
- stability metrics

Output:

- total score
- score components
- group center
- median face height

The score calculator must not depend on camera, Vision, SwiftUI, Core Haptics, StoreKit, ads, or Photos.

#### Direction Layer

`DirectionCueCalculator` must be pure Swift.

Input:

- detected faces
- expected face count
- score
- group center
- safe area constants
- inversion settings

Output:

- final direction cue

The raw cue and inverted cue should be testable separately.

#### Feedback Layer

`FeedbackCoordinator` receives:

- Pita Score
- Direction Cue
- app settings
- capture state

It decides whether to call:

- `AudioFeedbackEngine`
- `HapticFeedbackEngine`

The feedback engines must not calculate score.

#### Purchase Layer

`PurchaseManager` owns StoreKit 2 product loading, purchase, verification, entitlement refresh, and restore.

Paid state must expose one boolean:

- `adsRemoved`

No other feature should read paid state.

#### Ads Layer

Ads must be behind `AdProvider`.

The UI should depend on:

- `shouldShowAds`

`shouldShowAds = !purchaseState.adsRemoved`

Ad provider failures must not block UI.

#### Settings Layer

Settings must be the only place where Remove Ads is visible.

Settings must store:

- auto capture enabled
- sound feedback enabled
- haptic feedback enabled
- show Pita Score
- show PitaCam watermark
- invert left/right guidance
- invert up/down guidance
- target count defaults if needed

#### Share Rendering

Share output must be rendered as a generated image.

The renderer must take:

- captured image
- score
- detected count
- expected count
- watermark setting
- score display setting
- template type

The renderer must output a `UIImage`.

No social SDK is allowed.

### Avoid These Implementations

- Do not put camera setup directly inside SwiftUI views.
- Do not run Vision on the main thread.
- Do not store raw camera frames persistently.
- Do not use speech synthesis.
- Do not use torch or flash for guidance.
- Do not show ads during live camera preview.
- Do not show interstitial ads.
- Do not implement a paywall screen.
- Do not show paid upgrade prompts.
- Do not lock any feature behind payment.
- Do not use paid state outside ad visibility logic.
- Do not request microphone permission.
- Do not request location permission.
- Do not add account login.
- Do not add cloud sync.
- Do not add social feed.
- Do not add image upload.
- Do not add face identity recognition.
- Do not add beauty filters.
- Do not add automatic posting.
- Do not hard-code purchase price in UI.
- Do not use watermark text other than `PitaCam`.

### Execution Commands

```bash
# Open project
open PitaCam.xcodeproj

# Build from CLI
xcodebuild \
  -project PitaCam.xcodeproj \
  -scheme PitaCam \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  build

# Run tests
xcodebuild \
  -project PitaCam.xcodeproj \
  -scheme PitaCam \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  test
```

If the project uses `.xcworkspace`, use:

```bash
xcodebuild \
  -workspace PitaCam.xcworkspace \
  -scheme PitaCam \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  build

xcodebuild \
  -workspace PitaCam.xcworkspace \
  -scheme PitaCam \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  test
```

### Required Info.plist Entries

```text
NSCameraUsageDescription = PitaCam needs camera access to detect faces and take photos.
NSPhotoLibraryAddUsageDescription = PitaCam needs permission to save photos to your library.
```

Do not add:

```text
NSMicrophoneUsageDescription
NSLocationWhenInUseUsageDescription
NSFaceIDUsageDescription
```

### Constraints

- `spec.md` is the only source of truth.
- All image processing must be on-device.
- No backend is allowed.
- No account system is allowed.
- Paid plan removes ads only.
- All features must be available to free users.
- Purchase entry must exist only in Settings.
- Review prompt must not block functionality.
- Ads must not interrupt capture.
- Sound and haptic feedback must be independently toggleable.
- Pita Score display must be toggleable.
- `PitaCam` watermark must be toggleable.
- App must keep manual capture usable even if face detection fails.
