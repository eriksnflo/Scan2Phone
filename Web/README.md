# Code 128 Scanner (Web-App, ohne Mac)

## Windows-PC
1. Python installieren, dann: `pip install pynput cryptography`
2. In diesem Ordner: `python server.py` (optional `--token GEHEIM`, `--no-enter`)
3. Windows-Firewall-Abfrage für **private Netzwerke** erlauben.
4. Die ausgegebene Adresse `https://<IP>:8443/` merken.

## iPhone
1. Safari öffnen, Adresse eingeben. Es kommt eine Zertifikatswarnung (selbst signiertes
   Zertifikat): „Details einblenden" → „Diese Website besuchen".
2. Kamerazugriff erlauben.
3. Optional: Teilen-Symbol → „Zum Home-Bildschirm", damit es wie eine App startet.
4. Cursor am PC in das Zielfeld setzen, Barcode scannen. Der Code wird dort eingetippt.

PC und iPhone müssen im selben WLAN sein. Das iPhone braucht Internet, weil die
Scan-Bibliothek (ZXing) von jsDelivr geladen wird.
