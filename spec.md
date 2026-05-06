# spec.md

## Objective

PitaCam is an iOS camera app that helps users take better group selfies with the back ultra-wide camera by using real-time face detection, sound, haptics, and automatic capture.

The app must maximize the number of fully visible faces and guide the user toward a better composition without requiring the user to look at the screen.

## Target User

- iPhone users who often take 0.5x back-camera selfies.
- Users who take group photos during travel, parties, school events, car rides, restaurants, or casual hangouts.
- Users who want all faces to fit in the photo without relying on the front camera.
- Users who prefer non-verbal feedback such as sound pitch, beep patterns, and vibration patterns.

## Problem

When taking group selfies with the iPhone back camera at 0.5x, the user cannot see the screen. This causes the following failures:

- A person at the edge is cut off.
- A face is too close to the frame edge and becomes distorted.
- The group is shifted too far left, right, up, or down.
- The photo is taken before everyone fits.
- The user cannot tell whether the current composition is good.
- Voice guidance is socially awkward in group situations.

## Core Features

- Back ultra-wide camera capture.
- Real-time face detection.
- Target people count selection.
- Pita Score calculation from face count, edge safety, composition, face size, spacing, stability, and brightness.
- Sound feedback that changes based on score and direction.
- Haptic feedback that indicates left, right, up, and down correction.
- Automatic capture when the score remains high for a fixed duration.
- Manual capture button.
- Result preview.
- Share sheet export.
- Optional `PitaCam` watermark.
- Optional Pita Score display.
- Free plan with ads.
- One-time paid plan to remove ads only.
- Review prompt after successful usage.
- Settings screen.

## Out of Scope

- Android support.
- Front-camera mode.
- Voice guidance.
- Speech synthesis.
- Flash or torch-based guidance.
- Face identity recognition.
- Gender, age, race, or emotion classification.
- Cloud upload of images or face data.
- User accounts.
- Social graph.
- In-app feed.
- Direct posting to Instagram, TikTok, BeReal, LINE, or X.
- Beauty filters.
- Skin smoothing.
- AI image generation.
- Manual photo retouching.
- Subscription plan.
- Feature locking behind payment.
- Paid plan promotion popups.
- Paywall shown during capture.
- Paywall shown after capture.
- Watermark text other than `PitaCam`.
- Server-side analytics.
- Remote configuration.
- Location tracking.

## User Flows

```mermaid
flowchart TD
    A[Launch App] --> B{Camera Permission Granted?}
    B -- No --> C[Show Permission Request Screen]
    C --> D[Request Camera Permission]
    D --> B
    B -- Yes --> E[Open Camera Screen]

    E --> F{Ultra-Wide Back Camera Available?}
    F -- Yes --> G[Start 0.5x Back Camera Session]
    F -- No --> H[Start Back Wide Camera Fallback]
    H --> I[Show Non-blocking Fallback Notice]

    G --> J[User Selects Target People Count]
    I --> J

    J --> K[Run Real-time Face Detection]
    K --> L[Calculate Pita Score]
    L --> M[Generate Direction Cue]
    M --> N[Play Sound Feedback]
    M --> O[Play Haptic Feedback]

    L --> P{Score >= Auto Capture Threshold?}
    P -- No --> K
    P -- Yes --> Q{Stable For Required Duration?}
    Q -- No --> K
    Q -- Yes --> R[Auto Capture Photo]

    E --> S[Manual Capture Button]
    S --> R

    R --> T[Show Result Preview]
    T --> U{User Action}
    U -- Save --> V[Save Photo]
    U -- Share --> W[Open Share Sheet]
    U -- Retake --> E
    U -- Settings --> X[Open Settings]
```

```mermaid
flowchart TD
    A[Settings Screen] --> B[Toggle Pita Score Display]
    A --> C[Toggle PitaCam Watermark]
    A --> D[Toggle Sound Feedback]
    A --> E[Toggle Haptic Feedback]
    A --> F[Adjust Direction Mapping]
    A --> G[Remove Ads]
    A --> H[Request Review]

    G --> I{Purchase Completed?}
    I -- Yes --> J[Hide Ads Everywhere]
    I -- No --> K[Keep Ads Visible]
```

