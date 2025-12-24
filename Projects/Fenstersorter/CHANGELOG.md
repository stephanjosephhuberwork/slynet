# Fenstersorter - Changelog

Alle wichtigen Änderungen am Projekt werden hier dokumentiert.

---

---

## [3.4.0] - 2025-12-11

### ✨ Optimiert & Repariert
- **Startverzögerung**: Reduziert von 60s auf **10s** für schnelleren Systemstart.
- **App-Launcher**: Deutlich verbesserte Erkennung von Programmpfaden mit Leerzeichen (z.B. "Program Files"), wodurch Tools wie **ksnip** nun zuverlässig starten.
- **Stabilität**: Umfassende Bereinigung von Skripten (Entfernung von Emojis zur Vermeidung von Encoding/Parser-Fehlern).
- **Bugfixes**: 
  - Absturz (`$entries is null`) in `StartMyDay.ps1` behoben.
  - Modul-Fehler (`Export-ModuleMember`) in `FancyZones-Helper.ps1` behoben.

## [3.0.0 - 3.3.0] - 2025-12-10 (Rückwirkend)
### Zusammenfassung der Major Features
- **Smart Wait**: Intelligentes Warten auf App-Bereitschaft statt statischer Pausen.
- **Machine Learning**: Automatische Optimierung basierend auf Erfolgsraten.
- **FancyZones Support**: Temporäre Deaktivierung während Positionierung.
- **Metriken**: Tracking-System für Ladezeiten und Erfolgsquoten.

## [2.0.0] - 2025-12-04

### ✨ Neu hinzugefügt

- **Export-WindowInventory-Simple.ps1**: Robuste Alternative zum Original-Export
  - Nutzt `Get-Process` statt `EnumWindows` (keine Typfehler mehr)
  - Zuverlässige Fenster-Erfassung
  - Farbige Konsolen-Ausgabe für bessere Übersicht
  
- **Update-StartupConfig.ps1**: Automatische Config-Generierung
  - Überträgt erfasste Fenster in produktive Config
  - Intelligente Filterung von System-Apps
  - Automatisches Prozess-zu-Befehl Mapping
  
- **Setup-Autostart.ps1**: Windows Task Scheduler Integration
  - Automatischer Start beim Windows-Login
  - Deinstallations-Option
  - Ausführliche Logging-Informationen
  
- **DOCUMENTATION.md**: Umfassende technische Dokumentation
  - Vollständige Workflow-Beschreibung
  - Troubleshooting-Guide
  - Technische Details zu allen Komponenten
  
- **QUICKREF.md**: Quick Reference Card
  - Alle wichtigen Befehle auf einen Blick
  - Häufigste Aufgaben
  - Kompakte Problemlösungen

### 🔧 Geändert

- **README.md**: Komplett überarbeitet
  - Moderne Struktur mit Emojis
  - Schritt-für-Schritt Anleitungen
  - Quick Start Guide
  - Erweiterte Usage-Beispiele
  
- **StartMyDay.ps1**: Keine Änderungen (funktioniert weiterhin perfekt)

### 🐛 Behoben

- Export-WindowInventory.ps1 Typfehler umgangen durch Simple-Version
- Antigravity wird nun korrekt von Auto-Start ausgeschlossen
- System-Apps (TextInputHost, SystemSettings, etc.) werden gefiltert
- **AuftragCHSQL**: Start-Problem behoben durch Verwendung des vollständigen Pfades (`C:\Program Files (x86)\...`)
- Fehlende Prozess-Mappings für M365Copilot und AuftragCHSQL ergänzt

### 📋 Konfiguration

- **Produktive Config erstellt**: 8 Apps, 8 Fenster-Positionen für "office"
- **Apps**: AuftragCHSQL, M365Copilot, Teams, Edge, Notepad++, Outlook, PRTG, RDM
- **Monitor-Setup**: 4 Monitore (DISPLAY1-4) mit individuellen Positionen

---

## [1.0.0] - 2025-11-06

### ✨ Initial Release

- **StartMyDay.ps1**: Hauptskript mit App-Launcher und Fenster-Positionierung
- **Export-WindowInventory.ps1**: Erfassung aktueller Fenster
- **Promote-FromInventory.ps1**: Config-Update Helper
- **EnvDetection.psm1**: Umgebungserkennung via Monitor-Count
- **windowconfig.json**: Konfigurations-Struktur
- Grundlegende README Dokumentation

### Features

- Umgebungserkennung (4 = office, 2 = home, 1 = mobile)
- Automatischer App-Start
- Fenster-Positionierung mit Win32 API
- Retry-Mechanismus für robuste Fenster-Suche
- Monitor-Fallback bei ungültigen Positionen

---

## Versions-Schema

Format: `[MAJOR.MINOR.PATCH]`

- **MAJOR**: Große, inkompatible Änderungen
- **MINOR**: Neue Features, abwärtskompatibel
- **PATCH**: Bugfixes, kleine Verbesserungen

---

## Geplante Features (Roadmap)

### v2.1.0 (Geplant)
- [ ] Multi-Profile Support (verschiedene Arbeitsmodi)
- [ ] Zeitbasierte Trigger (Vormittag/Nachmittag Configs)
- [ ] Health-Check vor Start (Apps verfügbar?)
- [ ] Erweiterte Logging-Optionen

### v2.2.0 (Geplant)
- [ ] GUI für einfache Konfiguration
- [ ] Tray-Icon für Quick-Access
- [ ] Fenster-Gruppen (z.B. "Entwicklung", "Kommunikation")

### v3.0.0 (Idee)
- [ ] Cloud-Sync (OneDrive-Integration)
- [ ] App-Abhängigkeiten (Startreihenfolge)
- [ ] Virtual Desktop Support
- [ ] Custom Scripting per App

---

**Notizen**: 
- Export-WindowInventory.ps1 bleibt im Repo für Referenz, wird aber nicht mehr empfohlen
- Promote-FromInventory.ps1 durch Update-StartupConfig.ps1 ersetzt (gleiche Funktion, einfacher)
