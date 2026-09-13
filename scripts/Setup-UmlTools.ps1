<#
.SYNOPSIS
Downloads project-local clang-uml and PlantUML tools for Windows.

.DESCRIPTION
Installs clang-uml and extracts the native PlantUML distribution under
.cache/uml-tools. No Java or separate Graphviz installation is required.

.PARAMETER ClangUmlVersion
clang-uml release version to install.

.PARAMETER PlantUmlVersion
PlantUML release version to install.

.PARAMETER Force
Downloads and installs the selected versions even when usable binaries exist.
#>
param(
    [string]$ClangUmlVersion = "0.6.3",
    [string]$PlantUmlVersion = "1.2026.8",
    [switch]$Force
)

$ErrorActionPreference = "Stop"

$workspace = Split-Path -Parent $PSScriptRoot
$toolRoot = Join-Path $workspace ".cache\uml-tools"
$clangInstallDir = Join-Path $toolRoot "clang-uml"
$clangExecutable = Join-Path $clangInstallDir "bin\clang-uml.exe"
$plantUmlDir = Join-Path $toolRoot "plantuml"
$plantUmlExecutable = Join-Path $plantUmlDir "plantuml.exe"

New-Item -ItemType Directory -Path $toolRoot -Force | Out-Null

if ($Force -or -not (Test-Path -LiteralPath $clangExecutable -PathType Leaf)) {
    $clangInstallerName = "clang-uml-$ClangUmlVersion-win64.exe"
    $clangInstaller = Join-Path $toolRoot $clangInstallerName
    $clangDownloadUrl =
        "https://github.com/bkryza/clang-uml/releases/download/$ClangUmlVersion/$clangInstallerName"

    Write-Host "Downloading clang-uml $ClangUmlVersion..."
    Invoke-WebRequest -Uri $clangDownloadUrl -OutFile $clangInstaller

    Write-Host "Installing clang-uml under $clangInstallDir..."
    $process = Start-Process `
        -FilePath $clangInstaller `
        -ArgumentList @("/S", "/D=$clangInstallDir") `
        -WindowStyle Hidden `
        -Wait `
        -PassThru
    if ($process.ExitCode -ne 0) {
        throw "clang-uml installer failed with exit code $($process.ExitCode)."
    }
}

if ($Force -or -not (Test-Path -LiteralPath $plantUmlExecutable -PathType Leaf)) {
    $plantUmlArchiveName = "native-plantuml-windows-amd64-$PlantUmlVersion.zip"
    $plantUmlArchive = Join-Path $toolRoot $plantUmlArchiveName
    $plantUmlDownloadUrl =
        "https://github.com/plantuml/plantuml/releases/download/v$PlantUmlVersion/$plantUmlArchiveName"

    Write-Host "Downloading PlantUML $PlantUmlVersion..."
    Invoke-WebRequest -Uri $plantUmlDownloadUrl -OutFile $plantUmlArchive

    Write-Host "Extracting PlantUML under $plantUmlDir..."
    New-Item -ItemType Directory -Path $plantUmlDir -Force | Out-Null
    Expand-Archive -LiteralPath $plantUmlArchive -DestinationPath $plantUmlDir -Force
}

if (-not (Test-Path -LiteralPath $clangExecutable -PathType Leaf)) {
    throw "clang-uml executable was not created: $clangExecutable"
}
if (-not (Test-Path -LiteralPath $plantUmlExecutable -PathType Leaf)) {
    throw "PlantUML executable was not created: $plantUmlExecutable"
}

& $clangExecutable --version
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}
& $plantUmlExecutable -version
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

Write-Host "UML tools are ready. Run .\scripts\Generate-Uml.ps1 from the project root."
