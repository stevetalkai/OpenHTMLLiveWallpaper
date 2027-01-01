param(
    [string]$File = (Join-Path (Split-Path -Parent $PSScriptRoot) 'dist/OpenHTMLLiveWallpaper-win-x64.exe'),
    [switch]$CheckDesktop
)
$ErrorActionPreference = "Stop"
$mode = if ($CheckDesktop) { '--desktop-test' } else { '--self-test' }
$program = Get-Item -LiteralPath $File
Get-FileHash -LiteralPath $program.FullName -Algorithm SHA256 | Format-List
$process = Start-Process -FilePath $program.FullName -PassThru -ArgumentList $mode
if (-not $process.WaitForExit(110000)) {
    Stop-Process -Id $process.Id -Force
    throw 'Player test timed out.'
}
$reason = @{
    10='Import or persistence failed'
    11='WebView2 initialization or offline load failed'
    12='No animation detected'
    13='Pause failed'
    14='Missing image was accepted'
    15='Explorer desktop is unavailable'
    16='Desktop attachment failed'
    17='Folder or ZIP playback failed'
}
$code = $process.ExitCode
if ($code -ne 0) { throw "Player exit code $code. $($reason[$code])" }
Write-Host "Passed $mode"
