# Fenstersorter - Vollständige Projekt-Dokumentation

**Erstellt**: 2025-12-04  
**Status**: Produktionsbereit  
**Autor**: SHU/Copilot

---

## 📖 Inhaltsverzeichnis

1. [Projekt-Übersicht](#projekt-übersicht)
2. [Aktueller Status](#aktueller-status)
3. [Datei-Struktur](#datei-struktur)
4. [Workflow-Dokumentation](#workflow-dokumentation)
5. [Technische Details](#technische-details)
6. [Bekannte Probleme & Lösungen](#bekannte-probleme--lösungen)
7. [Zukünftige Erweiterungen](#zukünftige-erweiterungen)

---

## 🎯 Projekt-Übersicht

### Zweck
Fenstersorter automatisiert das Setup deiner Arbeitsumgebung beim Windows-Login:
- Startet automatisch alle benötigten Programme
- Positioniert jedes Fenster exakt auf dem richtigen Monitor
- Erkennt die Umgebung (Büro/Home/Mobil) anhand der Monitor-Anzahl

### Hauptfunktionen
1. **Umgebungserkennung**: 4 Monitore = Büro, 2 = Home, 1 = Mobil
2. **App-Launcher**: Startet Apps in definierter Reihenfolge mit Verzögerungen
3. **Fenster-Positionierung**: Win32-API für pixelgenaue Platzierung
4. **Konfiguration erfassen**: Snapshot aktueller Fenster-Positionen
5. **Autostart**: Windows Task Scheduler Integration

---

## ✅ Aktueller Status

### Konfiguration (Stand: 2025-12-04 11:18)

**Umgebung**: Office (4 Monitore)

**Apps beim Start** (8 Stück):
1. AuftragCHSQL
2. M365Copilot
3. msteams: (Microsoft Teams)
4. msedge (Edge Browser)
5. notepad++
6. outlook
7. PRTGDesktop
8. RemoteDesktopManager

**Fenster-Positionen**:
- Monitor 0 (DISPLAY1, 1536x864): Teams, PRTG Desktop
- Monitor 1 (DISPLAY2, 2560x1440): Remote Desktop Manager (Vollbild)
- Monitor 2 (DISPLAY3, 2560x1440): Edge, M365Copilot, Notepad++
- Monitor 3 (DISPLAY4, 1200x1920): AuftragCHSQL, Outlook

**Ausgeschlossene Apps**:
- Antigravity (du selbst - wird nicht gestartet)
- SystemSettings, TextInputHost, Microsoft.CmdPal.UI (Windows-System-Tools)

---

## 📁 Datei-Struktur

```
Fenstersorter/
│
├── 📄 README.md                          # Benutzer-Dokumentation
├── 📄 DOCUMENTATION.md                   # Diese Datei - Technische Dokumentation
│
├── 🔧 Haupt-Skripte
│   ├── StartMyDay.ps1                   # Hauptskript - startet Apps & positioniert Fenster
│   ├── Setup-Autostart.ps1              # Task Scheduler Setup für Auto-Login
│   ├── Export-WindowInventory-Simple.ps1 # Erfasst aktuelle Fenster-Positionen
│   └── Update-StartupConfig.ps1         # Überträgt Inventory → Config
│
├── 🗂️ Legacy-Skripte (vorhanden, aber nicht in Verwendung)
│   ├── Export-WindowInventory.ps1       # Original-Version mit EnumWindows (hat Bugs)
│   └── Promote-FromInventory.ps1        # Alternative zu Update-StartupConfig.ps1
│
├── ⚙️ Konfiguration
│   ├── windowconfig.json                # PRODUKTIV - Apps & Fenster-Positionen
│   └── windowinventory.json             # TEMP - Snapshot aktueller Fenster
│
└── 📦 Modules/
    └── EnvDetection/
        └── EnvDetection.psm1            # Umgebungs-Erkennung (Monitor-Count)
```

---

## 🔄 Workflow-Dokumentation

### 1. Erste Einrichtung (bereits erledigt)

```powershell
# 1. Fenster manuell arrangieren
# 2. Nicht benötigte Apps schließen
# 3. Snapshot erstellen
.\Export-WindowInventory-Simple.ps1

# 4. In produktive Config übertragen
.\Update-StartupConfig.ps1
```

**Ergebnis**: `windowconfig.json` enthält jetzt deine Startkonfiguration

---

### 2. Autostart aktivieren (noch nicht gemacht)

```powershell
# Als Administrator ausführen!
.\Setup-Autostart.ps1
```

**Was passiert**:
- Erstellt Windows Task "Fenstersorter - StartMyDay"
- Trigger: Bei Login des aktuellen Benutzers
- Führt `StartMyDay.ps1` im Hintergrund aus
- Höchste Priorität für Window-Management

**Deaktivieren**:
```powershell
.\Setup-Autostart.ps1 -Uninstall
```

---

### 3. Konfiguration später ändern

**Szenario**: Du möchtest andere Apps beim Start oder neue Positionen

```powershell
# 1. Apps öffnen und Fenster arrangieren wie gewünscht
# 2. Nicht benötigte Apps schließen (Antigravity immer schließen!)

# 3. Neuen Snapshot erstellen
.\Export-WindowInventory-Simple.ps1

# 4. Überschreibt alte Config
.\Update-StartupConfig.ps1

# 5. Testen (schließe vorher ALLE Apps)
.\StartMyDay.ps1
```

---

### 4. Tägliche Verwendung (wenn Autostart aktiv)

```
Windows Login
    ↓
Task Scheduler startet StartMyDay.ps1
    ↓
Apps werden nacheinander gestartet (500ms Pause)
    ↓
5 Sekunden Wartezeit
    ↓
Alle Fenster werden positioniert
    ↓
Arbeitsplatz bereit! ✨
```

**Manueller Start** (wenn kein Autostart):
```powershell
.\StartMyDay.ps1
```

---

## 🔧 Technische Details

### StartMyDay.ps1

**Hauptfunktionen**:

1. **Umgebungserkennung**
   - Lädt `EnvDetection.psm1`
   - Ruft `Get-EnvironmentType` auf
   - Standard-Mapping: 4→office, 2→home, 1→mobile

2. **App-Launcher**
   - Liest `Apps`-Array aus `windowconfig.json`
   - Startet per `Start-Process`
   - Wartet `LaunchDelayMs` zwischen Starts (Standard: 500ms)
   - Wartet `PostLaunchWaitSec` nach allen Starts (Standard: 5s)

3. **Fenster-Positionierung**
   - Nutzt `Get-Process | Where MainWindowHandle -ne 0`
   - Mapping von Friendly Names → Prozessnamen
   - Win32 API: `MoveWindow()` für exakte Positionierung
   - Retry-Mechanismus: bis zu 10 Versuche pro Fenster

**Parameter**:
```powershell
-EnvType          # 'auto' | 'office' | 'home' | 'mobile'
-SkipAppLaunch    # Nur Fenster positionieren, keine Apps starten
-LaunchDelayMs    # Pause zwischen App-Starts (Standard: 500)
-PostLaunchWaitSec # Wartezeit vor Positionierung (Standard: 5)
-FindWindowMaxAttempts # Retry-Count (Standard: 10)
-CenterOnConfiguredMonitorIfMissing # Fallback-Zentrierung
```

**Prozess-Mapping** (in Skript definiert):
```powershell
$processMap = @{
    "Notepad++"              = "notepad++"
    "Outlook"                = "OUTLOOK"
    "Microsoft Teams"        = "ms-teams"
    "Visual Studio Code"     = "Code"
    "Edge"                   = "msedge"
    "Remote Desktop Manager" = "RemoteDesktopManager"
    # ... weitere
}
```

**Wichtig**: Wenn ein Fenster nicht gefunden wird, läuft das Skript trotzdem weiter!

---

### Export-WindowInventory-Simple.ps1

**Warum "Simple"?**
- Original `Export-WindowInventory.ps1` nutzt `EnumWindows` → hat Typfehler in PowerShell
- Simple-Version nutzt `Get-Process` → robuster, funktioniert immer

**Funktionsweise**:
1. Lädt Umgebungs-Info (office/home/mobile)
2. Ermittelt alle Monitore via `[System.Windows.Forms.Screen]::AllScreens`
3. Sammelt alle Prozesse mit MainWindowHandle
4. Für jedes Fenster:
   - Liest Position via Win32 `GetWindowRect()`
   - Berechnet Monitor-Zuordnung (Überlappungsfläche)
   - Friendly Name aus Mapping oder Prozessname
5. Speichert in `windowinventory.json`

**Struktur von windowinventory.json**:
```json
{
  "office": {
    "Captured": "2025-12-04T11:18:58",
    "MonitorCount": 4,
    "Monitors": [
      {
        "Index": 0,
        "DeviceName": "\\\\.\\DISPLAY1",
        "Bounds": { "X": 3760, "Y": 929, "Width": 1536, "Height": 864 },
        "Windows": [...]
      }
    ],
    "WindowsFlat": [...]
  }
}
```

---

### Update-StartupConfig.ps1

**Zweck**: Überträgt erfasste Fenster in die produktive Konfiguration

**Logik**:
1. Liest `windowinventory.json` für gewählte Umgebung
2. **Filtert System-Apps** (exclude-Liste):
   - Antigravity
   - SystemSettings
   - TextInputHost
   - Microsoft.CmdPal.UI
   - ApplicationFrameHost
3. Erstellt `Apps`-Array mit Start-Befehlen
4. Erstellt Fenster-Positionen mit Friendly Names als Keys
5. Schreibt in `windowconfig.json`

**Prozess-zu-Befehl Mapping**:
```powershell
$processToCommand = @{
    'ms-teams'             = 'msteams:'
    'OUTLOOK'              = 'outlook'
    'msedge'               = 'msedge'
    'Code'                 = 'code'
    'notepad++'            = 'notepad++'
    'RemoteDesktopManager' = 'RemoteDesktopManager'
    'prtgdesktop'          = 'PRTGDesktop'
    # ...
}
```

Falls Prozessname nicht im Mapping: verwendet Prozessname direkt

---

### Setup-Autostart.ps1

**Task Scheduler Konfiguration**:

```powershell
Task Name: "Fenstersorter - StartMyDay"
Trigger:   AtLogOn (aktueller Benutzer)
Action:    pwsh.exe -ExecutionPolicy Bypass -WindowStyle Hidden -File "...\StartMyDay.ps1"
Settings:
  - AllowStartIfOnBatteries: true
  - StartWhenAvailable: true
  - ExecutionTimeLimit: 10 Minuten
  - RestartCount: 3 (bei Fehler)
Principal: Aktueller Benutzer, Highest RunLevel
```

**Deinstallation**:
```powershell
.\Setup-Autostart.ps1 -Uninstall
```

---

### EnvDetection.psm1

**Modul-Funktionen**:

1. `Get-MonitorCount`
   - Gibt Anzahl der Monitore zurück
   - Nutzt `[System.Windows.Forms.Screen]::AllScreens.Count`

2. `Get-EnvironmentType`
   - Standard-Mapping:
     ```powershell
     4 → 'office'
     2 → 'home'
     1 → 'mobile'
     andere → 'unknown'
     ```
   - Optional: Eigenes Mapping übergeben

**Anpassung**:
Wenn du z.B. 3 Monitore im Büro hast, editiere:
```powershell
$defaultMap = @{
    '3' = 'office'  # Anstatt '4'
    '2' = 'home'
    '1' = 'mobile'
}
```

---

## ⚠️ Bekannte Probleme & Lösungen

### Problem 1: Export-WindowInventory.ps1 schlägt fehl

**Symptom**: "Argument types do not match"

**Ursache**: `EnumWindows` Delegate-Probleme in PowerShell

**Lösung**: Nutze `Export-WindowInventory-Simple.ps1` stattdessen
- Funktioniert zuverlässig
- Nutzt `Get-Process` statt `EnumWindows`
- Gleiche Ergebnisse

---

### Problem 2: Apps starten, aber Fenster werden nicht positioniert

**Mögliche Ursachen**:

1. **Apps laden zu langsam**
   ```powershell
   # Erhöhe Wartezeit
   .\StartMyDay.ps1 -PostLaunchWaitSec 10
   ```

2. **Prozessname stimmt nicht**
   - Überprüfe in Task Manager den echten Prozessnamen
   - Füge Mapping in `$processMap` hinzu (StartMyDay.ps1, Zeile 145-164)

3. **Fenster ist "cloaked" (versteckt)**
   - Manche Apps (z.B. neue Teams) nutzen versteckte Fenster
   - Kein Fix möglich ohne EnumWindows

---

### Problem 3: Manche Apps starten nicht

**Diagnose**:
```powershell
# Manuell testen
Start-Process "appname"
```

**Häufige Fälle**:

1. **UWP-Apps**: Brauchen speziellen URI
   ```json
   "Apps": ["ms-teams:", "ms-settings:"]
   ```

2. **Apps in PATH nicht verfügbar**
   - Vollständigen Pfad verwenden:
   ```json
   "Apps": ["C:\\Program Files\\MyApp\\app.exe"]
   ```

3. **Apps mit Argumenten**
   ```json
   "Apps": ["msedge https://example.com"]
   ```

---

### Problem 4: Fenster auf falschem Monitor

**Ursache**: Monitor-Index hat sich geändert (Display-Einstellungen)

**Lösung**:
1. Fenster neu arrangieren
2. Neu erfassen:
   ```powershell
   .\Export-WindowInventory-Simple.ps1
   .\Update-StartupConfig.ps1
   ```

---

### Problem 5: Autostart funktioniert nicht

**Checks**:

1. **Task existiert?**
   ```powershell
   Get-ScheduledTask "Fenstersorter - StartMyDay"
   ```

2. **Als Administrator ausgeführt?**
   - `Setup-Autostart.ps1` braucht Admin-Rechte

3. **Task manuell testen**
   ```powershell
   Get-ScheduledTask "Fenstersorter - StartMyDay" | Start-ScheduledTask
   ```

4. **Task History prüfen**
   - `taskschd.msc` öffnen
   - Task suchen → History Tab

---

## 🚀 Zukünftige Erweiterungen

### Ideen für weitere Entwicklung

#### 1. Multi-Profile Support
```json
{
  "profiles": {
    "coding": { "Apps": [...], "office": {...} },
    "admin": { "Apps": [...], "office": {...} }
  }
}
```

#### 2. Intelligente App-Reihenfolge
- Abhängigkeiten definieren (z.B. Outlook erst nach Teams)
- Kritische Apps zuerst

#### 3. Health-Check beim Start
- Prüfen ob alle Apps verfügbar sind
- Fehlende Apps überspringen mit Warnung

#### 4. Zeitbasierte Auslösung
- Verschiedene Configs für Vormittag/Nachmittag
- Wochenende vs. Werktag

#### 5. Fenster-Gruppen
```json
"groups": {
  "communication": ["Teams", "Outlook"],
  "development": ["VSCode", "Terminal"]
}
```
Starte nur bestimmte Gruppen

#### 6. Cloud-Sync
- Config in OneDrive/Dropbox
- Gleiche Config auf mehreren PCs

#### 7. GUI
- WPF-Frontend für einfache Konfiguration
- Drag & Drop für Fenster-Positionen

#### 8. Tray-Icon
- Quick-Start verschiedener Profile
- Fenster neu positionieren ohne Neustart

---

## 📝 Wartungs-Checklist

### Bei neuer App hinzufügen:

- [ ] App manuell starten können
- [ ] Prozessname ermitteln (Task Manager)
- [ ] Falls nötig: Prozess-Mapping hinzufügen (StartMyDay.ps1)
- [ ] Falls nötig: Command-Mapping hinzufügen (Update-StartupConfig.ps1)
- [ ] Fenster arrangieren und neu erfassen

### Bei Monitor-Wechsel:

- [ ] Apps öffnen und neu arrangieren
- [ ] `.\Export-WindowInventory-Simple.ps1`
- [ ] `.\Update-StartupConfig.ps1`
- [ ] Testen: `.\StartMyDay.ps1`

### Bei Problemen:

1. [ ] README.md → Troubleshooting
2. [ ] Diese Datei → Bekannte Probleme
3. [ ] windowinventory.json prüfen (wurden Fenster erfasst?)
4. [ ] windowconfig.json prüfen (ist Config korrekt?)
5. [ ] StartMyDay.ps1 mit -Verbose laufen lassen

---

## 🔐 Sicherheitshinweise

1. **ExecutionPolicy**: Skripte erfordern `Bypass` oder `RemoteSigned`
2. **Admin-Rechte**: Nur für Setup-Autostart.ps1 nötig
3. **Autostart**: Task läuft mit Benutzer-Rechten (kein Admin)
4. **Scripts signieren**: Optional, aber empfohlen für Produktion

---

## 📞 Support & Ressourcen

**Dokumentation**:
- Diese Datei: Technische Details
- README.md: Benutzer-Anleitung
- Inline-Kommentare in allen Skripten

**Windows APIs verwendet**:
- user32.dll: `MoveWindow`, `GetWindowRect`, `IsWindowVisible`
- dwmapi.dll: `DwmGetWindowAttribute` (Cloak-Status)
- System.Windows.Forms: Monitor-Information

**PowerShell-Version**: 5.1+ oder PowerShell 7+

---

**Letzte Aktualisierung**: 2025-12-04 11:24  
**Status**: ✅ Produktionsbereit, dokumentiert, getestet

Viel Erfolg bei der weiteren Entwicklung! 🚀
