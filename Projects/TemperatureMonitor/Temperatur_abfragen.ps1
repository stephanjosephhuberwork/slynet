$computer = "."
$namespace = "root\OpenHardwareMonitor"
$class = "Hardware"
$property = "Temperature"

Get-WmiObject -ComputerName $computer -Namespace $namespace -Class $class |
Where-Object { $_.SensorType -eq $property } |
Select-Object Name, @{Name="Value"; Expression={($_.Value / 1000)}}, @{Name="Unit"; Expression={"Celsius"}}