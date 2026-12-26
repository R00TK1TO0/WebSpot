# WebSpot

Experimental iPhone browser for Spotify Web Player. Uses WebKit in desktop mode with a switchable list of third-party ad domains. No analytics, bundled credentials or custom login form. Website data stays in the system WebKit store until cleared. Spotify and its providers receive normal web requests.

The browser does not implement Brave Shields. First-party or in-stream ads can still play. Login, protected playback and background audio depend on the site and iOS. This project is independent of Spotify.

## Build

Open Actions → iOS → Run workflow, or push to main. Download the WebSpot artifact from a successful run and unzip it. WebSpot.ipa is unsigned and needs signing before installation. No signing keys are required for the build. On a Mac with Xcode selected, run `bash build.sh`.

## Check on device

Use the menu to switch filtering, reload, or clear website data. Test login, playback, screen lock and relaunch. If the site fails, disable filtering to distinguish a blocked resource from WebKit compatibility issues.
