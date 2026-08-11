$ErrorActionPreference = "Stop"
$workspaceRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
if (-not $env:JULIA_DEPOT_PATH) {
    $env:JULIA_DEPOT_PATH = Join-Path $workspaceRoot ".aimora/cache/julia"
}
& julia --startup-file=no (Join-Path $workspaceRoot "bin/aimora-open.jl") @args
exit $LASTEXITCODE
