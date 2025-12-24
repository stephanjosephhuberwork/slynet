@echo off
setlocal enabledelayedexpansion

REM Aktuelles Datum im Format JJJJ-MM-TT ermitteln
for /f "tokens=2 delims==" %%I in ('wmic os get localdatetime /value') do set datetime=%%I
set datum=%datetime:~0,4%-%datetime:~4,2%-%datetime:~6,2%

REM Pfad zu ManicTime und Exportverzeichnis definieren
set "MANICTIME=C:\Program Files\ManicTime\Mtc.exe"
set "EXPORTPFAD=C:\Users\shu\OneDrive - SLYNET AG\ManicTimeExport"

REM Computernutzung exportieren
"%MANICTIME%" export ManicTime/ComputerUsage "%EXPORTPFAD%\Computernutzung_%datum%.csv" /fd:%datum% /td:%datum%

REM Anwendungen exportieren
"%MANICTIME%" export ManicTime/Applications "%EXPORTPFAD%\Anwendungen_%datum%.csv" /fd:%datum% /td:%datum%

REM Dokumente exportieren
"%MANICTIME%" export ManicTime/Documents "%EXPORTPFAD%\Dokumente_%datum%.csv" /fd:%datum% /td:%datum%

echo Export abgeschlossen.