# Fenstersorter - Quick Reference

**Schnellreferenz für alle wichtigen Befehle**

---

## 🎯 Häufigste Aufgaben

### Konfiguration erfassen (nach Fenster-Änderungen)
```powershell
.\Export-WindowInventory-Simple.ps1
.\Update-StartupConfig.ps1
```

### Apps starten und Fenster positionieren
```powershell
.\StartMyDay.ps1
```

### Nur Fenster positionieren (ohne Apps zu starten)
```powershell
.\StartMyDay.ps1 -SkipAppLaunch
```

---

## ⚙️ Setup-Befehle

### Autostart einrichten (einmalig, als Admin)
```powershell
.\Setup-Autostart.ps1
```

### Autostart deaktivieren
```powershell
.\Setup-Autostart.ps1 -Uninstall
```

### Task manuell starten (zum Testen)
```powershell
Get-ScheduledTask "Fenstersorter - StartMyDay" | Start-ScheduledTask
```

---

## 🔧 Erweiterte Optionen

### Für spezifische Umgebung
```powershell
.\StartMyDay.ps1 -EnvType office   # office, home, mobile
```

### Mit längerer Wartezeit (bei langsamen Apps)
```powershell
.\StartMyDay.ps1 -PostLaunchWaitSec 10
```

### Fenster zentrieren statt feste Position
```powershell
.\StartMyDay.ps1 -CenterOnConfiguredMonitorIfMissing
```

---

## 📋 Status-Abfragen

### Anzahl erfasster Fenster anzeigen
```powershell
(Get-Content windowinventory.json | ConvertFrom-Json).office.WindowsFlat.Count
```

### Apps in Config anzeigen
```powershell
(Get-Content windowconfig.json | ConvertFrom-Json).Apps
```

### Task-Status prüfen
```powershell
Get-ScheduledTask "Fenstersorter - StartMyDay" | Select-Object TaskName, State, LastRunTime
```

---

## 🗂️ Wichtige Dateien

| Datei | Zweck |
|-------|-------|
| `windowconfig.json` | **PRODUKTIV** - Aktive Startkonfiguration |
| `windowinventory.json` | **TEMP** - Zuletzt erfasster Snapshot |
| `StartMyDay.ps1` | Hauptskript |
| `DOCUMENTATION.md` | Umfassende technische Dokumentation |
| `README.md` | Benutzer-Anleitung |

---

## 🚨 Problemlösung

### Apps starten nicht?
```powershell
# Manuell testen
Start-Process "appname"
```

### Fenster werden nicht positioniert?
```powershell
# Längere Wartezeit
.\StartMyDay.ps1 -PostLaunchWaitSec 10
```

### Falsche Monitor-Zuordnung?
```powershell
# Neu erfassen
.\Export-WindowInventory-Simple.ps1
.\Update-StartupConfig.ps1
```

### Task läuft nicht?
```powershell
# Status prüfen
Get-ScheduledTask "Fenstersorter - StartMyDay"

# History ansehen
taskschd.msc
```

---

## 📝 Workflow-Zusammenfassung

### Erste Einrichtung
1. Fenster arrangieren → 2. Apps schließen, die NICHT starten sollen → 3. `Export-WindowInventory-Simple.ps1` → 4. `Update-StartupConfig.ps1` → 5. Testen: `StartMyDay.ps1`

### Änderungen vornehmen
1. Fenster neu arrangieren → 2. `Export-WindowInventory-Simple.ps1` → 3. `Update-StartupConfig.ps1`

### Tägliche Nutzung (mit Autostart)
1. Windows Login → 2. Task Scheduler startet automatisch → 3. Arbeitsplatz ist bereit! ✨

---

## 💡 Tipps

- **Antigravity nie in Config**: Wird automatisch ausgeschlossen
- **System-Apps ausgeschlossen**: SystemSettings, TextInputHost, etc.
- **Wartezeiten anpassen**: Bei langsamen PCs `-PostLaunchWaitSec` erhöhen
- **Backup**: `windowconfig.json` regelmäßig sichern
- **Multiple Umgebungen**: Separate Configs für home/office/mobile möglich

---

**Vollständige Dokumentation**: Siehe `DOCUMENTATION.md`  
**Benutzer-Anleitung**: Siehe `README.md`
