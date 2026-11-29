param([string]$Nasm = 'nasm')

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Push-Location -LiteralPath $root
try {
    New-Item -ItemType Directory -Path build -Force | Out-Null
    $sources = 'game.asm', 'data.asm', 'graphics.asm', 'input.asm', 'gameplay.asm', 'screens.asm'
    $sections = foreach ($source in $sources) {
        Get-Content -LiteralPath (Join-Path 'src' $source) -Raw
    }
    Set-Content -LiteralPath 'build/game-all.asm' -Encoding ascii -Value ($sections -join "`r`n")

    & $Nasm -Werror build/game-all.asm -o build/game.com -l build/game.lst
    if ($LASTEXITCODE -ne 0) {
        throw "NASM failed with exit code $LASTEXITCODE."
    }

    Copy-Item -LiteralPath 'docs/COINART.DAT', 'docs/MENU.DAT', 'docs/FIELD.DAT' -Destination build
    Write-Output 'Built build/game.com and copied the three artwork files.'
} finally {
    Pop-Location
}
