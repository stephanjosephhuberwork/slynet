# 🧠 Fenstersorter V3.0 - Selbstlernendes System

**Version:** 3.0 (Selbstlernend & Selbstoptimierend)  
**Datum:** 2025-12-10  
**Status:** ✅ Produktionsbereit

---

## 🎯 Evolutionsstufen

### V1.0 - Manuell
- ✅ Apps starten
- ✅ Fenster positionieren

### V2.0 - Selbstkorrigierend
- ✅ Automatische Validierung
- ✅ Fehlerhafte Positionen korrigieren

### **V3.0 - Selbstlernend & Selbstoptimierend** 🆕
- ✅ **Erfolgsmetriken tracken**
- ✅ **Ladezeiten messen**
- ✅ **Automatisch optimieren**
- ✅ **Kontinuierlich verbessern**

---

## 🧠 Wie funktioniert maschinelles Lernen?

### **4-Phasen-Prozess:**

```
Phase 1: Sofortige Positionierung
  ├─ Erfolg/Fehler tracken
  └─ Ladezeit messen

Phase 2: Retry nach Wartezeit
  ├─ Erfolg/Fehler tracken
  └─ Ladezeit messen (inkl. Wartezeit)

Phase 3: Validierung & Korrektur
  ├─ IST vs. SOLL vergleichen
  └─ Abweichungen korrigieren

Phase 4: Maschinelles Lernen 🆕
  ├─ Metriken in success_metrics.json speichern
  ├─ Erfolgsrate analysieren
  └─ Bei < 90%: Automatisch optimieren
      ├─ Startreihenfolge anpassen
      ├─ Wartezeiten erhöhen
      └─ Config automatisch updaten
```

---

## 📊 Tracking & Metriken

### **success_metrics.json** - Das Gehirn des Systems

```json
{
  "Config": {
    "LastOptimization": "2025-12-10 10:30:00",
    "OptimizationCount": 2,
    "MinSuccessRate": 0.90,
    "MinRunsBeforeOptimization": 3
  },
  "History": {
    "2025-12-10": [
      {
        "Timestamp": "2025-12-10 09:00:00",
        "EnvType": "office",
        "TotalStartTime": 75,
        "SuccessRate": 0.70,
        "Windows": [...]
      }
    ]
  },
  "WindowStats": {
    "AuftragCHSQL": {
      "TotalAttempts": 5,
      "SuccessCount": 3,
      "FailCount": 2,
      "AvgLoadTime": 15.2,
      "LoadTimes": [14, 16, 15, 14, 17],
      "LastSuccess": "2025-12-10 09:30:00",
      "LastFail": "2025-12-10 09:00:00"
    }
  }
}
```

### **Erfasste Metriken:**
- ✅ **Erfolgsrate** pro Fenster (%)
- ✅ **Durchschnittliche Ladezeit** (Sekunden)
- ✅ **Fehlhäufigkeit** (Anzahl)
- ✅ **Historische Trends** (letzte 30 Tage)
- ✅ **Gesamtlaufzeit** pro Start

---

## 🤖 Automatische Optimierung

### **Trigger:**
- Nach **mindestens 3 Starts**
- Wenn Erfolgsrate **< 90%**

### **Aktionen:**

#### 1. **Startreihenfolge optimieren**
```
Analyse:
  AuftragCHSQL: 60% Erfolgsrate → Priority 40
  PRTG Desktop: 80% Erfolgsrate → Priority 20
  Edge: 100% Erfolgsrate → Priority -3

Optimierte Reihenfolge:
  1. AuftragCHSQL (höchste Priority)
  2. PRTG Desktop
  3. Outlook
  4. ...
  9. Edge (niedrigste Priority)
```

#### 2. **Wartezeiten anpassen**
```
Max. Ladezeit: 15.2s
Empfohlene Wartezeit: 15.2 * 1.2 = 18s (20% Puffer)
→ PostLaunchWaitSec wird erhöht
```

