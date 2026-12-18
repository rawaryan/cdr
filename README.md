# AirTransfer — Native iOS Local Wi-Fi File & Data Sharing

AirDroid-style native iOS app (Swift + SwiftUI) that runs a private HTTP server over your local Wi-Fi network so you can transfer files, browse iPhone Photo Albums & download full-resolution Photos/Videos, and sync Clipboard/Links with your PC browser — no USB cable or internet required.

## Features
- **Manual Start Control**: Server stays OFF by default until you tap **Start**.
- **Custom Port, Username/Password & Crypto Token**: Configure custom port, HTTP Basic Auth, and optional Crypto Token links (`?token=...`) with or without password in **Settings**.
- **Clean Download URLs**: Direct `/files/<filename>` and `/photo/<id>/<filename>` URLs so both Chrome and IDM download with exact iPhone filenames and extensions.
- **iPhone Photo Albums & Categories**: Browse all iPhone albums (Recents, Favorites, Screenshots, Selfies, Custom Albums) and filter by Photos/Videos.
- **Instant Live Sync**: Real-time SSE updates between iPhone and PC browser, plus streaming uploads/downloads.
- **Files App Integration**: Shared copies are stored in `On My iPhone → AirTransfer` with one-tap **Clean All** (never deletes your original iPhone Photos).

---

## Build Unsigned `.ipa` on Codemagic.io

1. Push this `native-ios` folder to a GitHub/GitLab/Bitbucket repository.
2. Log in to [Codemagic.io](https://codemagic.io) and add your repository.
3. Codemagic will automatically detect `codemagic.yaml` (`ios-sideload-ipa` workflow).
4. Click **Start new build** — no Apple Developer certificates or provisioning profiles are required.
5. When the build finishes, download **`AirTransfer.ipa`** from the **Artifacts** section.

---

## Sideload onto iPhone

### Option A: Sideloadly (Windows / macOS)
1. Download and open **Sideloadly**.
2. Connect your iPhone via USB (or Wi-Fi sync).
3. Drag and drop `AirTransfer.ipa` into Sideloadly, enter your Apple ID, and click **Start**.
4. On your iPhone: go to **Settings → General → VPN & Device Management**, tap your Apple ID, and tap **Trust**.

### Option B: AltStore / SideStore
1. Send `AirTransfer.ipa` to your iPhone.
2. Open it in **AltStore** or **SideStore** to sign and install.
