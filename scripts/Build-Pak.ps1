# Build a client-only ledge animation override from the locally installed DRG Pak.
#Requires -Version 7.4
[CmdletBinding()]
param(
    [string]$StockPak,
    [string]$UnrealPak = "$env:ProgramFiles/Epic Games/UE_4.27/Engine/Binaries/Win64/UnrealPak.exe",
    [string]$UAssetApiDll,
    [string]$BuildRoot
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent # Mod checkout.
$version = '1.0.0' # Public release version.
$asset = 'FSD/Content/Character/States/UAS_LedgeClimb' # Shared climb animation settings.
$dist = Join-Path $root 'dist' # Player-facing artifacts.
if (!$BuildRoot) { $BuildRoot = Join-Path $root 'build' }
$work = Join-Path $BuildRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff') # Fresh input and packing directories.
$null = New-Item -ItemType Directory -Path $work,$dist -Force
Get-Process -Name 'FSD*','UE4Editor*','Unreal*','ShaderCompileWorker*','CrashReportClient*' -ErrorAction SilentlyContinue |
    Select-Object ProcessName,Id,Path | ConvertTo-Json -AsArray | Set-Content "$work/preexisting.json"

# Record each tool invocation and show its full diagnostic on failure.
function Invoke-PakTool([string]$Step, [string[]]$Options) {
    $log = Join-Path $work "$Step.log"
    & $UnrealPak @Options '-abslog=NUL' *> $log
    if ($LASTEXITCODE) { throw (Get-Content -Raw -LiteralPath $log) }
}

if (!$StockPak) {
    $steam = 'HKLM:/SOFTWARE/Microsoft/Windows/CurrentVersion/Uninstall/Steam App 548430'
    $install = Get-ItemPropertyValue -LiteralPath $steam -Name InstallLocation
    $StockPak = Join-Path $install 'FSD/Content/Paks/FSD-WindowsNoEditor.pak'
}
if (!$UAssetApiDll) {
    $api = Join-Path $BuildRoot 'UAssetAPI-1.1.0'
    $UAssetApiDll = Join-Path $api 'UAssetAPI.dll'
    if (!(Test-Path -LiteralPath $UAssetApiDll)) {
        $url = 'https://github.com/atenfyr/UAssetAPI/releases/download/v1.1.0/UAssetAPI-v1.1.0.zip'
        Invoke-WebRequest $url -OutFile "$work/api.zip"
        Expand-Archive -LiteralPath "$work/api.zip" -DestinationPath $api -Force
    }
}
Add-Type -LiteralPath $UAssetApiDll
$engine = [UAssetAPI.UnrealTypes.EngineVersion]::VER_UE4_27 # DRG asset format.
Invoke-PakTool 'extract' @($StockPak, '-Extract', "$work/stock", "-Filter=$asset.*")
$settings = [UAssetAPI.UAsset]::new("$work/stock/$asset.uasset", $engine)
$properties = $settings.Exports[0].Data
$firstPerson = @($properties | Where-Object { $_.Name.ToString() -in 'BeginFP','EndFP' })
$thirdPerson = $properties | Where-Object { $_.Name.ToString() -eq 'BeginTP' }
if ($firstPerson.Count -ne 2 -or !$thirdPerson) { throw 'Unexpected UAS_LedgeClimb layout.' }

# Clear both references so ending the action cannot restart the hand animation.
foreach ($property in $firstPerson) {
    $property.Value = [UAssetAPI.UnrealTypes.FPackageIndex]::new(0)
}
$staged = Join-Path $work 'payload'
$null = New-Item -ItemType Directory -Path $staged
$settings.Write("$staged/UAS_LedgeClimb.uasset")
$check = [UAssetAPI.UAsset]::new("$staged/UAS_LedgeClimb.uasset", $engine)
foreach ($property in $check.Exports[0].Data) {
    $key = $property.Name.ToString()
    if ($key -in 'BeginFP','EndFP' -and $property.Value.Index -ne 0) { throw "Unexpected $key animation." }
    if ($key -eq 'BeginTP' -and $property.Value.Index -ne $thirdPerson.Value.Index) { throw 'Third-person assignment changed.' }
}

# Keep the stock package path. No registry, new actors or runtime plugin are needed.
$response = Join-Path $work 'pack.txt'
@('uasset','uexp') | ForEach-Object {
    '"{0}/UAS_LedgeClimb.{1}" "../../../{2}.{1}"' -f $staged,$_, $asset
} | Set-Content -LiteralPath $response -Encoding utf8NoBOM
$pak = Join-Path $dist 'NoLedgeGrabAnimation_P.pak'
Invoke-PakTool 'pack' @($pak,"-Create=$response")
Invoke-PakTool 'verify' @($pak,'-Verify')
Invoke-PakTool 'list' @($pak,'-List')
if (!(Select-String -LiteralPath "$work/verify.log" -SimpleMatch 'healthy, 2 files checked.' -Quiet)) {
    throw "Check the Pak verification log in $work."
}
$zip = Join-Path $dist "NoLedgeGrabAnimation-$version.zip"
Compress-Archive -LiteralPath $pak,"$root/LICENSE" -DestinationPath $zip -Force
Get-FileHash -LiteralPath $pak,$zip
