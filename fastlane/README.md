fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## iOS

### ios screenshots

```sh
[bundle exec] fastlane ios screenshots
```

Capture App Store screenshots on every device in the Snapfile, then on Apple Watch

Limit to some devices with devices:"iPhone Duo,Apple Watch Series 12 (46mm)"

### ios watch_face

```sh
[bundle exec] fastlane ios watch_face
```

Save a picture of the watch face showing the complications

First run `fastlane screenshots`, then add birdo's complications to the face in the watch simulator.

Uses the default watch; choose another with device:"Apple Watch Ultra 4 (49mm)"

### ios upload_screenshots

```sh
[bundle exec] fastlane ios upload_screenshots
```

Upload fastlane/screenshots to the version being prepared in App Store Connect

### ios metadata

```sh
[bundle exec] fastlane ios metadata
```

Upload listing text, review notes, categories, and age rating (no build, no submission)

### ios beta

```sh
[bundle exec] fastlane ios beta
```

Build and upload to TestFlight for internal testers, without submitting for review

`fastlane submit` can send the same build to App Review later.

### ios release

```sh
[bundle exec] fastlane ios release
```

Build, upload, attach metadata and screenshots, and submit for review

Run `fastlane screenshots` first. Approval leaves the app pending manual release.

### ios submit

```sh
[bundle exec] fastlane ios submit
```

Submit the latest processed build for review without rebuilding

Use after `release` uploaded a build but submission failed

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
