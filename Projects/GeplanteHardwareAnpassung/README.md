# Geplante Hardware-Anpassung

Tool zur Unterstützung bei der Planung und Durchführung von Hardware-Anpassungen (RAM/CPU) für Cloudserver.

## Übersicht

Dieses Projekt dient der Standardisierung des Workflows für geplante Hardware-Änderungen über Windows Scheduled Tasks. Es enthält ein Hilfsskript, das alle notwendigen Informationen abfragt und eine massgeschneiderte Anleitung für die manuelle Einpflege erzeugt.

## Verzeichnisstruktur

- `Hilfsscript.ps1`: Das interaktive Hauptskript zur Generierung der Anleitung.
- `Docs/`: Dokumentation und Vorlagen.
- `Logs/`: Fehlerprotokolle und Verläufe.
- `Tools/`: Hilfswerkzeuge und XML-Snippets.
- `out/`: Der Standard-Ausgabeordner für generierte Anleitungen (Markdown).

## Verwendung

1. Starten Sie das `Hilfsscript.ps1` in einer PowerShell-Konsole.
2. Beantworten Sie die Fragen zum Ticket, Kunden und den gewünschten Hardware-Werten.
3. Die generierte Markdown-Datei im Ordner `out/` führt Sie Schritt für Schritt durch die Konfiguration auf dem Hyper-V Host (**PROD-HV0301**).

## Sicherheitshinweise

- Das Skript greift nicht schreibend auf Live-Systeme zu.
- Passwörter für die Aktivierung der Tasks müssen händisch aus dem Passwort-Manager (**sa_automation**) bezogen werden.

---
Autor: Antigravity / SHU  
Datum: 22.12.2025
