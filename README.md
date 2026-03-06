# SportLink App

SportLink is an iOS app built with SwiftUI to help people discover, create, and join local sports activities.

## Features

- Account onboarding and authentication flow
- Discover activities on a map or in a list
- Create and host activities
- Join, bookmark, and manage activity bookings
- Notifications and in-app messaging
- Profile, settings, and personal sports preferences

## Tech Stack

- Swift 5
- SwiftUI
- Xcode project (`SportLink.xcodeproj`)
- Firebase (Core/Auth/Firestore/Storage/Notifications)
- iOS deployment target: 18.x

## Project Structure

- `SportLink/App`: app entrypoint and top-level navigation
- `SportLink/Authentication`: sign-in/sign-up and onboarding
- `SportLink/Navigation`: tab sections (Home, Discover, Create, Bookings, Profile)
- `SportLink/Core`: models and services
- `SportLink/Shared`: reusable UI components and shared view models
- `SportLink/Resources`: assets, localization, and app configuration files
- `functions/`: Firebase Functions workspace

## Getting Started

### Prerequisites

- macOS with Xcode installed
- Apple Developer account (for device signing)
- A Firebase project configured for iOS

### Setup

1. Clone the repository.
2. Open `SportLink.xcodeproj` in Xcode.
3. Restore local configuration files in:
   - `SportLink/Resources/Configuration/GoogleService-Info.plist`
   - `SportLink/Resources/Configuration/Info.plist`
4. Update signing/team settings in Xcode if needed.
5. Resolve Swift packages in Xcode (`File > Packages > Resolve Package Versions`).
6. Build and run the `SportLink` scheme.

## Secrets and Configuration

- Do not commit secrets or production identifiers.
- Keep `GoogleService-Info.plist` and sensitive `Info.plist` values local unless you intentionally use a shared non-secret configuration.
- If secrets were ever exposed, rotate them immediately.

## Testing

From Xcode, run the shared `SportLink` scheme test plan (`SportLink.xctestplan`) or run from CLI:

```bash
xcodebuild test -scheme SportLink -testPlan SportLink -destination 'platform=iOS Simulator,name=iPhone 16'
```

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE).

## Security

If you suspect sensitive values were committed at any point, treat them as compromised and rotate/revoke them, even if history was rewritten.
