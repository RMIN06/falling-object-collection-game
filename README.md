# Coin Catch

![COIN CATCH in colorful pixel lettering](docs/coin-catch-title.svg)

**A DOS arcade game written in Intel 8088 assembly for the Computer Organization and Assembly Language course.**

Move the bucket, catch coins and gems, and dodge bombs. A round starts with **two minutes** on the clock. The game ends when time runs out or you catch a bomb.

## Screenshots

![DOSBox screenshots of the title screen with team credits, the jungle playfield, and the game-over screen](docs/phase2-preview.png)

## Play

| Screen | Key | Action |
|---|---|---|
| Title | **Enter** | Start a round |
| Gameplay | **Left / Right Arrow** | Move the bucket |
| Gameplay | **P** | Pause or resume |
| Game over | **Enter** | Play again |
| Game over | **Esc** | Return to DOS |

The small coin scores **5 points**, the gold coin scores **10**, and the diamond scores **15**. A bomb ends the round immediately.

## Build and run

From the repository root, run the Windows PowerShell build script with NASM on your PATH.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/build.ps1
```

The script assembles `src/game.asm`, which includes the other five assembly files, and copies the artwork. To use a NASM installation outside your PATH, pass `-Nasm "C:\path\to\nasm.exe"`.

Mount the `build` folder in DOSBox. Replace the example path with your local path.

```dos
mount c "D:\path\to\falling-object-collection-game\build"
c:
game.com
```

Keep **GAME.COM**, **COINART.DAT**, **MENU.DAT**, and **FIELD.DAT** together. The repository includes all three converted artwork files.

If you already have DOS NASM in your mounted folder, copy all six `.asm` files and the three `.DAT` files there. Then build and run from the DOSBox prompt.

```dos
nasm game.asm -f bin -o game.com
game.com
```

The Windows build also exports a standalone `build/game.asm`. For a one-file source copy, use that file with the same DOSBox commands and the three `.DAT` files.

For submission, include the six `.asm` files in `src/`, `tools/build.ps1`, and the three `.DAT` files in `docs/`. The build script uses these paths to assemble the complete game.

## Graphics

The graphics use the course book’s **320 × 200 video mode** and a **16-color** palette. The backgrounds are converted directly to 320 × 200. Each sprite occupies a **24 × 24 pixel** area, equal to three by three 8-pixel character cells.

The original PNG and JPEG artwork is in `docs/`. If you replace it, regenerate the DOS data files with **Python and Pillow 13**, then rebuild.

```powershell
python tools/build_art.py
powershell -NoProfile -ExecutionPolicy Bypass -File tools/build.ps1
```

## Repository layout

| Path | Contents |
|---|---|
| `src/game.asm` | Entry point, round flow, and exit |
| `src/data.asm` | Screen text, artwork buffers, and game state |
| `src/graphics.asm` | Artwork loading, drawing, and sprite restoration |
| `src/input.asm` | Keyboard input, BIOS timer interrupts, and start prompt blinking |
| `src/gameplay.asm` | Countdown, movement, falling objects, collision, and pause |
| `src/screens.asm` | Title, HUD, and game-over screens |
| `docs/COINART.DAT`, `MENU.DAT`, `FIELD.DAT` | Converted sprites, font, and backgrounds |
| `tools/build.ps1` | Builds the DOS program and copies artwork |
| `docs/PROJECT_SPEC.md` | Course requirements |
| `docs/PHASE1_PLAN.md` | Phase 1 checklist |
| `tools/build_art.py` | Artwork converter |
| `tools/check_rules.sh` | Assembly instruction checker |
| `build/` | Local executable and listing |

## Team

| Student | Roll number |
|---|---|
| **Muhammad Ibrahim** | `25L-0716` |
| **Muhammad Hassaan Sajid** | `25L-2555` |
