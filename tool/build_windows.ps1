<#
.SYNOPSIS
Gera o instalador Windows do Detium em build\dist.

.DESCRIPTION
Executa `flutter build windows --release` e compila o instalador Inno Setup
packaging\windows\detium.iss, produzindo:
  build\dist\Detium-<versão>-windows-setup.exe

Requer host Windows, Flutter com toolchain Windows (Visual Studio com workload
de desenvolvimento desktop C++) e Inno Setup 6.3 ou superior.

.PARAMETER SkipBuild
Reaproveita o último bundle em build\windows\x64\runner\Release.

.PARAMETER OutputDir
Diretório de saída dos artefatos (padrão: build\dist).

.PARAMETER Iscc
Caminho do ISCC.exe ou da pasta de instalação do Inno Setup.

.EXAMPLE
.\tool\build_windows.ps1
.\tool\build_windows.ps1 -SkipBuild
.\tool\build_windows.ps1 -OutputDir C:\entrega
#>
[CmdletBinding()]
param(
  [switch]$SkipBuild,
  [string]$OutputDir = "",
  [string]$Iscc = ""
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

if ([System.Environment]::OSVersion.Platform -ne [System.PlatformID]::Win32NT) {
  throw "O build para Windows precisa ser executado em um host Windows com Flutter, Visual Studio e Inno Setup."
}

$RootDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Set-Location $RootDir

$PubspecPath = Join-Path $RootDir "pubspec.yaml"
$Pubspec = Get-Content -LiteralPath $PubspecPath -Raw
if ($Pubspec -notmatch "(?m)^version:\s*([0-9]+(?:\.[0-9]+){1,2})(?:\+([0-9]+))?") {
  throw "Não foi possível ler a versão em pubspec.yaml."
}
$Version = $Matches[1]
$BuildNumber = if ($Matches.ContainsKey(2) -and
    -not [string]::IsNullOrEmpty($Matches[2])) {
  $Matches[2]
} else {
  "0"
}
$VersionParts = @($Version.Split("."))
while ($VersionParts.Count -lt 3) {
  $VersionParts += "0"
}
$VersionQuad = "$($VersionParts[0]).$($VersionParts[1]).$($VersionParts[2]).$BuildNumber"

if ([string]::IsNullOrWhiteSpace($OutputDir)) {
  $OutputDir = Join-Path $RootDir "build\dist"
} else {
  $OutputDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDir)
}
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

if (-not $SkipBuild) {
  $Flutter = Get-Command flutter -ErrorAction SilentlyContinue
  if (-not $Flutter) {
    throw "Flutter não encontrado no PATH."
  }
  & $Flutter.Source pub get
  if ($LASTEXITCODE -ne 0) {
    throw "flutter pub get falhou."
  }
  & $Flutter.Source build windows --release
  if ($LASTEXITCODE -ne 0) {
    throw "flutter build windows --release falhou."
  }
}

$ReleaseDir = Join-Path $RootDir "build\windows\x64\runner\Release"
if (-not (Test-Path -LiteralPath (Join-Path $ReleaseDir "detium.exe") -PathType Leaf)) {
  throw "Bundle Windows release ausente em $ReleaseDir. Rode sem -SkipBuild."
}

if (-not [string]::IsNullOrWhiteSpace($Iscc) -and (Test-Path -LiteralPath $Iscc -PathType Container)) {
  $Iscc = Join-Path $Iscc "ISCC.exe"
}

$Candidates = @()
if (-not [string]::IsNullOrWhiteSpace($Iscc)) {
  $Candidates += $Iscc
}
$EnvIscc = [Environment]::GetEnvironmentVariable("ISCC")
if (-not [string]::IsNullOrWhiteSpace($EnvIscc)) {
  $Candidates += $EnvIscc
}
$IsccCommand = Get-Command "ISCC.exe" -ErrorAction SilentlyContinue
if ($IsccCommand) {
  $Candidates += $IsccCommand.Source
}
$ProgramFilesX86 = [Environment]::GetEnvironmentVariable("ProgramFiles(x86)")
$ProgramFiles = [Environment]::GetEnvironmentVariable("ProgramFiles")
if (-not [string]::IsNullOrWhiteSpace($ProgramFilesX86)) {
  $Candidates += Join-Path $ProgramFilesX86 "Inno Setup 6\ISCC.exe"
  $Candidates += Join-Path $ProgramFilesX86 "Inno Setup 7\ISCC.exe"
}
if (-not [string]::IsNullOrWhiteSpace($ProgramFiles)) {
  $Candidates += Join-Path $ProgramFiles "Inno Setup 6\ISCC.exe"
  $Candidates += Join-Path $ProgramFiles "Inno Setup 7\ISCC.exe"
}

$IsccPath = $null
foreach ($Candidate in $Candidates) {
  if (-not [string]::IsNullOrWhiteSpace($Candidate) -and
      (Test-Path -LiteralPath $Candidate -PathType Leaf)) {
    $IsccPath = (Resolve-Path -LiteralPath $Candidate).Path
    break
  }
}
if (-not $IsccPath) {
  throw "ISCC.exe não encontrado. Instale o Inno Setup 6.3+ ou informe -Iscc CAMINHO\ISCC.exe."
}

$ScriptPath = Join-Path $RootDir "packaging\windows\detium.iss"
$IsccArgs = @(
  "/DAppVersion=$Version"
  "/DVersionQuad=$VersionQuad"
  "/DSourceDir=$ReleaseDir"
  "/DOutputDir=$OutputDir"
  $ScriptPath
)
& $IsccPath @IsccArgs
if ($LASTEXITCODE -ne 0) {
  throw "ISCC falhou ao compilar o instalador."
}

$Artifact = Join-Path $OutputDir "Detium-$Version-windows-setup.exe"
if (-not (Test-Path -LiteralPath $Artifact -PathType Leaf)) {
  throw "Instalador não foi gerado em $Artifact."
}
$ArtifactItem = Get-Item -LiteralPath $Artifact
$Sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $Artifact).Hash.ToLowerInvariant()
Write-Host ("Instalador gerado: {0} ({1:N1} MB)" -f $Artifact, ($ArtifactItem.Length / 1MB))
Write-Host ("SHA-256: {0}" -f $Sha256)
