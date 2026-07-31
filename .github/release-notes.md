## Install

1. Download the `.zip` below and unzip it.
2. Move `AudioFlip.app` to `/Applications` — launch-at-login only works reliably from a stable location.
3. The app is **ad-hoc signed and not notarized**, so macOS quarantines apps downloaded from the internet. Clear the flag, then open it:

   ```sh
   xattr -dr com.apple.quarantine /Applications/AudioFlip.app
   open /Applications/AudioFlip.app
   ```

   Or: right-click the app → **Open**, then **Open** again in the warning dialog.

Requires macOS 13 (Ventura) or later on Apple Silicon.
