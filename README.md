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

```bash
xcodebuild test -scheme SportLink -testPlan SportLink -destination 'platform=iOS Simulator,name=iPhone 16'
```

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE).