## Functional Requirements

### FR-001 App Platform

- The app must be implemented as a native iOS app.
- Minimum supported iOS version: iOS 17.0.
- Primary language: Swift.
- UI framework: SwiftUI.
- Camera framework: AVFoundation.
- Vision framework: Apple Vision.
- Haptics framework: Core Haptics.
- Motion framework: Core Motion.
- Audio framework: AVFoundation audio APIs.
- Purchase framework: StoreKit 2.

### FR-002 Camera Permission

- On first launch, show a camera permission screen before accessing the camera.
- Request camera permission using `AVCaptureDevice.requestAccess(for: .video)`.
- If permission is denied, show:
  - Title: `Camera Access Needed`
  - Body: `PitaCam needs camera access to detect faces and take photos.`
  - Button: `Open Settings`
- The `Open Settings` button must open the iOS Settings page for the app.
- The app must not request microphone permission.

### FR-003 Camera Session

- Use the back ultra-wide camera when available.
- Select camera with:
  - `AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back)`
- If ultra-wide is unavailable, fallback to:
  - `AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)`
- When fallback is used, show a non-blocking notice:
  - `0.5x camera is not available on this device.`
- Use `AVCaptureSession.Preset.photo` for still photo capture.
- Use `AVCaptureVideoDataOutput` for real-time frame analysis.
- Use `AVCapturePhotoOutput` for photo capture.
- The camera preview must fill the screen.
- The preview must not show ads on top of the camera image.
- The preview must show face boxes only in debug builds.
- Face boxes must be hidden in release builds unless `Debug Overlay` is enabled in developer settings.

### FR-004 Target People Count

- The camera screen must allow target people count selection.
- Supported target count values:
  - `Auto`
  - `1`
  - `2`
  - `3`
  - `4`
  - `5`
  - `6`
  - `7`
  - `8`
  - `9`
  - `10`
  - `11`
  - `12`
- Default value: `Auto`.
- In `Auto` mode:
  - Track the maximum detected face count during the current capture session.
  - Use `max(1, rollingMaxDetectedFacesWithinLast3Seconds)` as the expected count.
- In manual mode:
  - Use the selected number as expected count.
- If detected count is lower than expected count, Pita Score must decrease.
- If detected count is higher than expected count, expected count must be updated only in `Auto` mode.

### FR-005 Real-time Face Detection

- Use `VNDetectFaceRectanglesRequest`.
- Process frames from `AVCaptureVideoDataOutput`.
- Convert Vision face bounding boxes to normalized top-left coordinate space:
  - `x = 0.0` means left edge.
  - `y = 0.0` means top edge.
  - `width = 1.0` means full frame width.
  - `height = 1.0` means full frame height.
- Each detected face must be represented as:
  - `id`
  - `boundingBox`
  - `centerX`
  - `centerY`
  - `width`
  - `height`
  - `timestamp`
- Face tracking IDs may be approximate.
- If stable tracking IDs are unavailable, assign IDs by nearest-neighbor matching between consecutive frames.
- Process at least 10 analysis frames per second on supported devices.
- If frame processing exceeds 100 ms for 10 consecutive frames, skip every other frame until average processing time is below 80 ms.

### FR-006 Composition Coordinate System

- All scoring logic must use normalized top-left coordinates.
- The final photo area is represented as:
  - `x: 0.0...1.0`
  - `y: 0.0...1.0`
- Safe face area:
  - `minX = 0.10`
  - `maxX = 0.90`
  - `minY = 0.12`
  - `maxY = 0.82`
- Ideal group face center:
  - `targetX = 0.50`
  - `targetY = 0.48`
- Acceptable ideal center tolerance:
  - horizontal tolerance: `0.12`
  - vertical tolerance: `0.14`
