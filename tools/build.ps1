param([string]$Nasm = 'nasm')

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Push-Location -LiteralPath $root
try {
    New-Item -ItemType Directory -Path build -Force | Out-Null
    & $Nasm -Werror -I src/ -f bin src/game.asm -o build/game.com -l build/game.lst
    if ($LASTEXITCODE -ne 0) {
        throw "NASM failed with exit code $LASTEXITCODE."
    }

    $entryPoint = Get-Content -LiteralPath 'src/game.asm' -Raw
    $standalone = [regex]::Replace($entryPoint, '(?m)^%include "([a-z]+\.asm)"[ \t]*\r?$', {
        param($include)
        $module = Join-Path 'src' $include.Groups[1].Value
        (Get-Content -LiteralPath $module -Raw).TrimEnd() + "`r`n"
    })
    Set-Content -LiteralPath 'build/game.asm' -Encoding ascii -Value $standalone

    Copy-Item -LiteralPath 'docs/COINART.DAT', 'docs/MENU.DAT', 'docs/FIELD.DAT' -Destination build
    Write-Output 'Built build/game.com and exported standalone source to build/game.asm.'
} finally {
    Pop-Location
}
