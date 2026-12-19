# Integrate Billboard 2

## Prompt for a coding agent

```text
Add the Billboard Swift package from https://github.com/hiddevdploeg/Billboard.git.
Use the 2.x API. During the preview use the codex/billboard-2 branch and record the
resolved revision. Inspect the existing Xcode targets, minimum OS versions,
subscription model and presentation flow before editing.

Only integrate into an eligible main app on Apple OS 26+. Leave older deployment
targets, watch apps, extensions, widgets and App Clips alone. Use the app’s real
numeric App Store ID in excludedIDs when available. Never substitute its bundle ID.
Keep the 4+ limit unless the owner has set another appropriate rating. Apply both
category and exclusion filters via one BillboardConfiguration.

For a full screen placement, bind .showBillboard(when:configuration:) to a
Boolean on a stable parent. Trigger it once at a natural break for eligible free
users. Use an existing paywall as the optional trailing closure. If none exists,
omit it. Keep purchases and ad frequency in the host. Stop presentation when
entitlement changes. Keep the default 15-second timer unless the placement calls
for immediate dismissal. The tap-to-skip shortcut is Debug-only.

For inline placements use BillboardBanner(configuration:). If a host fetches
its own ad, use fetchRandomAd(configuration:) and pass that same configuration
to BillboardBannerView. On failure or no match, continue without empty space.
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

## Verify the integration

1. Open [the sample project](../Example/BillboardSample.xcodeproj) on an iPhone simulator. Select **Automatic by category**. Helm should use Blueprint and Tripsy should use Ticket. Select **Nocturne** and switch between those apps. Both banners and both full-screen ads should now use Nocturne. For a direct preview, pass `--style=airtime` and `--app-id=6755610665` as separate launch arguments.
2. Turn off **Offer Remove Ads**. Present again and check that only the countdown appears in the toolbar. Turn it on and verify that the upgrade sheet hides StoreKit and returns without restarting the ad.
3. Check that the timer has a plain background and the progress ring matches the count. In Debug, tap the timer to reveal the glass Close button. In Release, tapping should have no effect until the configured interval ends. Check `advertDuration: 0` independently. When the host clears the binding no later network completion should present an ad.
4. Set `categories: []`, exclude every test ID, and disable networking in separate runs. Each request should clear with no blocking surface. Invalid catalog entries are skipped individually. A missing icon uses the fallback palette.
5. Test VoiceOver and keyboard focus, accessibility text sizes, Reduce Motion, Increase Contrast and a compact landscape layout. Check that **AD** opens the information sheet and that the report form preselects the correct listing. You can inspect the form without sending a report.
6. Verify a real listing and StoreKit’s download flow on a physical device. The simulator uses a Developer Preview overlay. Check a different storefront and confirm the app rating is appropriate. Test tvOS with the remote and a phone for QR links.
7. Confirm through your network inspector that no host preferences, identifiers, email, impression or click events are transmitted by the package. Requests for icons and storefront checks go to Apple. A report opens the Billboard site with the advertised ID. Only the user submits the report.

## Custom catalogs

Use the hosted feed unless your app already operates a trusted catalog. Never accept a catalog URL from an untrusted source. Supply a credential-free HTTPS URL without redirects. Keep the JSON below 2 MB and at most 5,000 entries. The decoder ignores invalid entries and keeps one valid entry per ID.

| Key | Meaning |
| --- | --- |
| `version` | Top-level integer `2` |
| `ads` | Array of listing objects |
| `appStoreID` | Numeric string, 1–15 digits, no leading zero |
| `name`, `description` | Plain text, at most 128 and 250 characters respectively. Description may be empty. |
| `genreID` | Positive integer from Apple’s primary genre |
| `minimumAge` | Numeric age from Apple’s rating, including legacy 12+ and 17+ |
| `icon` | HTTPS Apple artwork URL on a `.mzstatic.com` subdomain under `/image/` |
| `storefront` | Two lowercase country letters |
| `campaign` | Omit, use `null`, or include validated Apple `pt` and `ct` strings |

See a [live example](https://billboard-modum.vercel.app/api/v2/ads.json). Custom catalog operators are responsible for their listing permissions, review and takedowns. Billboard’s built-in report form only recognizes its own approved listings. For a separate catalog, provide a working report path for those listings before shipping.