- Hard danger zones:
  - left edge: `x < 0.06`
  - right edge: `x > 0.94`
  - top edge: `y < 0.08`
  - bottom edge: `y > 0.88`
- A face is considered at risk of being cut if any part of its bounding box enters a hard danger zone.
- A face is considered distorted by edge position if its center is outside the safe face area.

### FR-007 Pita Score

- Pita Score must be an integer from `0` to `100`.
- Score must be recalculated for every analyzed frame.
- Score must be composed of the following components:

| Component | Max Points |
|---|---:|
| Face Count Score | 25 |
| Edge Safety Score | 20 |
| Position Score | 20 |
| Face Size Score | 10 |
| Spacing Score | 10 |
| Stability Score | 10 |
| Brightness Score | 5 |
| Total | 100 |

#### Face Count Score

- Let `detectedCount` be the number of currently detected faces.
- Let `expectedCount` be the selected or auto target count.
- Formula:
  - `faceCountScore = 25 * min(detectedCount / expectedCount, 1.0)`
- If `expectedCount <= 0`, use `expectedCount = 1`.

#### Edge Safety Score

- For each face, calculate distance to safe face area:
  - `leftMargin = face.minX - 0.10`
  - `rightMargin = 0.90 - face.maxX`
  - `topMargin = face.minY - 0.12`
  - `bottomMargin = 0.82 - face.maxY`
  - `minMargin = min(leftMargin, rightMargin, topMargin, bottomMargin)`
- If no faces are detected:
  - `edgeSafetyScore = 0`
- If any face enters hard danger zone:
  - `edgeSafetyScore = min(edgeSafetyScore, 5)`
- Base formula:
  - `edgeSafetyScore = 20 * clamp((minMargin + 0.08) / 0.16, 0.0, 1.0)`

#### Position Score

- Calculate union bounding box of all faces.
- Calculate union center:
  - `groupCenterX`
  - `groupCenterY`
- Calculate error:
  - `xError = abs(groupCenterX - 0.50) / 0.25`
  - `yError = abs(groupCenterY - 0.48) / 0.28`
  - `positionError = min(1.0, sqrt((xError * xError + yError * yError) / 2.0))`
- Formula:
  - `positionScore = 20 * (1.0 - positionError)`

#### Face Size Score

- Calculate median face height.
- Ideal median face height:
  - `0.14`
- Acceptable range:
  - minimum: `0.07`
  - maximum: `0.24`
- If median face height is within `0.10...0.18`, score is `10`.
- If median face height is outside `0.07...0.24`, score is `0`.
- Otherwise interpolate linearly.

#### Spacing Score

- If detected face count is `0`, score is `0`.
- If detected face count is `1`, score is `10`.
- For each pair of faces, calculate center distance.
- Calculate average face width.
- If minimum pair distance is less than `0.55 * averageFaceWidth`, score is `4`.
- If minimum pair distance is greater than or equal to `0.90 * averageFaceWidth`, score is `10`.
- Otherwise interpolate linearly.

#### Stability Score

- Use Core Motion device motion data and face movement history.
- Stability window: last `0.6` seconds.
- Calculate:
  - `angularVelocityMagnitude`
  - `averageFaceCenterMovement`
- Full score conditions:
  - `angularVelocityMagnitude < 0.35 rad/s`
  - `averageFaceCenterMovement < 0.025`
- Zero score conditions:
  - `angularVelocityMagnitude > 1.20 rad/s`
  - or `averageFaceCenterMovement > 0.080`
- Otherwise interpolate linearly.

#### Brightness Score

- Calculate average luminance from the current frame.
- Full score range:
  - `0.25...0.78`
- Zero score conditions:
  - luminance `< 0.12`
  - luminance `> 0.92`
- Otherwise interpolate linearly.
- Brightness calculation must use downsampled frame data.
- Brightness calculation must not block face detection.

### FR-008 Direction Cue Calculation

- Direction cues must be calculated from the current face union bounding box and safe area violations.
- Direction cue values:
  - `none`
  - `left`
  - `right`
  - `up`
  - `down`
  - `stepBack`
  - `hold`
