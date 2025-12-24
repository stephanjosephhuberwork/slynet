$computerName = "SLY-NB0018"
$namespace = "root\WMI"
$wmiClass = "MSAcpi_ThermalZoneTemperature"
$wmiProperty = "CurrentTemperature"
$temperature = Get-WmiObject -Class $wmiClass -Namespace $namespace -ComputerName $computerName | Select -ExpandProperty $wmiProperty

// Berechne den Durchschnitt der Temperaturen
$temperatureAvg = array_sum($temperature) / count($temperature);

// Konvertiere Temperatur von Fahrenheit in Celsius
$temperatureCelsius = ($temperatureAvg - 32) * 5/9;

// Runde die Temperatur auf eine Dezimalstelle
$temperatureCelsius = round($temperatureCelsius, 1);

// Gib die Temperatur aus
echo "Die CPU-Temperatur beträgt: " . $temperatureCelsius . "°C";
