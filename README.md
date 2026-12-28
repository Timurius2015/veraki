# VeraKI — Verlässliche Multi-KI für iPhone, Android (ab Android 7.0) & Web

**VeraKI** bündelt **Lovable AI**, **ChatGPT**, **Claude** und **DeepSeek** in einer gemeinsamen Anwendung für **iPhone (iOS)**, **Android (Mindestanforderung: Android 7.0 / API 24)** und **Computer (Web)**.

## Wie VeraKI funktioniert

1. **Pflicht-Anmeldung vor dem Start:** Egal ob auf dem iPhone, Android-Gerät oder im Browser — jeder Nutzer muss sich zuerst anmelden oder registrieren, damit alle Chats und Antworten sicher im Konto gespeichert und geräteübergreifend synchronisiert bleiben. Unterstützte Methoden:
   - **Google** (OAuth / ID-Token)
   - **Facebook** (OAuth / Access-Token)
   - **E-Mail & Passwort** (mit `scrypt`-Passwort-Hashing & Sitzungs-Tokens)
   - **Telefonnummer** (6-stelliger SMS-Bestätigungscode / OTP)
2. **Parallele KI-Abfrage:** Sobald eine Nachricht gesendet wird, arbeiten alle aktiven KI-Modelle (standardmäßig alle vier: **Lovable AI**, **ChatGPT**, **Claude**, **DeepSeek**) gleichzeitig im Backend (`Promise.allSettled`).
3. **Auswahl der zuverlässigsten Antwort:** Alle eingetroffenen Antworten werden anhand von Übereinstimmung (Konsens), Klarheit, Vollständigkeit und Fehlerdichte bewertet.
4. **Automatische Rechtschreib- & Grammatikprüfung:** Bevor der Nutzer die Antwort erhält, prüft VeraKI den Entwurf auf Rechtschreibung, Grammatik, Groß-/Kleinschreibung, Wortwiederholungen und Zeichensetzung (built-in Deutsch-Regelwerk + optional **LanguageTool**), korrigiert gefundene Fehler automatisch und protokolliert jede Korrektur im **Prüfprotokoll**.
5. **Volle Transparenz:** Über die Badges direkt über jeder Antwort kann der Nutzer jederzeit den vollständigen **Modellvergleich** (alle 4 Antworten + Scores + Antwortzeiten) und das **Prüfprotokoll** (vorher → nachher) öffnen.

> **Hinweis zu den KI-Modellen:** In der Beschreibung waren vier Anbieter genannt (*Lovable AI, ChatGPT, Claude, DeepSeek*). Alle vier sind parallel integriert und können in den Einstellungen einzeln aktiviert oder deaktiviert werden.

---

## Projektstruktur

```text
veraki/
├── backend/                  # Node.js + TypeScript API Server (SQLite, Auth, Multi-KI, Korrektur)
│   ├── .env.example          # Vorlage für API-Keys, OAuth und SMS (Twilio)
│   └── src/
│       ├── server.ts         # Express REST API & optionales Hosting der Web-App
│       ├── db.ts             # Persistente SQLite-Datenbank (node:sqlite)
│       ├── auth.ts           # Google, Facebook, E-Mail & Telefon-OTP Authentifizierung
│       ├── evaluator.ts      # Konsens-Bewertung & Auswahl der besten Antwort
│       ├── proofreader.ts    # Deutsche Rechtschreib-, Grammatik- & Zeichensetzungsprüfung
│       └── providers/        # Parallele Adapter (Lovable AI, ChatGPT, Claude, DeepSeek + Demo)
└── app/                      # Flutter App (eine Codebasis für iOS, Android 7+ & Web)
    ├── android/              # Natives Android-Projekt (`minSdk = 24` = Android 7.0 Nougat)
    ├── ios/                  # Natives iOS-Projekt (Xcode-bereit, Info.plist konfiguriert)
    ├── web/                  # Web-Oberfläche für Computer & Browser
    └── lib/                  # Screens, Theme, Markdown-Renderer, Prüfprotokoll & API-Client
```

---

## Schnellstart (Lokal)

### 1. Backend starten
```bash
cd veraki/backend
cp .env.example .env   # Optional: echte API-Keys, Google/Facebook OAuth & Twilio eintragen
npm install
npm run build
npm start
```
Ohne hinterlegte API-Schlüssel läuft VeraKI sofort im **klar gekennzeichneten Demo-Modus**, sodass Registrierung, Telefon-OTP (mit angezeigtem Demo-Code), paralleler Modellvergleich und die echte automatische Rechtschreibkorrektur direkt getestet werden können.

### 2. Web-App für Computer bauen & ausliefern
```bash
cd veraki/app
flutter pub get
flutter build web --release
```
Danach liefert der Backend-Server (`SERVE_WEB=true`) die komplette Web-App automatisch unter `http://localhost:3001` aus.

### 3. Android-App bauen (ab Android 7.0 / API 24)
```bash
cd veraki/app
flutter build apk --release --dart-define=API_BASE_URL=https://deine-domain.de
```
In `android/app/build.gradle.kts` ist `minSdk = 24` (Android 7.0 Nougat) fest eingestellt.

### 4. iPhone-App (iOS) bauen
Auf einem Mac mit Xcode:
```bash
cd veraki/app
flutter build ipa --release --dart-define=API_BASE_URL=https://deine-domain.de
```

---

## Live-Provider aktivieren (`.env`)

| Variable | Zweck |
| --- | --- |
| `OPENAI_API_KEY` | Live-Antworten von **ChatGPT** |
| `ANTHROPIC_API_KEY` | Live-Antworten von **Claude** |
| `DEEPSEEK_API_KEY` | Live-Antworten von **DeepSeek** |
| `LOVABLE_API_KEY` / `LOVABLE_API_URL` | Live-Antworten von **Lovable AI** |
| `LANGUAGETOOL_URL` | Erweiterte Grammatikprüfung (z. B. `https://api.languagetool.org/v2/check`) |
| `GOOGLE_CLIENT_ID` | Echte **Google**-Anmeldung (ID-Token Verifizierung) |
| `FACEBOOK_APP_ID` / `FACEBOOK_APP_SECRET` | Echte **Facebook**-Anmeldung |
| `TWILIO_ACCOUNT_SID` / `TWILIO_AUTH_TOKEN` / `TWILIO_FROM_NUMBER` | Echter SMS-Versand für **Telefonnummer-Login** |