- If no faces are detected:
  - direction cue must be `stepBack`.
- If detected count is less than expected count:
  - direction cue must be `stepBack` unless a detected face is in danger zone.
- If any face violates the left safe boundary:
  - direction cue must be `right`.
- If any face violates the right safe boundary:
  - direction cue must be `left`.
- If any face violates the top safe boundary:
  - direction cue must be `down`.
- If any face violates the bottom safe boundary:
  - direction cue must be `up`.
- If no safe boundary is violated:
  - compare group center to ideal center.
- Horizontal correction:
  - if `groupCenterX < 0.42`, cue is `right`.
  - if `groupCenterX > 0.58`, cue is `left`.
- Vertical correction:
  - if `groupCenterY < 0.36`, cue is `down`.
  - if `groupCenterY > 0.62`, cue is `up`.
- If both horizontal and vertical corrections are needed:
  - choose the axis with larger normalized error.
  - alternate axes every `0.8` seconds if both errors remain above threshold.
- If score is greater than or equal to `90`:
  - direction cue must be `hold`.

### FR-009 Direction Mapping Settings

- Because back-camera selfie direction can feel reversed to users, settings must include:
  - `Invert Left/Right Guidance`
  - `Invert Up/Down Guidance`
- Default:
  - `Invert Left/Right Guidance = false`
  - `Invert Up/Down Guidance = false`
- Direction cue must be transformed by these settings before feedback is generated.
- The scoring logic must not be affected by inversion settings.

### FR-010 Sound Feedback

- Sound feedback must not use speech.
- Sound feedback must be optional.
- Default: enabled.
- Sound feedback has two layers:
  - score tone
  - direction cue pattern

#### Score Tone

- Score tone must represent Pita Score.
- Frequency range:
  - minimum: `220 Hz`
  - maximum: `880 Hz`
- Formula:
  - `frequency = 220 + (score / 100) * 660`
- Volume range:
  - minimum: `0.05`
  - maximum: `0.35`
- If score is below `30`, use short pulses every `450 ms`.
- If score is `30...69`, use short pulses every `280 ms`.
- If score is `70...89`, use short pulses every `160 ms`.
- If score is `90...100`, use a steady soft tone.
- Score tone must stop immediately when photo capture starts.

#### Direction Cue Sound Patterns

- Direction cue patterns must be played at most once every `700 ms`.
- Direction cue sound must briefly duck score tone volume by `60%`.

| Direction | Sound Pattern |
|---|---|
| left | two low beeps: `330 Hz`, `330 Hz`, interval `120 ms` |
| right | three mid beeps: `520 Hz`, `520 Hz`, `520 Hz`, interval `80 ms` |
| up | rising two-tone: `440 Hz` then `660 Hz`, interval `100 ms` |
| down | falling two-tone: `660 Hz` then `440 Hz`, interval `100 ms` |
| stepBack | low pulse: `220 Hz`, repeated twice, interval `180 ms` |
| hold | success chime: `660 Hz`, `880 Hz`, interval `90 ms` |

### FR-011 Haptic Feedback

- Haptic feedback must use Core Haptics when available.
- If Core Haptics is unavailable, fallback to `UIImpactFeedbackGenerator`.
- Haptic feedback must be optional.
- Default: enabled.
- Haptic cue must be generated at most once every `500 ms`.
- Haptic intensity must scale with correction error.
- Minimum haptic intensity: `0.25`.
- Maximum haptic intensity: `0.85`.

| Direction | Haptic Pattern |
|---|---|
| left | two long soft pulses at `0 ms`, `220 ms` |
| right | three short sharp taps at `0 ms`, `80 ms`, `160 ms` |
| up | three rising light taps at `0 ms`, `90 ms`, `180 ms` |
| down | two heavy slow pulses at `0 ms`, `260 ms` |
| stepBack | one low heavy pulse every `700 ms` |
| hold | one crisp confirmation tap |

