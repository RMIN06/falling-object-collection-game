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

    Copy-Item -LiteralPath 'docs/COINART.DAT', 'docs/MENU.DAT', 'docs/FIELD.DAT' -Destination build
    Write-Output 'Built build/game.com and copied the three artwork files.'
} finally {
    Pop-Location
}
