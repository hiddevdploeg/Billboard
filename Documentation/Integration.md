# Integrate Billboard 2

## Prompt for a coding agent

```text
Add the Billboard Swift package from https://github.com/hiddevdploeg/Billboard.git.
Use the main branch and record the resolved revision. Inspect the existing
Xcode targets, minimum OS versions, subscription model and presentation flow
before editing.

Only integrate into an eligible main app on Apple OS 26+. Leave older deployment
targets, watch apps, extensions, widgets and App Clips alone. Use the app’s real
numeric App Store ID in excludedIDs when available. Never substitute its bundle ID.
Keep the 4+ limit unless the owner has set another appropriate rating. Apply both
category and exclusion filters via one BillboardConfiguration.

For a full screen placement, bind .showBillboard(when:configuration:) to a
Boolean on a stable parent. Trigger it once at a natural break for eligible free
users. Pass the app’s existing SwiftUI paywall as the trailing closure to add
Remove Ads. Omit the closure if there is no paywall. Keep purchases, restores
and ad frequency in the host. Observe verified access changes. When a purchase
or restore grants ad-free access, clear the presentation binding and skip future
ads, including banners. Cancelling the paywall must never unlock access. Keep
the default 15-second timer unless the placement calls for immediate dismissal.
The tap-to-skip shortcut is Debug-only.

For inline placements use BillboardBanner(configuration:). If a host fetches
its own ad, use fetchRandomAd(configuration:) and pass that same configuration
to BillboardBannerView. Keep the trailing countdown and close control enabled.
All styles use the same inline layout. On failure or no match, continue without
empty space. Keep category names out of both ad formats.

Keep the default style (.automatic) to match each app’s category. For a fixed
design, use the requested style in the shared configuration, for example
BillboardConfiguration(style: .nocturne). Keep category filters independent
from the style choice. Preserve accessibility, the AD disclosure, reporting and
native StoreKit. Never add Supabase credentials, tracking events or image
assets to the host.

Build the affected schemes and test a free user, a subscriber, dismissal,
upgrade, cancellation, empty catalog, combined filters and offline mode.
Report exactly what was tested and anything that needs a real device.
```

## Connect Remove Ads to your paywall

Use the app’s existing purchase screen in place of `PaywallView()`. Billboard presents it when the user taps **Remove Ads** on a full-screen ad.

```swift
.showBillboard(when: $showAd, configuration: ads) {
    PaywallView()
}
.onChange(of: isAdFree) { _, adFree in
    if adFree { showAd = false }
}
```

Keep the modifier attached to a stable view. Request an ad only after the app confirms the user is on the free tier. Observe the same verified access state after a purchase, restore or relaunch. If someone closes the paywall without purchasing, leave the ad in place. See the [complete SwiftUI example](../README.md#connect-your-paywall).

## Verify the integration

1. Open [the sample project](../Example/BillboardSample.xcodeproj) on an iPhone simulator. Select **Automatic by category**. Helm should use Blueprint and Tripsy should use Ticket. Select **Nocturne** and switch between those apps. Both banners and both full-screen ads should now use Nocturne. Check that neither format includes a category label. For a direct preview, pass `--style=airtime` and `--app-id=6755610665` as separate launch arguments.
2. Tap **Restart banner** and switch styles during the countdown. Only the background and foreground contrast should change. Verify that the ring becomes **×** in the same spot, the badge opens the report sheet, the listing opens the store and **×** removes the banner. Try the largest accessibility text sizes.
3. Turn off **Offer Remove Ads**. Present again and check that only the countdown appears in the toolbar. Turn it on and verify that the upgrade sheet hides StoreKit and returns without restarting the ad. In the host app, verify that a successful purchase or restore closes the ad and keeps both formats hidden after relaunch.
4. Check that the full-screen timer has a plain background and the progress ring matches the count. In Debug, tap the timer to reveal the glass Close button. In Release, tapping should have no effect until the configured interval ends. Check `advertDuration: 0` independently. When the host clears the binding no later network completion should present an ad.
5. Set `categories: []`, exclude every test ID, and disable networking in separate runs. Each request should clear with no blocking surface. Invalid catalog entries are skipped individually. A missing icon uses the fallback palette.
6. Test VoiceOver and keyboard focus, accessibility text sizes, Reduce Motion, Increase Contrast and a compact landscape layout. Check that **AD** opens the information sheet and that the report form preselects the correct listing. You can inspect the form without sending a report.
7. Verify a real listing and StoreKit’s download flow on a physical device. The simulator uses a Developer Preview overlay. Check a different storefront and confirm the app rating is appropriate. Test tvOS with the remote and a phone for QR links.
8. Confirm through your network inspector that no host preferences, identifiers, email, impression or click events are transmitted by the package. Requests for icons and storefront checks go to Apple. A report opens the Billboard site with the advertised ID. Only the user submits the report.

## Custom catalogs

Use the hosted feed unless your app already operates a trusted catalog. Never accept a catalog URL from an untrusted source. Supply a credential-free HTTPS URL without redirects. Keep the JSON below 2 MB and at most 5,000 entries. The decoder ignores invalid entries and keeps one valid entry per ID.

| Key | Meaning |
| --- | --- |
| `version` | Top-level integer `2` |
| `ads` | Array of listing objects |
| `appStoreID` | Numeric string, 1–15 digits, no leading zero |
| `name`, `description` | Plain text, at most 128 and 250 characters respectively. Description may be empty. |
| `title` | Optional headline, up to 128 characters. Full-screen ads fall back to the app name. Banners use the description or app name when a distinct headline is unavailable. |
| `genreID` | Positive integer from Apple’s primary genre |
| `minimumAge` | Numeric age from Apple’s rating, including legacy 12+ and 17+ |
| `icon` | HTTPS Apple artwork URL on a `.mzstatic.com` subdomain under `/image/` |
| `storefront` | Two lowercase country letters |
| `macOnly` | Boolean. Set to `true` for Apple’s `mac-software` listings. Only macOS and Mac Catalyst will present them, using a direct Mac App Store link. Omit or use `false` for regular listings, including universal purchases. |
| `campaign` | Omit, use `null`, or include validated Apple `pt` and `ct` strings |

See a [live example](https://billboard-modum.vercel.app/api/v2/ads.json). Custom catalog operators are responsible for their listing permissions, review and takedowns. Billboard’s built-in report form only recognizes its own approved listings. For a separate catalog, provide a working report path for those listings before shipping.