### FR-012 Automatic Capture

- Auto capture must be enabled by default.
- Auto capture threshold:
  - `Pita Score >= 90`
- Required stable duration:
  - `0.8` seconds
- During the stable duration:
  - score must remain `>= 88`
  - direction cue must be `hold`
  - detected face count must be greater than or equal to expected count
- When conditions are satisfied:
  - play hold haptic
  - play success chime
  - capture photo using `AVCapturePhotoOutput`
- Auto capture must trigger only once per capture state.
- After an auto capture, user must explicitly tap `Retake` to restart auto capture.
- Auto capture must be disabled during result preview.

### FR-013 Manual Capture

- Camera screen must include a manual capture button.
- Manual capture must work regardless of Pita Score.
- Manual capture must include current score metadata.
- Manual capture must stop score tone immediately.
- Manual capture must not require target count to be satisfied.

### FR-014 Result Preview

- After capture, show result preview screen.
- Preview must show:
  - captured image
  - Pita Score if enabled
  - detected face count
  - expected face count
  - buttons:
    - `Save`
    - `Share`
    - `Retake`
    - `Settings`
- If Pita Score display is disabled:
  - hide numeric score
  - still allow internal score metadata to be stored locally.
- If watermark is enabled:
  - preview must show `PitaCam` watermark.
- Watermark text must be exactly:
  - `PitaCam`

### FR-015 Watermark

- Watermark setting name:
  - `Show PitaCam Watermark`
- Default: enabled.
- Watermark text:
  - `PitaCam`
- Watermark position:
  - bottom-right.
- Watermark margin:
  - `24 px` from right edge.
  - `24 px` from bottom edge.
- Watermark opacity:
  - `0.72`
- Watermark must not include:
  - `Shot with`
  - hashtags
  - username
  - URL
  - QR code
- Watermark must be applied to exported share images when enabled.
- Watermark must be applied to saved processed images when enabled.
- Original unprocessed photo may be kept temporarily only for preview processing.
- No original image may be uploaded.

### FR-016 Pita Score Display Setting

- Setting name:
  - `Show Pita Score`
- Default: enabled.
- When enabled:
  - show score on camera screen.
  - show score on result preview.
  - include score in score-card share template.
- When disabled:
  - hide score on camera screen.
  - hide score on result preview.
  - do not include score in share output.
- Internal scoring must continue even when display is disabled.

### FR-017 Share Feature

- Result preview must include a `Share` button.
- Share must use native iOS share sheet.
- Share output must be a generated image.
- Share output must respect:
  - watermark setting
  - Pita Score setting
- Share templates:
  - `Photo`
  - `Score Card`
- Default template:
  - `Photo`
- `Photo` template:
  - captured photo
  - optional `PitaCam` watermark
- `Score Card` template:
  - captured photo
  - optional `PitaCam` watermark
  - optional Pita Score
  - optional detected count text
- Score Card text:
  - `Pita Score: {score}`
  - `{detectedCount}/{expectedCount} faces`
- The app must not require login to share.
- The app must not post automatically to any social service.

### FR-018 Save Feature

- Result preview must include a `Save` button.
- Save must write the processed image to the user’s photo library.
- Request photo library add permission if needed.
- Required Info.plist key:
  - `NSPhotoLibraryAddUsageDescription`
- If save succeeds, show:
  - `Saved`
- If save fails, show:
  - `Could not save photo`

### FR-019 Ads

- Free plan must show ads.
- Paid plan must hide ads.
- Ads must not appear on top of the live camera preview.
- Ads may appear only in:
  - result preview bottom area
  - settings screen bottom area
- Ads must not interrupt capture.
- Ads must not be full-screen interstitial ads.
- Ads must not appear before auto capture.
- Ads must not appear immediately after auto capture as a blocking modal.
- Ads must be implemented behind an `AdProvider` protocol.
- If ad SDK credentials are missing, use `MockAdProvider`.
- Paid state must override ad visibility globally.

### FR-020 Paid Plan

