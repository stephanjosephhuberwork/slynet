# 🎯 FancyZones Kompatibilitäts-Strategie

**Problem:** PowerToys FancyZones überschreibt unsere Fensterpositionierungen

**Datum:** 2025-12-11  
**Version:** 3.2 (FancyZones-Edition)

---

## 🔬 **Root Cause Analysis**

### **Was passiert:**
1. `StartMyDay.ps1` ruft `MoveWindow()` auf → Fenster wird positioniert ✅
2. FancyZones erkennt Fenster-Move → Triggert eigene Logik
3. FancyZones überschreibt Position mit seiner Zone-Konfiguration ❌

### **Warum FancyZones gewinnt:**
- FancyZones hat Window-Event-Hooks registriert
- Reagiert auf `WM_WINDOWPOSCHANGED` Events
- Hat höhere Priorität als externe `MoveWindow()` Calls

---

## 🎯 **Lösungsansätze**

### **✅ EMPFOHLEN: Multi-Layered Approach**

#### **1. Window-Styles manipulieren**
```powershell
# Setze WS_EX_NOACTIVATE während Positionierung
# FancyZones ignoriert inaktive Fenster oft
```

#### **2. Mehrfach-Positionierung**
```powershell
# Position 3× mit 100ms Pause
for (1..3) {
    MoveWindow(...);
    Start-Sleep -Milliseconds 100
}
```

#### **3. FancyZones temporär deaktivieren**
```powershell
# Via Registry oder PowerToys CLI
Disable-FancyZones
Apply-WindowLayouts
Enable-FancyZones
```

#### **4. Validierung + Auto-Korrektur**
```powershell
# Nach Positionierung: Prüfe Position
# Falls falsch: Erneut positionieren (bis zu 5×)
```

---

## 🚀 **Implementierungsplan**

### **Phase 1: Erweiterte Win32-API**
- `SetWindowLong` für Style-Manipulation
- `ShowWindow` states nutzen
- `SetWindowPos` mit SWP_NOACTIVATE Flag

### **Phase 2: FancyZones Detection**
- Prüfe ob FancyZones aktiv ist
- Registriere unsere Fenster als "FancyZones-Exempt"

### **Phase 3: Robuste Positionierung**
```powershell
function Set-WindowPosition-Robust {
    param($Handle, $X, $Y, $W, $H)
    
    # 1. Disable FancyZones Snapping für dieses Fenster
    $style = Get-WindowLong $Handle GWL_EXSTYLE
    Set-WindowLong $Handle GWL_EXSTYLE ($style -bor WS_EX_NOACTIVATE)
    
    # 2. Mehrfache Positionierung
    for ($i = 0; $i -lt 3; $i++) {
        Set-WindowPos $Handle -X $X -Y $Y -W $W -H $H -Flags SWP_NOACTIVATE
        Start-Sleep -Milliseconds 100
    }
    
    # 3. Reset Style
    Set-WindowLong $Handle GWL_EXSTYLE $style
    
    # 4. Validierung
    $actual = Get-WindowRect $Handle
    if (-not (Test-PositionMatch $actual @{X=$X;Y=$Y;W=$W;H=$H})) {
        Write-Warning "Position not applied, FancyZones may be interfering"
    }
}
```

---

## 🔧 **Alternative: FancyZones Registry Hack**

### **Temporär deaktivieren:**
```powershell
function Disable-FancyZones {
    $regPath = "HKCU:\Software\Microsoft\PowerToys\FancyZones"
    $backup = Get-ItemProperty $regPath -Name "fancyzones_enabled"
    Set-ItemProperty $regPath -Name "fancyzones_enabled" -Value 0
    
    # PowerToys Service restart (optional)
    Restart-Service -Name "PowerToys*" -ErrorAction SilentlyContinue
    
    return $backup
}

function Enable-FancyZones {
    param($Backup)
    $regPath = "HKCU:\Software\Microsoft\PowerToys\FancyZones"
    Set-ItemProperty $regPath -Name "fancyzones_enabled" -Value $Backup.fancyzones_enabled
}
```

### **Nutzung in StartMyDay.ps1:**
```powershell
# Vor Positionierung
$fzBackup = Disable-FancyZones
Start-Sleep -Seconds 2  # Warte auf Registry-Reload

# Positioniere Fenster
Apply-WindowLayouts

# Nach Positionierung
Enable-FancyZones $fzBackup
```

---

## 🎓 **Best Practice: Hybrid Approach**

