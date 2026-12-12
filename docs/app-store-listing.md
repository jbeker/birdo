# App Store listing: birdo for iOS

The listing text lives in `fastlane/metadata/` and is uploaded by fastlane; edit it there. This page records where each item lives, the answers given to App Store Connect, and the reasons behind them.

## Publishing

| Command | What it does |
|---|---|
| `bundle exec fastlane screenshots` | Captures screenshots on every device in `fastlane/Snapfile` |
| `bundle exec fastlane metadata` | Uploads listing text, review notes, categories, and age rating; no build, no submission |
| `bundle exec fastlane release` | Builds the next build number, uploads it, waits for processing, attaches metadata and screenshots, and submits for review. Approval leaves the app pending manual release. |
| `bundle exec fastlane submit` | Submits the latest processed build without rebuilding; for when `release` uploaded a build but submission failed |

All three run in Terminal on the Mac with Xcode signed in; the App Store Connect API key comes from 1Password.

## Where each field lives

| Field | Limit | File |
|---|---|---|
| Name | 30 | `fastlane/metadata/en-US/name.txt` (birdo - See your bird friends) |
| Subtitle | 30 | `fastlane/metadata/en-US/subtitle.txt` |
| Promotional text | 170 | `fastlane/metadata/en-US/promotional_text.txt` |
| Description | 4,000 | `fastlane/metadata/en-US/description.txt` |
| Keywords | 100 | `fastlane/metadata/en-US/keywords.txt` |
| Support URL | | `fastlane/metadata/en-US/support_url.txt` (github.com/jbeker/picosphere_support) |
| Marketing URL | | `fastlane/metadata/en-US/marketing_url.txt` (picosphere.net/birdo) |
| Privacy policy URL | | `fastlane/metadata/en-US/privacy_url.txt` (picosphere.net/privacy.html, shared by all Picosphere apps) |
| Copyright | | `fastlane/metadata/copyright.txt` |
| Categories | | `fastlane/metadata/primary_category.txt` (Utilities), `secondary_category.txt` (Reference) |
| Review contact and notes | 4,000 | `fastlane/metadata/review_information/` |
| Age rating | | `fastlane/app_rating_config.json` |

Keywords leave out words already in the name and subtitle, which Apple indexes anyway. What's New is not shown for a first release, so there is no `release_notes.txt` yet.

## Answers given to App Store Connect

- **Age rating:** "None" or "No" to every question (4+). Species links open in Safari, so the app has no unrestricted web access.
- **Export compliance:** `ITSAppUsesNonExemptEncryption = NO` in the app's Info.plist. birdo uses only HTTPS through Apple's networking APIs, which is exempt.
- **Advertising identifier:** not used.
- **Third-party content:** yes, with rights. Species photos come from the user's BirdNET-Go server, which licenses them from providers such as Avicommons.
- **App Privacy:** "Data Not Collected". fastlane cannot set this with an API key, so it is answered by hand in App Store Connect › App Privacy and must be **published**, not just saved. It carries over to later versions.
- **Pricing:** Free, set by hand in App Store Connect › Pricing and Availability. Submission fails until a price is set.

## App Review access

Reviewers use a BirdNET-Go server that exists only for App Review. Its URL appears only in `fastlane/metadata/review_information/notes.txt`, which is kept out of git along with the review contact details, and never in the public listing or screenshots. Without a server, "Try a demo" on the first screen shows sample birds.

## Screenshots

`bundle exec fastlane screenshots` captures the iPhone 18 Pro Max (6.9"), the iPhone Duo, and the 13" iPad into `fastlane/screenshots/en-US/`, using the sample data and bundled photos that the in-app demo also uses (CC0 photos by Adam Jackson, via Avicommons). iPhone Duo screenshots become mandatory in April 2027.
