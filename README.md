# Actimo360 SDK for iOS

Shows the Actimo360 Help Center inside your app. It is the iOS version of the
[Android SDK](https://github.com/Actimo360/Actimo360-Kotlin-SDK).

## Requirements

- iOS 15 or newer to build. The Help Center opens on iOS 16.4 or newer; older versions show a message.
- Swift 6 (Xcode 16 or newer).

## Install

In Xcode, choose **File > Add Package Dependencies** and enter
`https://github.com/Actimo360/Actimo360-Swift-SDK`. Or in `Package.swift`:

```swift
.package(url: "https://github.com/Actimo360/Actimo360-Swift-SDK", from: "1.0.0")
```

### Add these to your app's Info.plist

When the customer adds a file, iOS also offers the camera. **The app crashes if these keys are missing.**

```xml
<key>NSCameraUsageDescription</key>
<string>To send photos and videos to support.</string>
<key>NSMicrophoneUsageDescription</key>
<string>To record videos for support.</string>
```

## Use

```swift
import Actimo360

let helpCenter = try Actimo360(websiteUrl: "https://shop.com")
    .helpCenter(tenantSlug: "my-company", portalId: "...", treeId: "...")
    .user(User(email: "alex@example.com"))
    .token { await auth.accessToken() }
    .onRefreshToken { try await auth.refresh() }

helpCenter.mount(container).render()
```

Use it on the main thread. `websiteUrl` must be in the portal's list of allowed websites.

Keep a reference to `helpCenter` while you want to change it. Call `destroy()` when you are done with it for good.
A token function that captures the object holding `helpCenter` should capture it weakly (`[weak self]`).

### SwiftUI

```swift
struct HelpCenterView: UIViewRepresentable {
    let helpCenter: HelpCenter

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        helpCenter.mount(view).render()
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {}
}
```

### Settings

| Call | What it does |
| --- | --- |
| `user(_:)` | The customer. `nil` means logged out |
| `addCategoryTags`, `removeCategoryTags` | Tags for new tickets |
| `addFilterTags`, `removeFilterTags` | Tags that filter the topics |
| `formInitializers(_:)` | Fills in ticket fields in advance |
| `token`, `refreshToken` | A text, or a function called each time the page loads |
| `onRefreshToken` | Called when the token stops working |
| `mount`, `render`, `unmount`, `destroy` | Show and remove it |
| `addListener`, `removeListener` | `onReady()` and `onError(_:)` |

The errors are `loadFailed`, `webViewOutdated` and `pageCrashed`.

### Debugging

`Actimo360(websiteUrl:environment:debug:)` with `environment: .dev` connects to the test server. `debug: true` writes
each step to the system log under `Actimo360`, and lets Safari's Develop menu inspect the page.

## Differences from the Android SDK

| Android | iOS |
| --- | --- |
| `Actimo360(...)` and `helpCenter(...)` throw on a bad value | The same, so call them with `try` |
| `Map<String, Any?>` for `metadata` and `formInitializers` | `[String: JSONValue]`. Literals work; wrap variables, as in `.string(plan)` |
| Listeners are kept alive | Listeners are held weakly |
| A website that the portal does not allow calls `onError` | The screen stays blank, and `onError` is not called |
| An old WebView has an **Update** button | An old iOS has a message only |
| Closes by itself when the activity is destroyed | Goes away with the container. Nothing to call |
| The SDK opens the file picker | iOS opens it, with the camera (see above) |
| `debug` lets every WebView be inspected | Only the Help Center's |

## Test

`swift test` runs the tests that need no iOS. All tests run on a simulator:

```sh
xcodebuild test -scheme Actimo360 -destination "platform=iOS Simulator,name=<a simulator>"
```
