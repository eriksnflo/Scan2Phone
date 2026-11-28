# Code128 Scanner – iPhone 7 / iOS 15.8.5

SwiftUI + AVFoundation app for scanning Code 128 and sending the payload to a Windows PC over local Wi-Fi. Windows types the barcode into the currently focused field and optionally presses Enter (controlled by the app toggle).

## Important status
This package contains iOS 15-compatible source code and a Windows receiver. It is not a precompiled IPA. A GitHub Actions workflow is included to build an unsigned IPA on a hosted macOS runner. Importantly, the Xcode project file must exist for that workflow; create it using the steps below, or open a fresh Xcode iOS App project on a Mac/cloud Mac and add the supplied Swift files.

## Windows receiver
1. Install Python 3.
2. Run `py receiver.py` from the `WindowsReceiver` folder.
3. Allow Python through Windows Defender Firewall on private networks only.
4. Run `ipconfig`; note the PC's IPv4 address.
5. Keep the receiver running.

## iOS project
Create an iOS App project in Xcode:
- Product name: Code128Scanner
- Interface: SwiftUI
- Language: Swift
- Deployment target: iOS 15.0
- Bundle identifier: de.aerix.code128scanner

Replace the generated app Swift file with `Code128ScannerApp.swift`, add `ContentView.swift`, and set the target's Info settings to include:
- Privacy - Camera Usage Description: "Die Kamera scannt Code-128-Barcodes."
- Privacy - Local Network Usage Description: "Die App sendet gescannte Barcodes an deinen Windows-PC im lokalen Netzwerk."

The provided Info.plist contains these values and local-network HTTP ATS allowances.

## Build with GitHub Actions
The workflow file is included as a starting point, but requires an Xcode project (`Code128Scanner.xcodeproj`) in the repository. Once the project is committed to GitHub, run Actions → Build iOS IPA → Run workflow. Download the artifact. The resulting unsigned IPA can then be installed with TrollStore.

## Use
1. Start the Windows receiver.
2. Put the PC's IPv4 address in the app.
3. Focus a text field on Windows.
4. Scan a Code 128 barcode.
5. The value is typed and Enter is sent.

Security: the receiver accepts requests from devices on the local network and simulates keyboard input. Use only on a trusted private network; do not expose port 8765 to the internet.