- Paid plan name:
  - `Remove Ads`
- Product type:
  - non-consumable in-app purchase.
- Product ID:
  - `com.pitacam.remove_ads`
- Price intention:
  - one-time purchase around JPY 800.
- Displayed price must come from StoreKit product metadata.
- Paid plan must remove ads only.
- Paid plan must not unlock additional features.
- Paid plan must not remove watermark.
- Paid plan must not change Pita Score availability.
- Paid plan must not change capture quality.
- Paid plan must not change sharing features.
- Paid plan must not be promoted via popup.
- Paid plan entry point must exist only in Settings:
  - row title: `Remove Ads`
  - subtitle: localized StoreKit price if available.
- Restore purchase must be available in Settings.

### FR-021 Review Prompt

- The app may request review using Apple’s standard review prompt.
- Use `SKStoreReviewController`.
- Do not use custom fake review dialogs.
- Do not require review for any feature.
- Do not reward users for reviewing.
- Review prompt eligibility:
  - user has completed at least `3` successful captures.
  - successful capture means Pita Score `>= 85`.
  - user has used the app on at least `2` different calendar days.
  - prompt has not been requested in the last `30` days.
- Review prompt may be triggered only after:
  - user saves a successful photo.
  - or user shares a successful photo.
- Settings may include:
  - `Rate PitaCam`
- `Rate PitaCam` may open App Store review page if app ID is configured.

### FR-022 Settings Screen

- Settings must include:

| Section | Row |
|---|---|
| Capture | Auto Capture |
| Feedback | Sound Feedback |
| Feedback | Haptic Feedback |
| Feedback | Invert Left/Right Guidance |
| Feedback | Invert Up/Down Guidance |
| Display | Show Pita Score |
| Display | Show PitaCam Watermark |
| Plan | Remove Ads |
| Plan | Restore Purchase |
| Support | Rate PitaCam |
| Support | Privacy |

- Settings must not include aggressive upgrade copy.
- Settings must not use modal paywall.
- `Remove Ads` row must open purchase confirmation.
- `Restore Purchase` must restore StoreKit entitlements.

### FR-023 Privacy

- Images must be processed on-device.
- Face rectangles must be processed on-device.
- No image may be uploaded to a server.
- No face data may be uploaded to a server.
- No biometric identity profile may be created.
- No user account may be created.
- No location data may be requested.
- No microphone data may be requested.
- Temporary frame buffers must be released after analysis.
- Captured images may be stored only when the user taps Save or Share, or when auto capture produces a preview.

### FR-024 Error States

- Camera permission denied:
  - show permission screen.
- Camera unavailable:
  - show `Camera is unavailable on this device.`
- Face detection unavailable:
  - allow manual capture.
  - show `Face guidance is unavailable. Manual capture is still available.`
- Photo save failed:
  - show error toast.
- Purchase failed:
  - show `Purchase could not be completed.`
- Restore failed:
  - show `No previous purchase found.`
- Ad failed to load:
  - hide ad area.
  - do not block user flow.

## Non-Functional Requirements

### Performance

- Real-time analysis target:
  - minimum `10 FPS`.
  - target `15 FPS` or higher.
- Frame analysis time:
  - target below `80 ms`.
  - must degrade gracefully above `100 ms`.
- Camera preview must remain responsive while analysis runs.
- Photo capture button response time must be below `150 ms`.
- Sound feedback latency must be below `100 ms`.
- Haptic feedback latency must be below `80 ms`.

### Battery

- Stop camera session when app enters background.
- Stop audio engine when camera screen is not active.
- Stop haptic engine when camera screen is not active.
- Stop Core Motion updates when camera screen is not active.
- Avoid processing every frame if thermal state is serious or critical.

### Privacy

- No server upload.
- No login.
- No location tracking.
- No microphone permission.
- No face identity recognition.
- No persistent storage of frame-by-frame face data after app termination.

### Accessibility

- App must work with:
  - sound only
  - haptics only
  - sound and haptics
  - neither sound nor haptics with visual score only
