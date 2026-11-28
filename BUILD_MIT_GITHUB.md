# iOS-App (ab iOS 15) ohne Mac bauen und installieren

## 1. In GitHub bauen
1. Kostenloses Konto auf github.com anlegen, neues (privates) Repository erstellen.
2. Den kompletten Inhalt dieses Ordners hochladen, **inklusive** `.github/workflows/build-ios.yml`,
   `project.yml` und `iOS/` (am einfachsten mit GitHub Desktop oder `git push`).
   Beim Upload im Browser: Fehlt der Ordner `.github`, die Datei über
   *Add file → Create new file* mit dem Namen `.github/workflows/build-ios.yml` anlegen.
3. Reiter **Actions** → Workflow „Build iOS (unsigned IPA)" läuft automatisch (ca. 5 Min.).
4. Nach dem Lauf unter **Artifacts** `Code128Scanner-ipa` herunterladen und entpacken → `Code128Scanner.ipa`.

## 2. Auf das iPhone bringen (von Windows aus)
Die IPA ist unsigniert und muss mit deiner Apple-ID signiert werden.
1. **Sideloadly** (sideloadly.io) installieren. Außerdem iTunes und iCloud von apple.com
   (nicht aus dem Microsoft Store) installieren.
2. iPhone per USB anschließen, Sideloadly öffnen, `.ipa` hineinziehen, Apple-ID eintragen, *Start*.
3. Auf dem iPhone (iOS 15): *Einstellungen → Allgemein → VPN & Geräteverwaltung* → deiner Apple-ID vertrauen.
   Einen Entwicklermodus gibt es erst ab iOS 16, du musst ihn nicht aktivieren.

Mit kostenloser Apple-ID läuft die App **7 Tage**, danach muss sie neu signiert werden.
Mit einem bezahlten Developer-Account (99 €/Jahr) hält sie ein Jahr.
