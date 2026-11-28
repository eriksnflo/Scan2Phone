# Code 128 Scanner: iPhone → Windows-PC

Das iPhone scannt Code-128-Barcodes und schickt den Inhalt per WLAN an den PC.
Dort wird der Code ins gerade aktive Fenster getippt (wie ein Tastatur-Scanner).

## 1. Windows-PC
1. Python installieren, dann: `pip install pynput`
2. `python receiver.py` (optional `--token GEHEIM`, `--no-enter`)
3. Beim ersten Start die Windows-Firewall-Abfrage für **private Netzwerke** erlauben.
4. Die angezeigte IP-Adresse merken.

## 2. iPhone-App (Xcode, Mac nötig)
1. Xcode → *File → New → Project → iOS App* (Interface: SwiftUI, Name: Code128Scanner), iOS 16+.
2. Die automatisch erzeugten `*App.swift` und `ContentView.swift` löschen und die vier Dateien aus `iOS/` hinzufügen.
3. In den Target-Einstellungen unter *Info* folgende Schlüssel ergänzen:
   - `Privacy - Camera Usage Description` = „Zum Scannen von Barcodes“
   - `Privacy - Local Network Usage Description` = „Zum Senden der Codes an den PC“
   - `App Transport Security Settings` → `Allow Local Networking` = YES
     (falls HTTP zur IP trotzdem blockiert wird: `Allow Arbitrary Loads` = YES)
4. Auf ein echtes iPhone installieren (der Simulator hat keine Kamera).
5. In der App IP, Port (8765) und ggf. Token eintragen. PC und iPhone müssen im selben WLAN sein.
