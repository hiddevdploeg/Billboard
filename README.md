# Billboard

Show another indie developer’s app at a natural break in your SwiftUI app. Billboard picks an eligible listing on the device, uses its App Store icon for color, and draws the ad with native views. There’s no impression counter, click redirect, revenue share or account to set up.

[Submit an app](https://billboard-modum.vercel.app) · [Try the sample](Example/BillboardSample.xcodeproj) · [Integration prompt](Documentation/Integration.md) · [Migrate from 1.x](#moving-from-1x)

## Installation

**Billboard 2 preview** requires Swift 6.2 and Apple OS 26.0 or later. The latest 1.x release uses the [original feed](https://billboard-source.vercel.app/ads.json). Its lineup stays fixed.

1. Choose **File → Add Package Dependencies** in Xcode and enter `https://github.com/hiddevdploeg/Billboard.git`.
2. For the preview, select **Branch** and enter `codex/billboard-2`. Pin the reviewed revision for reproducible builds.
3. Add the **Billboard** product to your main app target and `import Billboard`.

To try it without changing your project, open [BillboardSample.xcodeproj](Example/BillboardSample.xcodeproj). Run **BillboardSample** and select a design. The sample uses the live Helm listing, so it needs network access. You can also pass `--style=pop` as a launch argument.

```swift
import Billboard
import SwiftUI

struct ExampleView: View {
    @State private var showAd = false

    var body: some View {
        Button("Show an example ad") { showAd = true }
            .showBillboard(when: $showAd)
    }
}
```

Your app decides when an ad is appropriate. Skip subscribers and sensitive flows. The modifier clears the binding after dismissal, when loading fails or when no ad qualifies. Set it to `false` to cancel a request. No credentials, custom images or App Tracking Transparency prompt are required by Billboard.

## Designs

[Compare all six designs](Documentation/Images/designs.jpg) or open [the local gallery](Documentation/Gallery.html) after cloning.

The six iPhone captures below use the same Helm listing. Apple’s simulator displays **Developer Preview** inside the native StoreKit overlay. Each example includes the optional host paywall button. The smaller images are native SwiftUI banners in persistent mode.

| Aurora | Blueprint | Ticket |
| :---: | :---: | :---: |
| ![Aurora with flowing light, centered rounded title and Helm icon](Documentation/Images/aurora.jpg) | ![Blueprint with fine drafting lines and monospaced category](Documentation/Images/blueprint.jpg) | ![Ticket with a perforated card and condensed type](Documentation/Images/ticket.jpg) |
| ![Aurora banner](Documentation/Images/aurora-banner.png) | ![Blueprint banner](Documentation/Images/blueprint-banner.png) | ![Ticket banner](Documentation/Images/ticket-banner.png) |

| Folio | Pop | Velocity |
| :---: | :---: | :---: |
| ![Folio with engraved lines and an italic serif title](Documentation/Images/folio.jpg) | ![Pop with a halftone burst and wide black lettering](Documentation/Images/pop.jpg) | ![Velocity with angled light trails and compressed capitals](Documentation/Images/velocity.jpg) |
| ![Folio banner](Documentation/Images/folio-banner.png) | ![Pop banner](Documentation/Images/pop-banner.png) | ![Velocity banner](Documentation/Images/velocity-banner.png) |

`.automatic` uses the advertised app’s primary category. For example, Music gets Aurora, Developer Tools gets Blueprint, Travel gets Ticket, Books gets Folio, Games gets Pop and Sports gets Velocity. Unknown categories use Aurora. Set `style` to override the choice for either format.

## Choose eligible apps

```swift
let ads = BillboardConfiguration(
    advertDuration: 15,
    excludedIDs: ["1596487035"],          // Replace with your App Store ID.
    categories: [.developerTools, .music],
    style: .automatic,
    maximumAgeRating: .fourPlus,
    allowsMotion: true
)
```

Exclude numeric App Store IDs as strings. Omit `categories` to allow all categories. An empty array allows none. Exclusions always win. The default maximum age rating is **4+**. Choose a limit appropriate for your app and audience. A rating filter alone cannot make third-party advertising appropriate for a children’s app.

### Full screen and optional paywall

```swift
// Attach one modifier to a stable view in your app.
.showBillboard(when: $showAd, configuration: ads)

// Supply your existing upgrade view to show Remove Ads.
.showBillboard(when: $showAd, configuration: ads) {
    MyUpgradeView()
}
```

The trailing closure owns the purchase experience. Without it the button disappears. Stop requesting ads and clear `showAd` when the user upgrades. On supported platforms the native App Store overlay gets out of the way for the paywall or the ad information sheet.

**Countdown.** The default duration is 15 seconds. In Debug, tap the timer to reveal Close early. In Release, Close appears after the countdown. Set `advertDuration: 0` for immediate Close. Durations are bounded to 0–60 seconds. `allowHaptics: false` disables the iOS dismissal-ready feedback. The information and report actions are available during the countdown.

Review [App Review Guideline 2.5.18](https://developer.apple.com/app-store/review/guidelines/#software-requirements) for each placement. Apple requires accessible, visible dismissal controls for interrupting ads. A delayed Close can create review risk. Use immediate Close for placements that need it.

### Inline

```swift
BillboardBanner(configuration: ads)
```

For an existing placement that fetches its own ad, use `try await BillboardViewModel.fetchRandomAd(configuration: ads)` and pass the **same configuration** to the view.

```swift
if let bannerAd {
    BillboardBannerView(
        advert: bannerAd,
        config: ads,
        hideDismissButtonAndTimer: true
    )
}
```

Use persistent mode only for nonblocking inline content. Dismissible banners use the same countdown as full-screen ads. `BillboardView(advert:config:)` is available when your host already presents its own sheet. `fetchAllAds()` returns the validated catalog for inspection. Use `fetchRandomAd` for filtered placements.

## Platform and accessibility behavior

| Target from version 26 | Experience |
| --- | --- |
| iPhone, iPad, Mac Catalyst and visionOS | Full-screen cover and SwiftUI’s [native StoreKit overlay](https://developer.apple.com/documentation/swiftui/view/appstoreoverlay%28ispresented%3Aconfiguration%3A%29). Tap a banner for the same presenter. |
| macOS | Resizable sheet and direct App Store link. Enable outgoing network connections in a sandboxed host. |
| tvOS | Full-screen presentation with a QR action for the store or report form. `url.qrCodeView` remains available. |
| watchOS | Compiles with the shared package. Ad requests return empty without making network requests. |

Keep advertising out of widgets, extensions, App Clips, notifications and watch apps. The package checks the main bundle and fails closed in detected extensions and App Clips. Only link it to eligible targets.

The small **AD** capsule opens an explanation and **Report this ad**. Text scales with Dynamic Type and scrolls when needed. VoiceOver labels identify the countdown, close action, advertised app and disclosure. Decorative motion settles within 4.5 seconds. Reduce Motion or `allowsMotion: false` shows a still background and a numeric countdown. Inline backgrounds stay still.

## Privacy and submission

[Search for your app or paste its App Store link](https://billboard-modum.vercel.app). Confirm you have permission to promote it. The site suggests the first complete sentence of the listing. You can edit or clear it. No account, custom artwork or reciprocal advertising is required. The optional email is for manual review and is deleted when a decision is made.

An optional [App Store Connect campaign link](https://developer.apple.com/help/app-store-connect-analytics/acquisition/campaign-links/) must match the selected app. Only Apple’s `pt` and `ct` values travel with the listing. These tokens are public, so keep personal data out of them. Apple handles attribution and reporting thresholds.

- Every host requests the same [versioned catalog](https://billboard-modum.vercel.app/api/v2/ads.json). Selection and filters stay on the device. Changes normally reach fresh requests within a minute.
- Apple serves icons and StoreKit content. If the listing was verified in a different storefront, the package checks availability and the local rating with Apple. A failed check skips that placement.
- Billboard’s HTTP client uses ephemeral sessions, no cookie or credential storage, no redirects and bounded responses. The package shares concurrent catalog requests and retains a small, in-memory icon cache. No advertising identifier, analytics SDK, persistent user profile or click proxy is involved.
- Network providers still process ordinary requests, including IP addresses. Review the [privacy notice](https://billboard-modum.vercel.app/privacy) and your own app’s disclosures before shipping.

## Moving from 1.x

Keep the 1.x dependency for older OS targets or the original fixed lineup. New approvals affect the website and 2.x catalog only.

The existing `.showBillboard(when:configuration:)` modifier, trailing paywall, `advertDuration`, `excludedIDs`, `fetchRandomAd(excludedIDs:)` and persistent banner calls remain available. Replace any old model construction, direct media rendering, countdown view or stateful view model usage with the selection API and SwiftUI views above. `BillboardAd.id` is now the numeric App Store ID string. `appStoreLink` is a validated nonoptional URL. Categories use `AdCategory` values.

A custom `adsJSONURL` must be a trusted HTTPS endpoint returning the [v2 format](Documentation/Integration.md#custom-catalogs). The old image-based JSON has a different schema.

## Verification

Run `swift test`, `swift test -c release` and `Scripts/build-sample.sh`. Tests are offline by default. Set `BILLBOARD_LIVE=1` to check the public catalog and Helm artwork on macOS. See [the integration checklist](Documentation/Integration.md) for device testing.

[MIT license](LICENSE) · App names and icons belong to their respective owners.
