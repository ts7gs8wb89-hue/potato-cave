# Potato Cave — native iOS implementation

The repository now contains the first native SwiftUI app and WidgetKit extension source. The existing web/PWA version remains available and unchanged.

## What is implemented

- SwiftUI companion app with Bulba's hunger, mood and curiosity.
- Care actions: pet, feed and explore.
- Discovery counter and Bulba's age in days.
- Shared App Group storage used by the app and widget.
- Offline-time simulation: needs gradually change while the app is closed.
- Small and medium home-screen widget layouts.
- Shared native vector artwork for Bulba in the app and widget.
- A shared Xcode scheme and macOS GitHub Actions build workflow for compile verification.
- Widget timeline refresh request after care actions.

## Create the Xcode targets

On a Mac with Xcode, create an iOS App project named **PotatoCave**, using SwiftUI and Swift. Set the deployment target to **iOS 17.0 or later**.

Add these files to the app target:
- `PotatoCave/PotatoCaveApp.swift`
- `PotatoCave/ContentView.swift`
- `PotatoCave/BulbaSharedStore.swift`

Set the app target's Code Signing Entitlements build setting to:
`PotatoCave/PotatoCave.entitlements`

Then add a Widget Extension named **PotatoCaveWidget** (configuration intent: No). Add:
- `PotatoCaveWidget/BulbaWidget.swift`
- `PotatoCave/BulbaSharedStore.swift`

Set the widget target's Code Signing Entitlements build setting to:
`PotatoCaveWidget/PotatoCaveWidget.entitlements`

The shared store file must be included in BOTH targets.

## App Group and signing

Both targets must use the same Apple Developer Team. In Signing & Capabilities, enable **App Groups** for BOTH targets and select/create:

`group.com.potatocave.shared`

This identifier is already used by the source and entitlements. The App Group must also be registered for the selected App ID in the Apple Developer account; otherwise shared storage will not work on a signed device build.

## URL scheme

The widget uses the deep link `potatocave://home`. Add a URL Type to the app target with URL Schemes set to `potatocave` so tapping the widget opens the app.

## Supabase cloud save

The native app now includes email/password authentication and a per-user Bulba save using the existing Supabase project.

Before using cloud sync, open the Supabase Dashboard for project `yzkwhhzbtbkmataqlxsv`, go to **SQL Editor**, and run the complete script from `supabase/bulba-schema.sql`. This creates `public.bulba_pets` with row-level security so each authenticated account can access only its own pet.

The iOS client uses the project's publishable key (safe for client-side use) and stores the user's access/refresh tokens in the iOS Keychain. It restores the cloud save after sign-in and uploads changes after care actions. The widget reads the same App Group local snapshot, so it updates when the app syncs and refreshes its timeline.

New account creation may require email confirmation depending on the Supabase Auth settings. If confirmation is enabled, confirm the email first and then sign in.

## Platform limitations

WidgetKit is not a live, continuously animated surface. iOS controls when timeline refreshes happen and may delay them to conserve power. The app explicitly requests widget reloads after user actions; the widget also asks for a refresh about every 20 minutes, but that is not a guaranteed schedule.

A starter Xcode project is now included at `ios/PotatoCave.xcodeproj`, with an iOS app target and an embedded WidgetKit extension target. The project includes explicit Info.plists, the `potatocave://` URL scheme, shared App Group entitlements, and a WidgetKit extension entry point. The project has not been built with Apple's iOS SDK in this environment, so an Xcode build and signing check are still required. Selecting the Apple Developer Team, registering the App Group, building and installing the signed app requires Xcode on macOS and the user's Apple account.

## Next milestones

1. Generate and validate the Xcode project with app + widget targets.
2. Connect the existing PWA state to the native shared model or migrate the web UI into the companion app.
3. Add richer character art, widget variants and care interactions.
