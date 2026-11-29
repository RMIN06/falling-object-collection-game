![Coin Catch — an 8088 assembly game built for DOS](docs/coin-catch-banner.png)

# Coin Catch

**A DOS arcade game written in Intel 8088 assembly for the Computer Organization and Assembly Language course.**

Move the bucket, catch coins and gems, and dodge bombs. A round starts with **two minutes** on the clock. The game ends when time runs out or you catch a bomb.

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

From the repository root, assemble with NASM and put the converted artwork alongside the program.

```powershell
nasm src/game.asm -o build/game.com -l build/game.lst
Copy-Item docs/COINART.DAT build/
```

Mount the `build` folder in DOSBox. Replace the example path with your local path.

```dos
mount c "D:\path\to\falling-object-collection-game\build"
c:
game.com
```

Keep **GAME.COM** and **COINART.DAT** together. The repository already includes the converted artwork.

## Graphics

![DOSBox captures of the title screen, jungle playfield, and game over menu](docs/phase2-preview.png)

The graphics use the course book’s **320 × 200 video mode** and a **16-color** palette. The same ribbon and jungle scene frame the title and end menus. Gameplay uses the jungle background, and each object still occupies its original **3 × 3 collision area**.

The original PNG and JPEG artwork is in `docs/`. If you replace it, regenerate the DOS data file with **Python and Pillow 13** and copy it back into the build folder.

```powershell
python tools/build_art.py
Copy-Item docs/COINART.DAT build/
```

## Repository layout

| Path | Contents |
|---|---|
| `src/game.asm` | Graphics, input, timer, collision detection, and screen flow |
| `docs/COINART.DAT` | Converted backgrounds, sprites, and font |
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
