param(
    [ValidateSet('Stage', 'Cleanup')]
    [string]$Mode = 'Stage'
)

$serviceRoot = (Get-Location).Path
$sharedSourcePath = Join-Path $serviceRoot '..\..\shared'
$sharedTargetPath = Join-Path $serviceRoot 'shared'

if ($Mode -eq 'Cleanup') {
    if (Test-Path $sharedTargetPath) {
        Remove-Item -Path $sharedTargetPath -Recurse -Force
        Write-Host "Removed staged shared package from $sharedTargetPath"
    }

    return
}

if (-not (Test-Path $sharedSourcePath)) {
    throw "Shared source path was not found: $sharedSourcePath"
}

if (Test-Path $sharedTargetPath) {
    Remove-Item -Path $sharedTargetPath -Recurse -Force
}

Copy-Item -Path $sharedSourcePath -Destination $sharedTargetPath -Recurse -Force
Write-Host "Staged shared package into $sharedTargetPath"