- Settings must allow sound and haptics to be disabled independently.
- Buttons must have accessibility labels.
- Camera capture button accessibility label:
  - `Capture photo`
- Settings button accessibility label:
  - `Open settings`

### Reliability

- App must not crash if no face is detected.
- App must not crash if camera is unavailable.
- App must not crash if StoreKit products fail to load.
- App must not crash if ad provider fails.
- App must not auto capture more than once per preview cycle.
- App must continue manual capture even when Vision fails.

### Security

- Do not store StoreKit transaction data manually except entitlement state.
- Verify StoreKit transactions using StoreKit 2 verification APIs.
- Do not include secret API keys in source code.
- Ad SDK IDs must be stored in configuration files excluded from public commits when necessary.

## Data Model

```mermaid
erDiagram
    APP_SETTINGS ||--|| PURCHASE_STATE : uses
    APP_SETTINGS ||--|| REVIEW_PROMPT_STATE : uses
    APP_SETTINGS ||--o{ CAPTURE_SESSION : configures
    CAPTURE_SESSION ||--o{ FRAME_ANALYSIS : contains
    CAPTURE_SESSION ||--o{ CAPTURE_RESULT : produces
    CAPTURE_RESULT ||--o{ SHARE_EXPORT : creates

    APP_SETTINGS {
        string id
        bool autoCaptureEnabled
        bool soundFeedbackEnabled
        bool hapticFeedbackEnabled
        bool showPitaScore
        bool showPitaCamWatermark
        bool invertHorizontalGuidance
        bool invertVerticalGuidance
        string defaultTargetCountMode
        int manualTargetCount
        datetime updatedAt
    }

    PURCHASE_STATE {
        string id
        bool adsRemoved
        string productId
        datetime purchasedAt
        datetime lastVerifiedAt
    }

    REVIEW_PROMPT_STATE {
        string id
        int successfulCaptureCount
        int activeUsageDayCount
        datetime lastPromptRequestedAt
        datetime firstUseDate
        datetime lastUseDate
    }

    CAPTURE_SESSION {
        string id
        datetime startedAt
        datetime endedAt
        string cameraType
        string targetCountMode
        int expectedFaceCount
        int maxDetectedFaceCount
        bool autoCaptureEnabled
    }

    FRAME_ANALYSIS {
        string id
        string sessionId
        datetime timestamp
        int detectedFaceCount
        int expectedFaceCount
        int pitaScore
        float groupCenterX
        float groupCenterY
        float medianFaceHeight
        float brightness
        float angularVelocityMagnitude
        string directionCue
    }

    CAPTURE_RESULT {
        string id
        string sessionId
        datetime capturedAt
        int pitaScore
        int detectedFaceCount
        int expectedFaceCount
        bool capturedByAuto
        string localImageIdentifier
        bool savedToPhotoLibrary
    }

    SHARE_EXPORT {
        string id
        string captureResultId
        datetime exportedAt
        string templateType
        bool includedWatermark
        bool includedPitaScore
    }
```

## Acceptance Criteria

### AC-001 Camera Permission

- Given the user has not granted camera permission, when the app launches, then the permission request screen is shown.
- Given the user denies camera permission, when returning to the app, then the app shows an `Open Settings` button.
- Given the user grants camera permission, when the app opens, then the camera screen appears.

### AC-002 Ultra-Wide Camera

- Given the device has a back ultra-wide camera, when the camera starts, then the selected camera device type is `.builtInUltraWideCamera`.
- Given the device does not have a back ultra-wide camera, when the camera starts, then the app uses the back wide camera and shows the fallback notice.

### AC-003 Face Detection

- Given a frame with three visible faces, when Vision returns three face rectangles, then the frame analysis object stores `detectedFaceCount = 3`.
- Given no faces are visible, when frame analysis runs, then Pita Score is below `30` and no crash occurs.

### AC-004 Pita Score

