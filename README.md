# Billboard

Show another indie developer’s app at a natural break in your SwiftUI app. Billboard picks an eligible listing on the device, uses its App Store icon for color, and draws the ad with native views. There’s no impression counter, click redirect, revenue share or account to set up.

[Submit an app](https://billboard.modumhq.com/#feature) · [Preview ad styles](https://billboard.modumhq.com/#styles) · [Try the sample](Example/BillboardSample.xcodeproj) · [Integration prompt](Documentation/Integration.md) · [Migrate from 1.x](#moving-from-1x)

## Installation

**Billboard 2** requires Swift 6.2 and Apple OS 26.0 or later. The latest 1.x release uses the [original feed](https://billboard-source.vercel.app/ads.json). Its lineup stays fixed.

1. Choose **File → Add Package Dependencies** in Xcode and enter `https://github.com/hiddevdploeg/Billboard.git`.
2. Set **Dependency Rule** to **Branch** and enter `main`.
3. Add the **Billboard** product to your main app target and `import Billboard`.

### Connect your paywall

Pass your SwiftUI paywall to `.showBillboard`. When someone taps **Remove Ads**, Billboard presents that view in a sheet. Replace `PaywallView()` with your existing purchase screen. Omit the trailing closure to hide **Remove Ads**.

```swift
import SwiftUI
import Billboard

struct SponsorView: View {
    let isAdFree: Bool
    @State private var showAd = false

    var body: some View {
        Button("Show an ad") { showAd = true }
            .disabled(isAdFree)
            .showBillboard(when: $showAd) {
                PaywallView()
            }
            .onChange(of: isAdFree) { _, adFree in
                if adFree { showAd = false }
            }
    }
}
```

Use `SponsorView(isAdFree: purchases.isAdFree)` with the verified access state your app observes. The button is for testing. In your app, keep the modifier on a stable parent and set `showAd = true` at a natural break only after you know the user is eligible for ads.

- **Purchase or restore** — Your app verifies the purchase and updates `isAdFree`. The change handler closes the ad or cancels a pending request. Check the same state before showing future ads or adding an inline banner.
- **Cancel** — Closing the paywall leaves the ad in place. Keep access unchanged until a purchase or restore succeeds.

Billboard resets `showAd` on dismissal, load failure or no matching ad. Your app owns purchases, restores and ad frequency. Billboard needs no credentials, custom images or App Tracking Transparency prompt.

### Try the sample

Open [BillboardSample.xcodeproj](Example/BillboardSample.xcodeproj) and run **BillboardSample**. Choose a live app and a style, then enable **Offer Remove Ads**. Tap **Show full screen** and **Remove Ads** to open the sample paywall. It makes no purchases. Tap **Restart banner** to try the inline countdown again. For a direct full-screen preview, pass `--style=airtime` and `--app-id=6755610665` as separate launch arguments. Add `--inline` to stay on the banner. The sample needs network access.

## Designs

Full-screen ads follow the 1.x layout. The app artwork appears above the **AD** badge, headline and description, or beside the copy on wider screens. Categories guide selection and styling and stay off the ad.

**Automatic by default.** Omit `style` or use `.automatic` to match each app’s primary App Store category. To keep one design, pass it in `BillboardConfiguration`. A fixed style changes the appearance of every eligible app. Your filters still decide which apps can appear. Changing the style alone keeps the current listing and its countdown.

```swift
let byCategory = BillboardConfiguration()             // Default
let fixed = BillboardConfiguration(style: .nocturne)  // Every category

// Reuse the same configuration across placements.
BillboardBanner(configuration: fixed)
Button("Show example") { showAd = true }
    .showBillboard(when: $showAd, configuration: fixed)
```

[Compare all eight designs](Documentation/Images/designs.jpg) or open [the gallery](Documentation/Gallery.html) after cloning. Each example pairs an iPhone 17 preview with a SwiftUI banner during its countdown. The examples use fixed styles to show eight different apps. The simulator shows **Developer Preview** in Apple’s native StoreKit overlay.

| Airtime | Nocturne | Pop | Folio |
| :---: | :---: | :---: | :---: |
| ![Gigs in Airtime with a cream background, bold title and orange italic subtitle](Documentation/Images/airtime-iphone.webp) | ![Coffee Book in Nocturne with ivory serif lettering and a fine gold frame](Documentation/Images/nocturne-iphone.webp) | ![Pocket Rocket in Pop with pastel bubbles, a tilted icon and wide type](Documentation/Images/pop-iphone.webp) | ![Söka in Folio with engraved curves and an italic serif title](Documentation/Images/folio-iphone.webp) |
| ![Gigs in an Airtime banner](Documentation/Images/airtime-banner.png) | ![Coffee Book in a Nocturne banner](Documentation/Images/nocturne-banner.png) | ![Pocket Rocket in a Pop banner](Documentation/Images/pop-banner.png) | ![Söka in a Folio banner](Documentation/Images/folio-banner.png) |

| Aurora | Blueprint | Ticket | Velocity |
| :---: | :---: | :---: | :---: |
| ![Dark Noise in Aurora with waves of light behind the icon and a rounded title](Documentation/Images/aurora-iphone.webp) | ![Helm in Blueprint with drafting lines behind the icon and a centered headline](Documentation/Images/blueprint-iphone.webp) | ![Tripsy in Ticket with a perforated card and condensed type](Documentation/Images/ticket-iphone.webp) | ![Workout Stats in Velocity with angled light trails and compressed capitals](Documentation/Images/velocity-iphone.webp) |
| ![Dark Noise in an Aurora banner](Documentation/Images/aurora-banner.png) | ![Helm in a Blueprint banner](Documentation/Images/blueprint-banner.png) | ![Tripsy in a Ticket banner](Documentation/Images/ticket-banner.png) | ![Workout Stats in a Velocity banner](Documentation/Images/velocity-banner.png) |

### Automatic styles by category

| Style | App Store categories |
| --- | --- |
| `.airtime` | Education, Shopping, Social Networking |
| `.nocturne` | Lifestyle, Photo & Video |
| `.pop` | Entertainment, Games, Stickers |
| `.folio` | Books, Magazines & Newspapers, News |
| `.aurora` | Music, Weather and unknown categories |
| `.blueprint` | Business, Developer Tools, Finance, Graphics & Design, Medical, Productivity, Reference, Utilities |
| `.ticket` | Food & Drink, Navigation, Travel |
| `.velocity` | Health & Fitness, Sports |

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
    PaywallView()
}
```

See [Connect your paywall](#connect-your-paywall) for a complete example. On supported platforms Billboard hides the native StoreKit overlay while the paywall or ad information sheet is open.

**Countdown.** The default duration is 15 seconds. On iPhone, a plain progress ring becomes a native glass Close button when time runs out. In Debug, tap the timer to reveal Close early. In Release, Close appears after the countdown. Set `advertDuration: 0` for immediate Close. Durations are bounded to 0–60 seconds. `allowHaptics: false` disables the iOS dismissal-ready feedback. The information and report actions are available during the countdown.

Review [App Review Guideline 2.5.18](https://developer.apple.com/app-store/review/guidelines/#software-requirements) for each placement. Apple requires accessible, visible dismissal controls for interrupting ads. A delayed Close can create review risk. Use immediate Close for placements that need it.

### Inline

Every style keeps the same compact layout. The app icon sits beside the **AD** badge, a short headline and the app name. The background changes with the style, and the lettering switches between light and dark for contrast. Tap the app to open its store listing or **AD** to view details and report it.

The trailing countdown becomes **×** in place after 15 seconds by default. Changing styles keeps the current timer running.

| Counting down | Ready to close |
| :---: | :---: |
| ![NowPlaying with 11 seconds left on the inline timer](Documentation/Images/nowplaying-countdown.png) | ![The same NowPlaying banner with a close button in place of the timer](Documentation/Images/nowplaying-close.png) |

```swift
BillboardBanner(configuration: ads)
```

For an existing placement that fetches its own ad, use `try await BillboardViewModel.fetchRandomAd(configuration: ads)` and pass the **same configuration** to the view.

```swift
if let bannerAd {
    BillboardBannerView(advert: bannerAd, config: ads)
}
```

For a persistent, nonblocking inline placement, pass `hideDismissButtonAndTimer: true` to `BillboardBannerView`. This hides both the timer and the close button. `BillboardView(advert:config:)` is available when your host already presents its own sheet. `fetchAllAds()` returns the validated catalog for inspection. Use `config.allows(ad)` for local platform, age, category and ID checks, or `fetchRandomAd` to include storefront verification.

## Platform and accessibility behavior

| Target from version 26 | Experience |
| --- | --- |
| iPhone, iPad, Mac Catalyst and visionOS | Full-screen cover and SwiftUI’s [native StoreKit overlay](https://developer.apple.com/documentation/swiftui/view/appstoreoverlay%28ispresented%3Aconfiguration%3A%29). Tap a banner for the same presenter. |
| macOS | Resizable sheet and direct App Store link. Enable outgoing network connections in a sandboxed host. |
| tvOS | Full-screen presentation with a QR action for the store or report form. `url.qrCodeView` remains available. |
| watchOS | Compiles with the shared package. Ad requests return empty without making network requests. |

Mac-only listings are eligible on macOS and Mac Catalyst. Both formats use a direct Mac App Store link for these apps. Other platforms skip them before random selection.

Keep advertising out of widgets, extensions, App Clips, notifications and watch apps. The package checks the main bundle and fails closed in detected extensions and App Clips. Only link it to eligible targets.

A raised hand marks the privacy note at the bottom of full-screen ads. Tap the **AD** badge to see how Billboard picked the app or to report it.

Text scales with Dynamic Type and scrolls when needed. VoiceOver labels identify the countdown, close action, advertised app and disclosure. Decorative motion settles within 4.5 seconds. Reduce Motion or `allowsMotion: false` shows a still background and a numeric countdown. Inline backgrounds stay still.

## Privacy and submission

[Search for your app or paste its App Store link](https://billboard.modumhq.com/#feature). Confirm you have permission to promote it. The site suggests the first complete sentence of the listing. You can edit or clear it. No account, custom artwork or reciprocal advertising is required. The optional email is for manual review and is deleted when a decision is made.

An optional [App Store Connect campaign link](https://developer.apple.com/help/app-store-connect-analytics/acquisition/campaign-links/) must match the selected app. Only Apple’s `pt` and `ct` values travel with the listing. These tokens are public, so keep personal data out of them. Apple handles attribution and reporting thresholds.

- Every host requests the same [versioned catalog](https://billboard-modum.vercel.app/api/v2/ads.json). Selection and filters stay on the device. Changes normally reach fresh requests within a minute.
- Apple serves icons and StoreKit content. If the listing was verified in a different storefront, the package checks availability and the local rating with Apple. A failed check skips that placement.
- Billboard’s HTTP client uses ephemeral sessions, no cookie or credential storage, no redirects and bounded responses. The package shares concurrent catalog requests and retains a small, in-memory icon cache. No advertising identifier, analytics SDK, persistent user profile or click proxy is involved.
- Network providers still process ordinary requests, including IP addresses. Review the [privacy notice](https://billboard.modumhq.com/privacy) and your own app’s disclosures before shipping.

## Moving from 1.x

Keep the 1.x dependency for older OS targets or the original fixed lineup. New approvals affect the website and 2.x catalog only.

The existing `.showBillboard(when:configuration:)` modifier, trailing paywall, `advertDuration`, `excludedIDs`, `fetchRandomAd(excludedIDs:)` and persistent banner calls remain available. Replace any old model construction, direct media rendering, countdown view or stateful view model usage with the selection API and SwiftUI views above. `BillboardAd.id` is now the numeric App Store ID string. `appStoreLink` is a validated nonoptional URL. Categories use `AdCategory` values.

A custom `adsJSONURL` must be a trusted HTTPS endpoint returning the [v2 format](Documentation/Integration.md#custom-catalogs). The old image-based JSON has a different schema.

## Verification

Run `swift test`, `swift test -c release` and `Scripts/build-sample.sh`. Tests are offline by default. Set `BILLBOARD_LIVE=1` to check the public catalog and Helm artwork on macOS. See [the integration checklist](Documentation/Integration.md) for device testing.

[MIT license](LICENSE) · App names and icons belong to their respective owners. [iPhone artwork](https://developer.apple.com/design/resources/#product-bezels) © Apple Inc. The MIT license excludes this artwork. Use it only in Apple platform mockups and do not extract it from the previews.