```powershell
# V3.2 - FancyZones-Safe Implementation

# 1. Check if FancyZones is active
$fancyZonesActive = Test-FancyZonesEnabled

if ($fancyZonesActive) {
    Write-Host "⚠️  FancyZones erkannt - Verwende robuste Positionierung" -ForegroundColor Yellow
    
    # Option A: Deaktivieren (AGGRESSIVE)
    # $fzBackup = Disable-FancyZones
    
    # Option B: Bypass via Flags (CONSERVATIVE)
    $useRobustMode = $true
}

foreach ($window in $windows) {
    if ($useRobustMode) {
        Set-WindowPosition-Robust -Handle $window.Handle -X $x -Y $y -W $w -H $h
    }
    else {
        Set-WindowPosition -Handle $window.Handle -X $x -Y $y -W $w -H $h
    }
}

# if ($fzBackup) { Enable-FancyZones $fzBackup }
```

---

## 📊 **Testing Strategy**

### **Test 1: Baseline**
```powershell
# FancyZones deaktiviert
.\StartMyDay.ps1 -EnvType office
# Erwartung: 100% Erfolgsrate
```

### **Test 2: FancyZones aktiv + Standard-Code**
```powershell
# FancyZones aktiviert
.\StartMyDay.ps1 -EnvType office
# Erwartung: Fenster werden von FancyZones überschrieben
```

### **Test 3: FancyZones aktiv + Neue Strategie**
```powershell
# FancyZones aktiviert + Robuste Positionierung
.\StartMyDay.ps1 -EnvType office
# Erwartung: 100% Erfolgsrate trotz FancyZones
```

---

## ⚡ **Quick Fix (Sofort umsetzbar)**

### **Minimal Invasive Solution:**

```powershell
# In Set-WindowPosition, ersetze:
[void][Win32]::MoveWindow($Handle, $X, $Y, $Width, $Height, $true)

# Mit:
# Mehrfach-Positionierung als Workaround
for ($retry = 0; $retry -lt 3; $retry++) {
    [void][Win32]::MoveWindow($Handle, $X, $Y, $Width, $Height, $true)
    Start-Sleep -Milliseconds 150
    
    # Validiere Position
    $rect = New-Object Win32+RECT
    [Win32]::GetWindowRect($Handle, [ref]$rect) | Out-Null
    
    $actualX = $rect.Left
    $actualY = $rect.Top
    
    # Toleranz von 10 Pixeln
    if ([Math]::Abs($actualX - $X) -lt 10 -and [Math]::Abs($actualY - $Y) -lt 10) {
        # Erfolg!
        break
    }
    
    if ($retry -eq 2) {
        Write-Warning "FancyZones überschreibt Position für dieses Fenster"
    }
}
```

---

## 🎯 **Empfehlung für SHU**

### **Kurzfristig (HEUTE):**
1. ✅ Implementiere "Quick Fix" mit Mehrfach-Positionierung
2. ✅ Teste mit FancyZones enabled
3. ✅ Falls erfolgreich: Deployment

### **Mittelfristig (DIESE WOCHE):**
1. 🔄 Erweitere Win32-API mit `SetWindowPos` und Flags
2. 🔄 Implementiere FancyZones-Detection
3. 🔄 Robuste Positionierung mit Style-Manipulation

### **Langfristig (OPTIONAL):**
1. ⏳ PowerToys Settings-Integration
2. ⏳ FancyZones-Zones exportieren und mit windowconfig.json synchronisieren
3. ⏳ PowerToys als "Partner" statt "Gegner" nutzen

---

## 🤔 **Alternative: FancyZones nutzen statt umgehen**

### **Paradigmenwechsel:**
Statt gegen FancyZones zu kämpfen, könnten wir es **nutzen**:

```json
// FancyZones Zones Layout exportieren
// Unsere Apps den richtigen Zones zuordnen
// Let FancyZones do the positioning FOR us
```

**Vorteile:**
- Keine Konflikte mehr
- FancyZones Snap-Features nutzbar
- Integration mit PowerToys Ecosystem

**Nachteile:**
- Weniger flexible Positionierung
- Abhängigkeit von PowerToys
- Migration von windowconfig.json zu FancyZones-Format

---

*Welchen Ansatz möchtest du verfolgen?*

1. ⚡ Quick Fix (sofort testbar)
2. 🔧 Vollständige Robuste Implementation
3. 🤝 FancyZones Integration
4. ❌ FancyZones temporär deaktivieren