- Given expected count is `4` and detected count is `2`, then Face Count Score is `12.5`.
- Given all faces are inside safe area and group center is near `(0.50, 0.48)`, then Edge Safety Score and Position Score are above `18`.
- Given any face touches `x < 0.06`, then Edge Safety Score is not greater than `5`.
- Given no faces are detected, then total Pita Score is below `30`.

### AC-005 Direction Cue

- Given a detected face violates the left safe boundary, then direction cue is `right`.
- Given a detected face violates the right safe boundary, then direction cue is `left`.
- Given a detected face violates the top safe boundary, then direction cue is `down`.
- Given a detected face violates the bottom safe boundary, then direction cue is `up`.
- Given Pita Score is `92` and detected count satisfies expected count, then direction cue is `hold`.

### AC-006 Sound Feedback

- Given score is `0`, then score tone frequency is `220 Hz`.
- Given score is `100`, then score tone frequency is `880 Hz`.
- Given cue is `up`, then the app plays `440 Hz` followed by `660 Hz`.
- Given sound feedback is disabled, then no score tone and no direction cue sound plays.

### AC-007 Haptic Feedback

- Given cue is `right`, then the app emits three short sharp taps.
- Given cue is `left`, then the app emits two long soft pulses.
- Given cue is `hold`, then the app emits one confirmation tap.
- Given haptic feedback is disabled, then no haptic pattern is triggered.

### AC-008 Auto Capture

- Given Pita Score remains at or above `90` for `0.8` seconds and direction cue is `hold`, then the app captures a photo automatically.
- Given Pita Score drops below `88` during the stable duration, then auto capture timer resets.
- Given auto capture has already occurred and preview is visible, then another auto capture does not occur until user taps `Retake`.

### AC-009 Manual Capture

- Given Pita Score is below `50`, when the user taps manual capture, then the app captures a photo.
- Given Vision fails, when the user taps manual capture, then the app captures a photo.

### AC-010 Result Preview

- Given a photo is captured, then result preview shows the image.
- Given `Show Pita Score` is enabled, then the preview shows numeric score.
- Given `Show Pita Score` is disabled, then the preview does not show numeric score.
- Given `Show PitaCam Watermark` is enabled, then the preview shows `PitaCam`.
- Given `Show PitaCam Watermark` is disabled, then the preview does not show watermark.

### AC-011 Share

- Given the user taps Share, then the native iOS share sheet opens.
- Given watermark is enabled, then exported share image contains exactly `PitaCam`.
- Given score display is disabled, then exported share image does not contain Pita Score.
- Given score display is enabled and Score Card template is selected, then exported image contains `Pita Score: {score}`.

### AC-012 Save

- Given the user taps Save and photo library permission is granted, then the processed image is saved.
- Given saving succeeds, then the app shows `Saved`.
- Given saving fails, then the app shows `Could not save photo`.

### AC-013 Ads

- Given the user has not purchased Remove Ads, then ads may appear on result preview and settings screen.
- Given the user is on camera screen, then no ad appears over the live camera preview.
- Given the user has purchased Remove Ads, then no ads appear anywhere.
- Given ad loading fails, then user flow continues without blocking.

### AC-014 Paid Plan

- Given the user opens Settings, then `Remove Ads` row is visible.
- Given the user does not open Settings, then no paid plan prompt is shown.
- Given purchase succeeds, then ads are hidden.
- Given purchase succeeds, then no additional feature becomes available because all features are already available.
- Given purchase succeeds, then watermark setting remains unchanged.

### AC-015 Review Prompt

- Given user has fewer than three successful captures, then review prompt is not requested.
- Given user has three successful captures on at least two different days, when user saves or shares, then review prompt may be requested.
- Given review prompt was requested within the last 30 days, then review prompt is not requested.
- Given user declines review, then no feature is blocked.

### AC-016 Privacy

- Given the app runs face detection, then images and face rectangles remain on device.
- Given user does not tap Save or Share, then captured preview image is not uploaded anywhere.
- Given the app launches, then it does not request microphone or location permission.
