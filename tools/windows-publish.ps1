param([ValidateSet('win-x64','win-arm64')][string]$Platform = 'win-x64')
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Output = Join-Path $Root "dist/$Platform"
dotnet publish (Join-Path $Root "windows/OpenHTMLLiveWallpaper.csproj") -c Release -r $Platform --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true -o $Output
if ($LASTEXITCODE -ne 0) { throw "Publish failed" }
Copy-Item -LiteralPath (Join-Path $Output "OpenHTMLLiveWallpaper.exe") -Destination (Join-Path $Root "dist/OpenHTMLLiveWallpaper-$Platform.exe") -Force
