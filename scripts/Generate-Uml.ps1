<#
.SYNOPSIS
Generates PlantUML source and rendered UML diagrams from the C++ codebase.

.DESCRIPTION
Runs clang-uml against the project's compile_commands.json and then renders the
generated PlantUML files with either a native PlantUML executable or plantuml.jar.
Manually maintained runtime and build-target diagrams from docs/uml/manual are
copied into the generated output before rendering.

.PARAMETER Diagram
One or more diagram names from .clang-uml or docs/uml/manual. The default value
generates all diagrams.

.PARAMETER Format
Rendered output format. Supported values are svg and png; svg is the default.

.PARAMETER BuildDir
CMake build directory containing compile_commands.json.

.PARAMETER ClangUmlPath
Optional explicit path to clang-uml.exe.

.PARAMETER PlantUmlPath
Optional explicit path to plantuml.exe or plantuml.jar.

.PARAMETER NoRender
Generates only .puml files and skips PlantUML rendering.

.EXAMPLE
.\scripts\Generate-Uml.ps1

.EXAMPLE
.\scripts\Generate-Uml.ps1 -Diagram server_transport_classes -Format png
#>
param(
    [string[]]$Diagram = @(),
    [ValidateSet("svg", "png")]
    [string]$Format = "svg",
    [string]$BuildDir = "",
    [string]$ClangUmlPath = "",
    [string]$PlantUmlPath = "",
    [switch]$NoRender
)

$ErrorActionPreference = "Stop"

$workspace = Split-Path -Parent $PSScriptRoot
$configPath = Join-Path $workspace ".clang-uml"
$outputDir = Join-Path $workspace "docs\uml\generated"
$manualSourceDir = Join-Path $workspace "docs\uml\manual"
$defaultBuildDir = Join-Path $workspace "build\msvc-debug"
$resolvedBuildDir = if ($BuildDir) {
    $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($BuildDir)
} else {
    $defaultBuildDir
}

function Resolve-ExecutablePath {
    param(
        [string]$ExplicitPath,
        [Parameter(Mandatory)]
        [string[]]$CommandNames,
        [Parameter(Mandatory)]
        [string[]]$FallbackPaths,
        [Parameter(Mandatory)]
        [string]$DisplayName
    )

    if ($ExplicitPath) {
        $candidate = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath(
            $ExplicitPath)
        if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            throw "$DisplayName was not found: $candidate"
        }
        return (Resolve-Path -LiteralPath $candidate).Path
    }

    foreach ($commandName in $CommandNames) {
        $command = Get-Command $commandName -ErrorAction SilentlyContinue
        if ($command) {
            return $command.Source
        }
    }

    foreach ($fallbackPath in $FallbackPaths) {
        if (Test-Path -LiteralPath $fallbackPath -PathType Leaf) {
            return (Resolve-Path -LiteralPath $fallbackPath).Path
        }
    }

    throw "$DisplayName was not found. See docs/UmlDiagrams.md for installation instructions."
}

$manualDiagramFiles = if (Test-Path -LiteralPath $manualSourceDir -PathType Container) {
    @(Get-ChildItem -LiteralPath $manualSourceDir -Filter "*.puml" -File)
} else {
    @()
}
$manualDiagramNames = @($manualDiagramFiles | Select-Object -ExpandProperty BaseName)
$selectedManualDiagramFiles = if ($Diagram.Count -gt 0) {
    @($manualDiagramFiles | Where-Object { $Diagram -contains $_.BaseName })
} else {
    $manualDiagramFiles
}
$clangDiagramNames = if ($Diagram.Count -gt 0) {
    @($Diagram | Where-Object { $manualDiagramNames -notcontains $_ })
} else {
    @()
}
$runClangUml = $Diagram.Count -eq 0 -or $clangDiagramNames.Count -gt 0

New-Item -ItemType Directory -Path $outputDir -Force | Out-Null

if ($runClangUml) {
    if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
        throw "clang-uml configuration was not found: $configPath"
    }

    $compileCommandsPath = Join-Path $resolvedBuildDir "compile_commands.json"
    if (-not (Test-Path -LiteralPath $compileCommandsPath -PathType Leaf)) {
        throw "compile_commands.json was not found in $resolvedBuildDir. Run .\scripts\Build.ps1 -Action configure first."
    }

    $clangUml = Resolve-ExecutablePath `
        -ExplicitPath $ClangUmlPath `
        -CommandNames @("clang-uml.exe", "clang-uml") `
        -FallbackPaths @(
            (Join-Path $workspace ".cache\uml-tools\clang-uml\bin\clang-uml.exe"),
            (Join-Path $env:LOCALAPPDATA "Programs\clang-uml\bin\clang-uml.exe"),
            "C:\Program Files\clang-uml\bin\clang-uml.exe"
        ) `
        -DisplayName "clang-uml"

    $clangArguments = @(
        "--config", $configPath,
        "--compile-database", $resolvedBuildDir,
        "--generator", "plantuml",
        "--progress"
    )
    if ($Diagram.Count -gt 0) {
        $clangArguments += "--diagram-name"
        $clangArguments += $clangDiagramNames
    }

    & $clangUml @clangArguments
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
}

foreach ($manualSource in $selectedManualDiagramFiles) {
    Copy-Item -LiteralPath $manualSource.FullName `
        -Destination (Join-Path $outputDir $manualSource.Name) `
        -Force
}

if ($NoRender) {
    Write-Host "PlantUML sources generated in $outputDir"
    exit 0
}

$plantUml = Resolve-ExecutablePath `
    -ExplicitPath $PlantUmlPath `
    -CommandNames @("plantuml.exe", "plantuml") `
    -FallbackPaths @(
        (Join-Path $workspace ".cache\uml-tools\plantuml\plantuml.exe"),
        (Join-Path $workspace "tools\plantuml\plantuml.exe"),
        (Join-Path $workspace "tools\plantuml\plantuml.jar")
    ) `
    -DisplayName "PlantUML"

$plantUmlSources = if ($Diagram.Count -gt 0) {
    @($Diagram | ForEach-Object { Join-Path $outputDir "$_.puml" })
} else {
    @(Get-ChildItem -LiteralPath $outputDir -Filter "*.puml" -File |
        Select-Object -ExpandProperty FullName)
}

foreach ($source in $plantUmlSources) {
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
        throw "Generated PlantUML source was not found: $source"
    }

    if ([System.IO.Path]::GetExtension($plantUml).Equals(".jar", [StringComparison]::OrdinalIgnoreCase)) {
        $java = (Get-Command java.exe -ErrorAction Stop).Source
        & $java -jar $plantUml --format $Format $source
    } else {
        & $plantUml --format $Format $source
    }
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
}

Write-Host "UML diagrams generated in $outputDir"
