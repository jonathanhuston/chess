# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

A CLI chess engine written in the Icon programming language. The engine supports human vs. computer play and computer self-training mode.

## Build and Run

Built with Gcon (`gcon`), an Icon 9.5 implementation; `gcon help` and `gcon doc -text <page>` give its documentation. `gcon build` follows the `link` declaration in the source, so the brain module is not named on the command line:

```bash
gcon build chess.icn        # links brain.icn, writes ./chess
gcon build chessless.icn    # links brainless.icn, writes ./chessless
```

`gcon vet chess.icn` reports likely mistakes, and `gcon run file.icn [args]` runs a program without building it. The sources also build with the older `icont` (`icont -o chess chess.icn engine.icn brain.icn`), which runs about half as fast.

chess.icn and chessless.icn are a few lines each: they link engine.icn and one brain module, and their `main` calls `runchess`. Rebuild both after changing engine.icn.

## Tests

```bash
tests/run.sh         # rule tests, render test, quick perft: about 20 seconds
tests/run.sh full    # the same with deeper perft, minutes
gcon run tests/soak.icn [games]    # random games, checks board and piece sets agree
```

- **tests/rules_test.icn** — castling, en passant, capture and promotion-entry rules, one PASS/FAIL line each. Run it through `tests/run.sh`: its last test reads a move from standard input.
- **tests/perft.icn** — counts legal move sequences from six reference positions and compares them with published figures; also prints CPU time, so it doubles as a move-generation benchmark. `gcon run tests/perft.icn "FEN" depth` counts any position.
- **tests/soak.icn** — plays random legal games and stops if the board array and the piece sets ever disagree.
- **tests/render_test.py** — runs tests/slowbrain.icn (the program with a brain that computes for three seconds) on a pseudo-terminal and checks that the board and move line are on screen before the computer starts thinking, and that a dot is added each second until the reply. Needs python3.

Gcon holds terminal output until the program next reads input or exits, so anything that must be visible during a long computation needs `flush (&output)` first; engine.icn does this in `startthinking` before each `getcomputermove`.

**Thinking indicator.** The game loops wrap `getcomputermove` in `startthinking ()` / `stopthinking ()`, and a brain calls `thinking ()` often while it searches (brain.icn does so at every `negamax` node). `thinking` writes a dot for each second of processor time, so a move line reads `1. e2e4 ...... b8c6`; a move found in under a second shows no dots. Any new search loop must keep calling `thinking ()`, or the dots stop.

Run `tests/run.sh` after any change to engine.icn. Link commands are resolved from the current directory, so run the tests from the repository root (the script does this itself).

Run modes:
- `./chess` — human plays white vs. computer
- `./chess -b` — computer plays white vs. human
- `./chess -c N` — computer trains against itself for N games

Human moves are entered as coordinate pairs (e.g., `e2e4`). Pawn promotion appends the piece letter (e.g., `e7e8Q`). Type `draw` to claim a draw.

## Architecture

**engine.icn** — Core engine containing all game logic, the human-move prompt and the game loops (`runchess` is the entry point; the file declares no `main`, so that it can be linked):
- Board representation: 8x8 array of `squarecontent(squarecolor, squarepiece)` records
- Piece tracking: `pieces` is a list of 6 piece types, each containing sets of `position(file, rank)` for white and black
- Game state flags: `flagrecord(cancastle, enpassant, draw, promotion, origin, dest, counter)` — castling rights use a bitmask where `a=1`, `h=8`, `a+h=9`
- Move generation per piece type (`generateking`, `generaterook`, etc.) with legality checking via `testmove` which copies the board, applies the move, and verifies king safety
- The `check` parameter controls whether move generation validates for check (pass `king` for legal moves, `&null` for attack squares only)

**brain.icn** — AI module using negamax search with alpha-beta pruning at depth 4. Evaluation combines material values (standard centipawn: P=100, N=320, B=330, R=500, Q=900, K=20000) with Michniewski-style piece-square tables for positional knowledge. Move ordering uses MVV-LVA for captures and promotion bonuses. Key procedures: `getcomputermove` (root search), `negamax` (recursive search), `evaluate` (material + PST), `generatemovelist`, `ordermoves`, `allocboard`.

**brainless.icn** — Minimal AI module: plays a random legal move.

**chess.icn** / **chessless.icn** — The two programs: `link engine`, then `link brain` or `link brainless`, and a `main` that calls `runchess`.

## Key Conventions

- Colors: `white=1`, `black=2`, `empty=0`. `othercolor` uses `3 - color`.
- Files a-h map to integers 1-8. Ranks are integers 1-8.
- Pieces: `king=1` through `pawn=6`.
- Back rank computed as `color^3` (white=1, black=8).
- Draw detected at 100 half-moves (50-move rule).
- All source files use tabs for indentation and Icon's semicolon-terminated style.

## Future Enhancements for brain.icn

- **Iterative deepening** — search depth 1, 2, 3, 4 progressively; enables time control and better move ordering
- **Quiescence search** — extend captures past the horizon to avoid tactical blindness
- **Transposition table** — cache evaluated positions to avoid redundant work
- **Opening book** — avoid symmetric shuffling in self-play and play known good openings
- **Endgame king PST** — switch king tables when material is low (centralize the king)
