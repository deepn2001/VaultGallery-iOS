# Vault Gallery (iOS Sideload Edition)

A native SwiftUI photo gallery app that stays completely separate from Apple Photos, using your iPhone Air's built-in **PhotosPicker**, sandboxed **Documents** storage, and **Face ID** (`LocalAuthentication`).

## How to build & sideload from Windows (No Mac needed)

1. Create a new repository on GitHub and push all files from this folder to the `main` branch.
2. Open the **Actions** tab in your GitHub repo — the `Build Unsigned iOS IPA` workflow will automatically compile `VaultGallery-unsigned.ipa` on a free macOS runner.
3. Download `VaultGallery-unsigned-ipa` from the completed workflow run and unzip it on Windows.
4. Install **Sideloadly** (or **AltStore**) on Windows, connect your iPhone Air via USB-C, drag `VaultGallery-unsigned.ipa` in, and sign it with your free Apple ID.
5. On your iPhone Air, go to **Settings -> General -> VPN & Device Management** to trust your Apple ID, and enable **Developer Mode** under **Settings -> Privacy & Security** if prompted.

> Note: Apps signed with a free Apple ID expire after 7 days and can be refreshed in one click via Sideloadly or AltStore.
