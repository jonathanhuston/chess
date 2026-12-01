# chess

A chess program written in [Icon](https://www2.cs.arizona.edu/icon/) and run with [Gcon](https://github.com/phonologus/gcon). You play against the computer, in the terminal or in a window.

<img src="screenshot.png" width="480" alt="The chess window: a board of grey and black squares with hand-drawn pieces, a few moves into a game">

## What it does

- **The rules of chess**: castling, en passant, promotion to any piece, check, checkmate, stalemate and the fifty-move rule. Draws by repetition and by insufficient material are not recognised.
- **A computer opponent** that searches five plies ahead by default (alpha-beta, with material and piece-square evaluation). A typical move takes about a second; you can set the depth yourself.
- **Two ways to play**: typed moves in the terminal, or a window where you drag the pieces.
- **Self-play**, where the computer plays both sides.

## Getting it running

You need [Gcon](https://github.com/phonologus/gcon) installed, with `gcon` on your `PATH`. The program is developed on macOS; the window uses Gcon's display server, which is Cocoa there.

```sh
git clone https://github.com/jonathanhuston/chess.git
cd chess
gcon build chess.icn
./chess
```

The repository also holds `chess` and `chessless` already built, but a program built by Gcon is not a standalone binary: it needs Gcon, and it remembers where Gcon was on the machine that built it. Build your own.

## Playing in the terminal

```sh
./chess
```

The board is printed with White at the bottom, capitals for White and lower case for Black:

```text
8 rnbqkbnr
7 pppppppp
6 ........
5 ........
4 ....P...
3 ........
2 PPPP.PPP
1 RNBQKBNR

  abcdefgh

1. e2e4 b8c6
```

- Enter a move as its two squares: `e2e4`.
- To promote, add the piece: `e7e8Q` (`Q`, `R`, `N` or `B`).
- To castle, move the king two squares: `e1g1`.
- Type `draw` to end the game as a draw.

While the computer thinks, it prints a dot for each second.

## Playing in a window

```sh
./chess -g
```

- Drag a piece to move it, or click it and then click the square it should go to. A piece dropped where it cannot go returns to its square.
- When a pawn reaches the last rank, click the piece it should become.
- The title bar says whose turn it is, when you are in check, and how the game ended.
- Press `n` for a new game and `q` to quit.

With `-m`, the squares a piece may go to are marked when you pick it up, and the computer's last move is framed:

```sh
./chess -g -m
```

Gcon draws an image one pixel to the point, so on a Retina display the pieces look slightly soft. Setting `ICONSDL_SCALE=1` makes a point one device pixel, and the program then draws everything at twice the size from larger images:

```sh
ICONSDL_SCALE=1 ./chess -g
```

That is sharp on a Retina display and twice as large on an ordinary one.

## Options

| Option | |
|---|---|
| (none) | you play White, in the terminal |
| `-b`, `--black` | you play Black, and the computer moves first |
| `-g`, `--gui` | play in a window |
| `-m`, `--marks` | with `-g`: mark where a picked-up piece may go, and frame the computer's last move |
| `-c N`, `--selfplay N` | the computer plays itself for N games, in the terminal |
| `-d N`, `--depth N` | search N plies ahead instead of 5; each extra ply takes several times as long |
| `-h`, `--help` | show the options |

`-b` and `-d` work in the terminal and in the window. From the opening position, the computer's first move takes about 0.1 seconds at depth 4, under a second at depth 5, and 7 to 8 seconds at depth 6.

## chessless

The program began as a "brainless" engine that knew the rules and moved at random. That opponent is still here:

```sh
gcon build chessless.icn
./chessless
```

`chessless` is the same program, window included, with the random mover in place of the search. It accepts `-d` and ignores it.

## How it is put together

| File | |
|---|---|
| `engine.icn` | the rules, move generation, the terminal interface and the command line |
| `brain.icn` | the computer opponent: search and evaluation |
| `brainless.icn` | the random opponent |
| `gui.icn` | the window |
| `chess.icn`, `chessless.icn` | the two programs: each links the engine, one opponent and the window |
| `images/` | the piece images, at the two sizes the window draws them |
| `tools/makeimages.sh` | makes `images/` from full-size artwork (needs macOS `sips`) |
| `tests/` | the tests |

Gcon cannot scale an image, so the pieces are stored at the sizes they are drawn.

`CLAUDE.md` describes the internals in more detail.

## Tests

```sh
tests/run.sh
```

This takes about 30 seconds and needs `python3` as well as Gcon. It runs:

- **rule tests** for castling, en passant, captures and promotion;
- **perft**, which counts the legal move sequences from six reference positions and compares the counts with published figures (`tests/run.sh full` goes deeper);
- **brain tests**, which check the search against a plain reference search on twelve positions, four and five plies deep;
- **command line tests** of every option and every kind of mistake;
- **window tests**, which drive the interface on a hidden canvas, so no window appears;
- **a terminal test** that the board is shown before the computer starts to think.

`gcon run tests/soak.icn 200` plays 200 random games and checks the engine's bookkeeping after every move.

## History and credits

The original version of this project was written in 2005 by Jonathan Huston. It had no brain and no window: it knew the rules, moved at random, and was played in the terminal. It was updated in 2026 to include both, using Claude. The update also drew on [Diamond Chess](https://apps.apple.com/app/id1566324182), a version of the game written in Swift by Jonathan Huston.

The pieces were designed by Ella Huston for Diamond Chess, in 2021.

## Licence

The code is released under the [MIT licence](LICENSE).

The piece artwork in `images/`, and `screenshot.png`, which shows it, are not covered by that licence: they are copyright 2021 Ella Huston, all rights reserved.
