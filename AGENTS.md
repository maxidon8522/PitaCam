# AGENTS.md

## Project Rules

- Treat `spec.md` as the only source of truth.
- Implement exactly the product described in `spec.md`.
- Do not add features not listed in `spec.md`.
- Do not remove features listed in `spec.md`.
- Prioritize working camera, scoring, sound, haptics, auto capture, share, settings, ads state, and purchase state.
- Keep all image and face processing on device.
- Use native iOS frameworks unless `spec.md` explicitly allows another dependency.
- Implement paid plan as Remove Ads only.
- Do not create any feature difference between free and paid users except ad visibility.
- Do not show upgrade prompts outside Settings.
- Do not implement voice guidance.
- Do not implement torch or flash guidance.
- Do not implement user accounts.
- Do not implement backend APIs.
- Do not implement subscriptions.
- Do not implement social feed.
- Do not implement direct social posting.
- Do not implement face identity recognition.

## Coding Rules

- Use Swift.
- Use SwiftUI for UI.
- Use AVFoundation for camera preview, frame analysis, and photo capture.
- Use Vision for face rectangle detection.
- Use Core Haptics for custom haptic feedback.
- Use Core Motion for stability calculation.
- Use StoreKit 2 for purchase and restore.
- Use an `AdProvider` protocol for ads.
- Use a mock ad provider when ad SDK configuration is missing.
- Keep camera logic out of SwiftUI views.
- Keep scoring logic in a pure Swift service with unit tests.
- Keep direction cue logic in a pure Swift service with unit tests.
- Keep sound feedback behind an `AudioFeedbackEngine` abstraction.
- Keep haptic feedback behind a `HapticFeedbackEngine` abstraction.
- Keep StoreKit logic behind a `PurchaseManager`.
- Keep settings in a single `AppSettingsStore`.
- Avoid global mutable state except for dependency containers.
- Avoid force unwraps.
- Avoid blocking the main thread.
- Do not run Vision requests on the main thread.
- Do not write frame-by-frame face data to persistent storage by default.
- Convert all Vision bounding boxes to normalized top-left coordinate space before scoring.
- Use clear names matching the spec:
  - `PitaScore`
  - `DirectionCue`
  - `CaptureSession`
  - `FrameAnalysis`
  - `CaptureResult`
  - `AppSettings`
  - `PurchaseState`
- Use constants for scoring thresholds.
- Put scoring constants in one file.
- Do not hard-code paid product price in UI.
- Display StoreKit localized price when available.
- Use `PitaCam` exactly for watermark text.
- Do not use `Shot with PitaCam`.

## Verification Rules

- Add unit tests for Pita Score.
- Add unit tests for direction cue calculation.
- Add unit tests for settings inversion.
- Add unit tests for paid state ad visibility.
- Add unit tests for review prompt eligibility.
- Add snapshot or UI tests for Settings screen if the project supports UI tests.
- Verify that camera screen contains no ad overlay.
- Verify that Settings contains the only paid plan entry point.
- Verify that all features are available when ads are not removed.
- Verify that all features are available when ads are removed.
- Verify that sound feedback stops when photo capture starts.
- Verify that auto capture triggers only once per preview cycle.
- Verify that manual capture works when no face is detected.
- Verify that watermark output is exactly `PitaCam`.
- Verify that disabling score display hides numeric score from camera, preview, and share output.
- Run build before marking work complete.
- Run unit tests before marking work complete.

## Permission Boundaries

### Always

- Read `spec.md` before implementing.
- Preserve the free-plan full-feature policy.
- Preserve the paid-plan Remove Ads only policy.
- Preserve the no-upsell-outside-settings policy.
- Preserve on-device image processing.
- Preserve no microphone permission.
- Preserve no location permission.
- Use fallback behavior for unavailable camera, unavailable Vision, unavailable haptics, unavailable ads, and unavailable StoreKit products.
- Write tests for pure business logic.
- Prefer deterministic pure functions for scoring and cue generation.

### Ask First

- Adding any third-party dependency.
- Changing the minimum iOS version.
- Changing the product ID.
- Changing the app name.
- Changing scoring weights.
- Changing auto capture threshold.
- Changing watermark behavior.
- Changing ad placement.
- Adding analytics.
- Adding crash reporting.
- Adding remote configuration.
- Adding any cloud service.
- Adding any social sharing SDK.
- Adding any paid feature.
- Adding any subscription.
- Changing target users.
- Changing privacy behavior.

### Never

- Never implement voice guidance.
- Never implement torch or flash guidance.
- Never upload images.
- Never upload face rectangles.
- Never create face identity profiles.
- Never request microphone permission.
- Never request location permission.
- Never add login.
- Never add account creation.
- Never add social feed.
- Never add subscription.
- Never show paywall during capture.
- Never show paywall after capture.
- Never show paid upgrade popups.
- Never lock Pita Score behind payment.
- Never lock auto capture behind payment.
- Never lock sound feedback behind payment.
- Never lock haptic feedback behind payment.
- Never lock sharing behind payment.
- Never remove watermark only for paid users.
- Never use watermark text other than `PitaCam`.
- Never block app usage when ads fail to load.
- Never block app usage when StoreKit products fail to load.

## Definition of Done

- The project builds successfully.
- The app launches to permission flow or camera flow.
- Back ultra-wide camera is selected when available.
- Back wide camera fallback works when ultra-wide is unavailable.
- Real-time face detection runs.
- Pita Score updates from live frames.
- Direction cue updates from live frames.
- Sound feedback works and can be disabled.
- Haptic feedback works and can be disabled.
- Auto capture works at the specified threshold and duration.
- Manual capture works regardless of score.
- Result preview works.
- Save works.
- Share sheet opens with generated image.
- Watermark setting works.
- Pita Score display setting works.
- Ads appear only in allowed screens for free users.
- Ads disappear for paid users.
- Remove Ads purchase entry exists only in Settings.
- Restore purchase exists in Settings.
- Review prompt eligibility logic is implemented.
- Unit tests pass.
- No out-of-scope feature is implemented.
- Privacy constraints are satisfied.
