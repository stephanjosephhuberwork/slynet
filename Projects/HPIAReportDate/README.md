# HPIAReportDate

Dieses Script überwacht das Alter der HP Image Assistant (HPIA) Reports auf dem lokalen System und löst bei Bedarf ein neues Update/Analyse aus. Es synchronisiert zudem das Datum des letzten erfolgreichen Laufs mit einem NinjaOne-Benutzerdefinierten Feld.

## Funktionen
- **Report-Prüfung:** Sucht im definierten Pfad (`C:\_root\SLYNET\HPIA\Reports`) nach dem neuesten HTML-Report.
* **NinjaOne Synchronisation:** Vergleicht das lokale Datum mit einem Custom Field (`lastHpiaUpdate`).
- **Automatisches Update:** Wenn der letzte Report älter als 28 Tage ist (oder fehlt), wird HPIA gestartet.
- **Reporting:** Nach Abschluss wird das NinjaOne-Feld aktualisiert.

## Installation / Konfiguration
1. **Pfade:** Sicherstellen, dass HPIA unter `C:\_root\SLYNET\HPIA\HPImageAssistant.exe` erreichbar ist.
2. **NinjaOne:** Ein benutzerdefiniertes Feld (Typ: Text oder Datum) mit dem Namen `lastHpiaUpdate` muss existieren.

## Benutzung
Das Script ist für die Ausführung via NinjaOne Scheduled Script (z.B. täglich oder wöchentlich) konzipiert.

## Parameter
- `$ReportPath`: Pfad zu den HPIA Reports.
- `$HPIAPath`: Pfad zur HPImageAssistant.exe.
- `$MaxAgeDays`: Maximales Alter des Reports (Standard: 28 Tage).
