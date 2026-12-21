# test/run.ps1 - Run all tests on Vim, and on Neovim if it is installed.
# Usage: powershell -File test/run.ps1
# Exits with a non-zero status if any test fails.

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
$status = 0

if (Get-Command vim -ErrorAction SilentlyContinue) {
    & vim -N -u NONE -i NONE -es -S test/run.vim
    if ($LASTEXITCODE -ne 0) { $status = 1 }
} else {
    Write-Output 'Vim not found: Vim is untested.'
    $status = 1
}

if (Get-Command nvim -ErrorAction SilentlyContinue) {
    & nvim -u NONE -i NONE -es -S test/run.vim
    if ($LASTEXITCODE -ne 0) { $status = 1 }
} else {
    Write-Output 'Neovim not found: Neovim is untested.'
}

exit $status
