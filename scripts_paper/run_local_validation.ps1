# Round 07B-Local-Validation-Support — PowerShell launcher (requires MATLAB on PATH or standard install path).
# S00_validate_paper_contracts is a MATLAB function, NOT a PowerShell cmdlet.

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $RepoRoot "setup_paths.m"))) {
    Write-Host "WARN: setup_paths.m not found at $RepoRoot"
}

function Find-MatlabExe {
    $cmd = Get-Command matlab -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $roots = @(
        "${env:ProgramFiles}\MATLAB",
        "${env:ProgramFiles(x86)}\MATLAB"
    )
    foreach ($r in $roots) {
        if (-not (Test-Path $r)) { continue }
        $found = Get-ChildItem -Path $r -Filter matlab.exe -Recurse -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -First 1
        if ($found) { return $found.FullName }
    }
    return $null
}

$matlab = Find-MatlabExe
if (-not $matlab) {
    Write-Host "ERROR: matlab.exe not found. Run validation inside MATLAB desktop instead."
    Write-Host "See docs/LOCAL_MATLAB_VALIDATION.md"
    exit 1
}

Write-Host "Using MATLAB: $matlab"
Write-Host "Repo root: $RepoRoot"

$batch = @"
cd('$($RepoRoot.Replace('\','/'))');
try, setup_paths; catch, end
cd(fullfile('$($RepoRoot.Replace('\','/'))','scripts_paper'));
RUN_LOCAL_VALIDATION(true);
"@

& $matlab -batch $batch
exit $LASTEXITCODE
