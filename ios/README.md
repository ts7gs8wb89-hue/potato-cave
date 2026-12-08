# Potato Cave — iOS / WidgetKit scaffold

This folder contains the first native SwiftUI + WidgetKit implementation. The existing web/PWA version remains unchanged.

## Xcode target setup

Create an iOS App project named **PotatoCave** (SwiftUI, Swift) and add these files to the app target:

- `PotatoCave/PotatoCaveApp.swift`
- `PotatoCave/ContentView.swift`
- `PotatoCave/BulbaSharedStore.swift`

Add a Widget Extension named **PotatoCaveWidget** (include configuration intent: No), then add:

- `PotatoCaveWidget/BulbaWidget.swift`
- `PotatoCave/BulbaSharedStore.swift`

The shared store file must belong to BOTH targets.

## App Group (required for live shared data)

In Signing & Capabilities, enable **App Groups** for BOTH targets and create/select:

`group.com.potatocave.shared`

This must match `BulbaSharedStore.appGroup`. Set the same Team for the app and extension.

## Important platform note

WidgetKit controls refresh timing. The widget is not a continuously animated pet and iOS may delay timeline refreshes. The app writes the latest snapshot to the shared App Group container and asks WidgetKit to reload its timeline.

The current native scaffold is a first working slice: the app can feed/pet Bulba and the widget can display the shared state. It is not yet a signed/installable Xcode project; Apple signing and target creation still require Xcode and an Apple development team.

## Next native milestones

1. Add the Xcode project and shared App Group entitlements.
2. Port the full needs decay / offline-time simulation into the shared model.
3. Add richer widget layouts and deep links back into the app.