#### 3. **Config automatisch updaten**
```
✅ windowconfig.json wird überschrieben
✅ Backup wird erstellt
✅ success_metrics.json wird aktualisiert
```

---

## 🚀 Verwendung

### **Automatisch (Produktiv)**
```powershell
# Via Task Scheduler - Läuft automatisch
# System lernt mit jedem Start dazu
```

### **Manuell testen**
```powershell
# Normaler Start mit Tracking
.\StartMyDay.ps1 -EnvType office

# Metriken prüfen
cat success_metrics.json | ConvertFrom-Json

# Manuelle Optimierung erzwingen
.\Optimize-StartConfig.ps1 -Force

# Nur Analyse (keine Änderungen)
.\Optimize-StartConfig.ps1 -DryRun
```

---

## 📈 Selbstlern-Beispiel

### **Tag 1 - Erste Messung**
```
Start um 09:00 Uhr
  ✅ Edge: 3s
  ✅ Notepad++: 2s
  ❌ AuftragCHSQL: Nicht gefunden
  ❌ PRTG Desktop: Nicht gefunden
  
Erfolgsrate: 70% (7/10)
→ Metriken gespeichert
→ Noch keine Optimierung (< 3 Starts)
```

### **Tag 2 - Zweite Messung**
```
Start um 09:00 Uhr
  ✅ Edge: 3s
  ✅ Notepad++: 2s
  ❌ AuftragCHSQL: Nicht gefunden
  ✅ PRTG Desktop: 12s (diesmal erfolgreich!)
  
Erfolgsrate: 80% (8/10)
→ Metriken gespeichert
→ Noch keine Optimierung (< 3 Starts)
```

### **Tag 3 - Dritte Messung & OPTIMIERUNG**
```
Start um 09:00 Uhr
  ✅ Edge: 3s
  ✅ Notepad++: 2s
  ❌ AuftragCHSQL: Nicht gefunden
  ✅ PRTG Desktop: 11s
  
Erfolgsrate: 80% (8/10)
→ Schwellwert erreicht (3 Starts)
→ Erfolgsrate < 90%
→ 🤖 AUTOMATISCHE OPTIMIERUNG STARTET

Analyse:
  AuftragCHSQL: 0% Erfolgsrate → KRITISCH
  PRTG Desktop: 67% Erfolgsrate → Problematisch
  
Maßnahmen:
  ✅ AuftragCHSQL an erste Stelle verschoben
  ✅ PRTG Desktop an zweite Stelle verschoben
  ✅ Wartezeit von 10s → 15s erhöht
  ✅ windowconfig.json aktualisiert
  ✅ Backup erstellt
```

### **Tag 4 - Erfolg durch Optimierung**
```
Start um 09:00 Uhr (mit optimierter Config)
  ✅ AuftragCHSQL: 16s (jetzt gefunden!)
  ✅ PRTG Desktop: 12s
  ✅ Edge: 3s
  ✅ Notepad++: 2s
  ✅ Alle anderen: OK
  
Erfolgsrate: 100% (10/10) 🎉
→ System: "Perfekte Erfolgsrate! System läuft optimal."
→ Keine weitere Optimierung nötig
```

---

## 📁 Neue Dateien

### **Scripts**
1. **`Track-StartMetrics.ps1`** - Erfasst Metriken nach jedem Start
2. **`Optimize-StartConfig.ps1`** - Analysiert & optimiert automatisch
3. **`StartMyDay.ps1`** - Erweitert um Phase 4 (Maschinelles Lernen)

### **Daten**
4. **`success_metrics.json`** - Historische Erfolgsmetriken
5. **`windowconfig_backup_*.json`** - Automatische Backups vor Optimierung

---

## 🎯 Erfolgsmetriken

