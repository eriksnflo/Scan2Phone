# Code128 Scanner

iOS 15+ SwiftUI-App zum Scannen von Code-128-Barcodes und Senden an einen Windows-PC im selben Netzwerk.

## GitHub-Build
GitHub Actions öffnen → **Build iOS IPA** → **Run workflow**. Das Ergebnis liegt im Artefakt `Code128Scanner-IPA`.

Die IPA ist unsigniert. Mit Sideloadly muss sie mit einer gültigen Apple-ID signiert werden.

## Windows-Empfänger
1. Python 3 auf Windows installieren.
2. `WindowsReceiver/receiver.py` starten: `py receiver.py`
3. Windows-Firewall für Python bzw. TCP-Port 8765 im privaten Netzwerk erlauben.
4. IP-Adresse des PCs in der iPhone-App eintragen.
5. Cursor in das gewünschte Windows-Eingabefeld setzen und scannen.

Der Empfänger tippt den Barcode in das aktuell fokussierte Fenster. Nur im vertrauenswürdigen privaten LAN verwenden.
