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
tests/run.sh         # rule tests, brain tests, command line test, render test, quick perft: about 30 seconds
tests/run.sh full    # the same with deeper perft, a few seconds more
gcon run tests/soak.icn [games]    # random games, checks board and piece sets agree
```

- **tests/rules_test.icn** — castling, en passant, capture and promotion-entry rules, one PASS/FAIL line each. Run it through `tests/run.sh`: its last test reads a move from standard input.
- **tests/brain_test.icn** — twelve positions with the score and best moves found by a plain search (every move scored on its own, full evaluation at every leaf), four and five plies deep. The brain must reach the same score by one of those moves at both depths, and must search five plies by default. Also checks `movedelta` against a full evaluation, and prints the search times, which are the brain's benchmark (four plies: 773 seconds before the speed work, under 2 after; five plies: about 11).
- **tests/cli_test.sh** — runs the real programs with each option, with `-h`, and with wrong options, and checks output, error output and exit status. It tells the depths apart by the opening move: one ply deep the brain plays b1c3, five plies deep e2e4.
- **tests/perft.icn** — counts legal move sequences from six reference positions and compares them with published figures; also prints CPU time, so it doubles as a move-generation benchmark. `gcon run tests/perft.icn "FEN" depth` counts any position.
- **tests/soak.icn** — plays random legal games and stops if the board array and the piece sets ever disagree, or if `king` and `legalmode` generation give different moves for any piece.
- **tests/fen.icn** — `loadfen`, shared by the tests (`link "tests/fen"`).
- **tests/render_test.py** — runs tests/slowbrain.icn (the program with a brain that computes for three seconds) on a pseudo-terminal and checks that the board and move line are on screen before the computer starts thinking, and that a dot is added each second until the reply. Needs python3.

Gcon holds terminal output until the program next reads input or exits, so anything that must be visible during a long computation needs `flush (&output)` first; engine.icn does this in `startthinking` before each `getcomputermove`.

**Thinking indicator.** The game loops wrap `getcomputermove` in `startthinking ()` / `stopthinking ()`, and a brain calls `thinking ()` often while it searches (brain.icn does so at every `negamax` node). `thinking` writes a dot for each second of processor time, so a move line reads `1. e2e4 ...... b8c6`; a move found in under a second shows no dots. Any new search loop must keep calling `thinking ()`, or the dots stop.

Run `tests/run.sh` after any change to engine.icn or brain.icn. A change to the search that is meant to keep its choices must leave tests/brain_test.icn passing unchanged; a change that is meant to alter them (another depth, new evaluation) needs new reference values there, from an independent plain search. Link commands are resolved from the current directory, so run the tests from the repository root (the script does this itself).

Run modes (`./chess -h` prints them):
- `./chess` — human plays white vs. computer
- `./chess -b` (`--black`) — computer plays white vs. human
- `./chess -c N` (`--selfplay N`) — computer plays itself for N games
- `-d N` (`--depth N`) with any of these — the computer searches N plies instead of the default 5
- `./chess -h` (`--help`) — usage

A wrong option prints a one-line reason and a pointer to `-h` on standard error, and exits with status 1.

Human moves are entered as coordinate pairs (e.g., `e2e4`). Pawn promotion appends the piece letter (e.g., `e7e8Q`). Type `draw` to claim a draw.

## Architecture

**engine.icn** — Core engine containing all game logic, the human-move prompt and the game loops (`runchess` is the entry point: it reads the command line with `parseargs` into an `options` record, and prints `showhelp` or starts a game; the file declares no `main`, so that it can be linked):
- Board representation: 8x8 array of `squarecontent(squarecolor, squarepiece)` records
- Piece tracking: `pieces` is a list of 6 piece types, each containing sets of `position(file, rank)` for white and black
- Game state flags: `flagrecord(cancastle, enpassant, draw, promotion, origin, dest, counter)` — castling rights use a bitmask where `a=1`, `h=8`, `a+h=9`
- Move generation per piece type (`generateking`, `generaterook`, etc.) with legality checking via `testmove`, which tries the move on the board array alone, asks `isattacked` whether the king's square is attacked, and takes the move back. Nothing is copied.
- `isattacked (board, x, y, bycolor)` looks outward from a square (pawn and knight squares, then each line to the first piece); `ischeck` is that test on the king's square.
- The `check` parameter of the generators: `&null` gives every square a piece attacks, with no legality test; `king` gives legal moves, testing every one; `safeking` gives legal moves when the caller knows the king is not in check, and then only king moves, pieces leaving a line they share with the king, and en passant captures are tested. `legalmode (board, pieces, flags, color)` returns whichever of `king` and `safeking` applies, and is what a search should pass.
- Squares (`squarecontent`) and `position` records are never changed in place, only replaced, so copies of a position may share them.

**brain.icn** — AI module using negamax search with alpha-beta pruning, `searchdepth` plies deep. `searchdepth` is an engine global: `initializeconstants` sets the default, 5 (a typical move takes about a second, a hard one ten or more), and the `-d` option overrides it. Evaluation combines material values (standard centipawn: P=100, N=320, B=330, R=500, Q=900, K=20000) with Michniewski-style piece-square tables, merged into `squarevalue [color] [piece] [file] [rank]`. The score is carried down the tree: `movedelta` works out what a move changes without making it, so `evaluate` runs once per search, at the root. The last ply (`lastply`) scores each legal move by its delta and never copies the position; higher up, `copystate` makes a cheap copy that shares squares. Move ordering (`orderedmoves`) is MVV-LVA for captures plus a promotion bonus, with the move's squares as tie-break so the order is always the same. `choosemove` returns `[origin, dest, score]` without touching the position; `getcomputermove` plays it. Among equally scored moves the first in that order is chosen.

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
