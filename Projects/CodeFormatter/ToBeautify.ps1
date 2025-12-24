#V1.0 / 25.05.2023, sha: Script to download files from Fileshare
#V1.1 / 25.05.2023, sha, shu: Allow to receive parameters from RMM
#V1.2 / 07.06.2023, shu: More explicit parameter names

#Variables
param(
	[Parameter(Mandatory=$true)][string] $a_WebServerPath, 
	[Parameter(Mandatory=$true)][string] $b_InstallerFileName, 
	[Parameter(Mandatory=$true)][string] $c_LocalRepositoryPath
)

#V1.0 / 25.05.2023, sha: Script to download files from Fileshare
#V1.1 / 25.05.2023, sha, shu: Allow to receive parameters from RMM

#Variables

#Script, do not change from here

$WebServerPath = $a_WebServerPath
$InstallerFileName = $b_InstallerFileName
$LocalRepositoryPath = $c_LocalRepositoryPath

#Create Folder for file storage
#Write-Host -ForegroundColor Yellow "Checking if Folder for file exists"
if (!(Test-Path -Path $LocalRepositoryPath)) {
	Write-Host -ForegroundColor Yellow "Folder does not exist. Creating $LocalRepositoryPath"
	New-Item -ItemType Directory -Path $LocalRepositoryPath
}
else {
	Write-Host -ForegroundColor Yellow "Folder $LocalRepositoryPath already exists. Skip folder creation"
}

#Download all files in folder and subfolders
try
{
    Write-Host -ForegroundColor Yellow "Downloading files from $WebServerPath to $LocalRepositoryPath"
    $webFiles = Get-ChildItem $WebServerPath -Recurse -File
    foreach ($file in $webFiles) {
    $destination = Join-Path $LocalRepositoryPath $file.FullName.Replace($WebServerPath,'')
    if (!(Test-Path -Path $destination)) {
    $directory = Split-Path $destination -Parent
    if (!(Test-Path -Path $directory)) {
    New-Item -ItemType Directory -Path $directory
}
try {
    Invoke-WebRequest -Uri $file.FullName -OutFile $destination
    Write-Host -ForegroundColor Green "File downloaded: $file"
} catch {
    Write-Host -ForegroundColor Yellow "File download failed for $file: "$error[0]""
}
} else {
    Write-Host -ForegroundColor Yellow "File already exists: $file"
}
}
} catch {
    Write-Host -ForegroundColor Yellow "File download failed: "$error[0]""
}