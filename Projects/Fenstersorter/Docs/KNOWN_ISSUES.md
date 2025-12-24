# FENSTERSORTER - BEKANNTE PROBLEME & FIXES

**Datum**: 2025-12-04 11:32  
**Status**: Analysiert und teilweise behoben

---

## ✅ BEHOBENE PROBLEME:

### 1. Fehlende Prozess-Mappings in StartMyDay.ps1

**Problem**: AuftragCHSQL und M365Copilot fehlten im $processMap

**Fix**: ✅ Hinzugefügt in StartMyDay.ps1 (Zeile 165-166)

```powershell
"AuftragCHSQL"  = "AuftragCHSQL"
"M365Copilot"   = "M365Copilot"
```

**Hinweis**: Die Prozessnamen müssen noch verifiziert werden (siehe unten)

---

## ⚠️ VERBLEIBENDE PROBLEME:

### 1. Export-WindowInventory.ps1 ist beschädigt

**Status**: 🔴 BESCHÄDIGT (durch fehlerhafte Bearbeitung)

**Detail**: 
- Datei hat nur 242 statt 325 Zeilen
- Code-Fragmente fehlen
- Get-MonitorAssignment Funktion unvollständig

**Impact**: ⚠️ NIEDRIG - Datei wird nicht mehr benötigt

**Empfehlung**: 
- Option 1: Datei löschen (nutze stattdessen Export-WindowInventory-Simple.ps1)
- Option 2: Aus Git-Backup wiederherstellen (falls vorhanden)
- Option 3: Beibehalten als "Legacy" mit Warnung in README

**Aktion**: Vorerst belassen, da nicht kritisch

---

### 2. Prozessnamen müssen verifiziert werden

**Status**: ✅ VALIDIERT (2025-12-04 11:35)

**Ergebnis**: ALLE Prozessnamen sind KORREKT! ✅

Validierte Apps:
- ✅ AuftragCHSQL → Prozess: AuftragCHSQL
- ✅ M365Copilot → Prozess: M365Copilot
- ✅ PRTGDesktop → Prozess: prtgdesktop (case-insensitive OK)
- ✅ RemoteDesktopManager → Prozess: RemoteDesktopManager
- ✅ ms-teams → Prozess: ms-teams
- ✅ msedge → Prozess: msedge
- ✅ notepad++ → Prozess: notepad++
- ✅ OUTLOOK → Prozess: OUTLOOK

**Aktion**: ✅ KEINE ÄNDERUNGEN NÖTIG - Mappings sind korrekt

**Details**: Siehe `VALIDATION_RESULTS.md`

---

### 3. Start-Befehle könnten falsch sein

**Status**: ⚠️ TEILWEISE VALIDIERT

**Apps bereits laufend** (Start-Befehl muss separat getestet werden):

- **AuftragCHSQL**: ✅ GEFIXT (2025-12-04 11:40)
  - Problem: War nicht im PATH
  - Lösung: Voller Pfad `C:\Program Files (x86)\SelectLineSQL\AuftragCHSQL.exe` in Config eingetragen

- **M365Copilot**: ⚠️ OFFEN
  - Start-Befehl "M365Copilot" ist unsicher (Store App)
  - Pfad gefunden: `C:\Program Files\WindowsApps\Microsoft.M365Copilot_...`
  - Zugriff auf WindowsApps Ordner ist oft eingeschränkt
  - **Empfehlung**: Wenn es nicht startet, manuell starten oder AppExecutionAlias suchen

**Wie testen**:
```powershell
# Test ob Befehl funktioniert
try {
    Start-Process "AuftragCHSQL" -ErrorAction Stop
    Write-Host "✓ AuftragCHSQL startet korrekt"
} catch {
    Write-Warning "❌ AuftragCHSQL startet NICHT: $_"
}
```

**Fix wenn falsch**:
1. Richtigen Start-Befehl finden
2. In windowconfig.json → Apps Array anpassen
3. In Update-StartupConfig.ps1 → $processToCommand anpassen

---

### 4. PRTG Desktop: Inkonsistente Case-Schreibweise

