Dim objShell, objFSO, objFile
Dim datetime, datum, MANICTIME, EXPORTPFAD, logFile

' Shell- und FileSystemObject erstellen
Set objShell = CreateObject("WScript.Shell")
Set objFSO = CreateObject("Scripting.FileSystemObject")

' Aktuelles Datum im Format JJJJ-MM-TT ermitteln
datetime = objShell.Exec("wmic os get localdatetime /value").StdOut.ReadAll
datetime = Trim(Split(datetime, "=")(1))
datum = Mid(datetime, 1, 4) & "-" & Mid(datetime, 5, 2) & "-" & Mid(datetime, 7, 2)

' Pfad zu ManicTime und Exportverzeichnis definieren
MANICTIME = "C:\Program Files\ManicTime\Mtc.exe"
EXPORTPFAD = "C:\Users\shu\OneDrive - SLYNET AG\ManicTimeExport"
logFile = "Export_Manic_Time.log"

' Funktion zum Anhängen von Log-Nachrichten
Sub AppendLog(message)
    If Not objFSO.FileExists(logFile) Then
        Set objFile = objFSO.CreateTextFile(logFile, True)
    Else
        Set objFile = objFSO.OpenTextFile(logFile, 8, True)
    End If
    objFile.WriteLine(Now & " - " & message)
    objFile.Close
End Sub

' Computernutzung exportieren
AppendLog("Starte Export der Computernutzung")
objShell.Run """" & MANICTIME & """ export ManicTime/ComputerUsage """ & EXPORTPFAD & "\Computernutzung_" & datum & ".csv"" /fd:" & datum & " /td:" & datum & """", 0, False

' Anwendungen exportieren
AppendLog("Starte Export der Anwendungen")
objShell.Run """" & MANICTIME & """ export ManicTime/Applications """ & EXPORTPFAD & "\Anwendungen_" & datum & ".csv"" /fd:" & datum & " /td:" & datum & """", 0, False

' Dokumente exportieren
AppendLog("Starte Export der Dokumente")
objShell.Run """" & MANICTIME & """ export ManicTime/Documents """ & EXPORTPFAD & "\Dokumente_" & datum & ".csv"" /fd:" & datum & " /td:" & datum & """", 0, False

' Objekte freigeben
Set objShell = Nothing
Set objFSO = Nothing