### **Ziele:**
- ✅ **Erfolgsrate ≥ 90%** pro Start
- ✅ **Automatische Verbesserung** über Zeit
- ✅ **Null-Wartung** durch Selbstoptimierung

### **Aktuell:**
- Tracking: ✅ Implementiert
- Selbstlernen: ✅ Implementiert
- Selbstoptimierung: ✅ Implementiert

---

## 🔬 Technische Details

### **Algorithmus:**

```python
def optimize_start_order(window_stats):
    for window in windows:
        priority = 0
        
        # Faktor 1: Erfolgsrate
        if success_rate < 0.8:
            priority = 100 - (success_rate * 100)
        
        # Faktor 2: Ladezeit
        elif avg_load_time > 10:
            priority = avg_load_time * 2
        
        # Schnelle Apps später
        else:
            priority = -avg_load_time
    
    return sorted(windows, key=priority, reverse=True)
```

### **Lernrate:**
- **Mindest-Starts:** 3 (bevor Optimierung greift)
- **Erfolgs-Schwelle:** 90%
- **Daten-Retention:** 30 Tage
- **LoadTime-Glättung:** Gleitender Durchschnitt (letzte 10 Werte)

---

## 🧪 Testing

### **Manueller Test:**
```powershell
# 1. Erste Messung
.\StartMyDay.ps1 -EnvType office

# 2. Metriken prüfen
.\Track-StartMetrics.ps1 -WindowResults @(
    @{Name="Edge"; Success=$true; LoadTime=3},
    @{Name="AuftragCHSQL"; Success=$false; LoadTime=0}
) -EnvType office

# 3. Optimierung testen (DryRun)
.\Optimize-StartConfig.ps1 -DryRun

# 4. Optimierung anwenden
.\Optimize-StartConfig.ps1 -Force
```

---

## 📊 Monitoring & Reports

### **Tägliche Metriken:**
```powershell
# Erfolgsrate der letzten 7 Tage
$metrics = Get-Content success_metrics.json | ConvertFrom-Json
$metrics.History.PSObject.Properties | 
    ForEach-Object { $_.Value } | 
    Select-Object Timestamp, SuccessRate
```

### **Fenster-spezifische Analyse:**
```powershell
# Welches Fenster versagt am häufigsten?
$metrics.WindowStats.PSObject.Properties | 
    Sort-Object {$_.Value.FailCount} -Descending |
    Select-Object Name, @{N='Fails';E={$_.Value.FailCount}}
```

---

## 🚧 Limitierungen

### **Aktuell nicht implementiert:**
- ❌ Ladezeit-Vorhersage (Machine Learning Model)
- ❌ Anomalie-Erkennung (plötzliche Performance-Einbrüche)
- ❌ A/B-Testing verschiedener Konfigurationen
- ❌ Cloud-Sync von Metriken

### **Potenzielle Erweiterungen:**
- 📊 Dashboard für Visualisierung
- 🔔 Notifications bei kritischen Fehlern
- 📧 Wöchentliche E-Mail-Reports
- 🌐 Web-Interface zur Config-Verwaltung

---

## ✅ Checkliste

- [x] Metriken-Tracking implementiert
- [x] Selbstoptimierung implementiert
- [x] Automatische Backup-Erstellung
- [x] Historische Daten-Speicherung
- [x] Adaptive Startreihenfolge
- [x] Ladezeit-Analyse
- [x] Erfolgsraten-Monitoring
- [x] Automatische Config-Updates

---

## 🎓 Fazit

**Das System ist jetzt:**
1. ✅ **Selbstkorrigierend** - Fehler werden automatisch korrigiert
2. ✅ **Selbstlernend** - System lernt aus jedem Start
3. ✅ **Selbstoptimierend** - Config wird automatisch verbessert
4. ✅ **Wartungsfrei** - Keine manuelle Intervention nötig

**Mit jedem Start wird das System intelligenter!** 🧠

---

*Letzte Aktualisierung: 2025-12-10*