**Status**: 🟢 WAHRSCHEINLICH OK (PowerShell ist case-insensitive)

**Detail**:
- Config: "PRTGDesktop" (CamelCase)
- Prozess könnte sein: "prtgdesktop" (lowercase)

**Hinweis**: PowerShell's Get-Process ist case-insensitive, sollte also funktionieren

**Aktion**: Kein Fix nötig, aber zur Sicherheit verifizieren

---

### 5. Keine Validierung vor App-Start

**Status**: 🟡 FEATURE REQUEST

**Problem**: StartMyDay.ps1 versucht alle Apps zu starten, auch wenn sie nicht verfügbar sind

**Gewünschtes Verhalten**:
- Prüfen ob App existiert/startbar ist
- Nur verfügbare Apps starten
- Warnung bei fehlenden Apps

**Mögliche Lösung**:
```powershell
foreach ($app in $config['Apps']) {
    try {
        Start-Process -FilePath $app -ErrorAction Stop
        Write-Host "✓ Gestartet: $app"
    } catch {
        Write-Warning "⚠️ Konnte nicht starten: $app ($_)"
        # Trotzdem weitermachen
    }
}
```

**Aktion**: Feature für v2.1.0 einplanen

---

### 6. Keine Error-Logs

**Status**: 🟡 FEATURE REQUEST

**Problem**: Bei Fehler keine persistente Log-Datei

**Gewünschtes Verhalten**:
- Logfile erstellen (z.B. fenstersorter.log)
- Fehler und Erfolge protokollieren
- Bei Task Scheduler besonders wichtig (läuft unsichtbar)

**Aktion**: Feature für v2.1.0 einplanen

---

## 🔍 EMPFOHLENE TEST-SCHRITTE:

### Schritt 1: Prozessnamen verifizieren
```powershell
# Alle Apps manuell starten, dann prüfen:
Get-Process | Where-Object { $_.MainWindowHandle -ne 0 } | 
    Select-Object ProcessName, MainWindowTitle | 
    Format-Table -AutoSize

# Vergleiche mit windowconfig.json und StartMyDay.ps1 $processMap
```

### Schritt 2: Start-Befehle testen
```powershell
# Jede App einzeln testen:
Start-Process "AuftragCHSQL"  # Funktioniert?
Start-Process "M365Copilot"   # Funktioniert?
Start-Process "PRTGDesktop"   # Funktioniert?
# etc.
```

### Schritt 3: End-to-End Test
```powershell
# Alle Apps schließen, dann:
.\StartMyDay.ps1 -Verbose

# Prüfen:
# - Wurden alle Apps gestartet?
# - Wurden alle Fenster positioniert?
# - Fehler in der Konsole?
```

---

## 📋 CHECKLISTE FÜR VOLLSTÄNDIGE VALIDIERUNG:

- [ ] Prozessname von AuftragCHSQL verifizieren
- [ ] Prozessname von M365Copilot verifizieren
- [ ] Start-Befehl für AuftragCHSQL testen
- [ ] Start-Befehl für M365Copilot testen
- [ ] End-to-End Test mit StartMyDay.ps1
- [ ] Bei Fehlern: Mappings korrigieren
- [ ] Neue Erfassung machen
- [ ] Config aktualisieren
- [ ] Erneut testen
- [ ] Export-WindowInventory.ps1 löschen oder wiederherstellen

---

## 📝 ENTSCHEIDUNG BENÖTIGT:

### Export-WindowInventory.ps1 - Was tun?

**Option A**: Löschen ✓ EMPFOHLEN
- Datei wird nicht mehr benötigt
- Export-WindowInventory-Simple.ps1 ist der Ersatz
- Vermeidet Verwirrung

**Option B**: Wiederherstellen
- Nur wenn Git-Backup vorhanden
- Nur als Referenz

**Option C**: Als "Legacy" markieren
- Umbenennen → Export-WindowInventory.ps1.LEGACY
- In README als "deprecated" markieren

---

**Nächste Aktion**: Nach User-Feedback die verbleibenden Probleme beheben
