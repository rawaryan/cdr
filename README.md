# AirShare — Native iOS Local Wi-Fi File & Data Sharing

AirDroid-style native iOS app (Swift + SwiftUI) that runs a private HTTP server over your local Wi-Fi network so you can transfer files, browse & download iPhone Photos/Videos, and sync Clipboard/Links with your PC browser — no USB cable or internet required.

## Features
- **Local Wi-Fi Web Dashboard**: Open `http://<iPhone-IP>:8080` in any PC browser.
- **Two-Way File Transfer**: Drag & drop files from PC to iPhone with live upload progress, or download/delete files from iPhone.
- **iPhone Photo Library Access**: Browse your iPhone photos & videos from your PC browser and download full-resolution originals.
- **Clipboard & Text Drop**: Sync clipboard text and send quick links/notes between iPhone and PC.
- **Files App Integration**: `UIFileSharingEnabled` is enabled so shared files also appear in the built-in iOS **Files** app.
- **QR Code & Keep-Awake**: Scan/copy the Wi-Fi URL easily and keep the screen awake during large transfers.

---

## Build Unsigned `.ipa` on Codemagic.io

1. Push this `native-ios` folder to a GitHub/GitLab/Bitbucket repository.
2. Log in to [Codemagic.io](https://codemagic.io) and add your repository.
3. Codemagic will automatically detect `codemagic.yaml` (`ios-sideload-ipa` workflow).
4. Click **Start new build** — no Apple Developer certificates or provisioning profiles are required!
5. When the build finishes, download **`AirShare.ipa`** from the **Artifacts** section.

---

## Sideload onto iPhone

### Option A: Sideloadly (Windows / macOS)
1. Download and open **Sideloadly**.
2. Connect your iPhone via USB (or Wi-Fi sync).
3. Drag and drop `AirShare.ipa` into Sideloadly, enter your Apple ID, and click **Start**.
4. On your iPhone: go to **Settings → General → VPN & Device Management**, tap your Apple ID, and tap **Trust**.

### Option B: AltStore / SideStore
1. Send `AirShare.ipa` to your iPhone.
2. Open it in **AltStore** or **SideStore** to sign and install.

---

## How to Use
1. Connect your iPhone and PC to the **same Wi-Fi network**.
2. Open **AirShare** on your iPhone and allow **Local Network** permission when prompted.
3. Type the shown URL (e.g. `http://192.168.1.45:8080`) into your PC browser.
4. Transfer files, download photos/videos, or sync clipboard & links!
