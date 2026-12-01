# FPGA Tennis Game

A one-player tennis game for the DE1-SoC (Cyclone V), written in Verilog and SystemVerilog for ECE241 (Digital Systems) at the University of Toronto, Fall 2026.

You play against a computer opponent and swing with the space bar on a PS/2 keyboard. When you swing decides where the ball goes: early goes cross-court, on time goes straight, late goes wide. The game follows real tennis scoring, draws a 3D court on a VGA monitor in the style of Wii Tennis, and plays sound effects, crowd cheers and boos, and a recorded umpire calling the score.

<!-- demo video -->

## Controls

| Input | Action |
|---|---|
| Enter | Start a match |
| Space | Serve and swing |
| P | Pause and resume |
| Esc | Stop and clear the score |
| KEY0 | Reset |
| KEY1 / KEY2 | Add a point for the player / opponent while waiting to serve (for testing) |
| SW0 | Show games or sets on the HEX displays |
| SW1 | Switch between the 3D view and the flat top-down view |

The LEDs show whether the game is playing or paused, when the hit window is open, hits, misses, deuce, tiebreak, match over, who is serving, and keyboard activity.

## How it works

```
PS/2 keyboard -> keyboard_input -> game_fsm -> ball_datapath -> tennis_draw3d -> vga_adapter -> VGA
                                      |  ^            |
                                      |  +-- hit_window <- ball_at_player
                                      |  +-- opponent (LFSR) <- ball_at_opp
                                      v
                                tennis_score -> scoreboard, banners, umpire call -> WM8731 audio codec
```

**Keyboard.** The PS/2 receiver syncs the keyboard clock with two flip-flops and samples data on its falling edge. It reads the 11-bit frame (start bit, 8 data bits LSB first, odd parity, stop bit), decodes scan code set 2 using the F0 break prefix, and ignores key repeat while a key is held down.

**Game FSM.** There are 10 states: IDLE, CLEAR, PLACE, SERVE, TO_OPP, TO_PLAYER, SWING, POINT, OVER and PAUSE. PLACE moves the ball and players back for each serve. Pause remembers the state it came from, and it only takes effect on a clock where nothing else is happening, so a point is never lost.

**Hit window.** When the ball is 12 px from the racket, a counter starts counting ball movements. The window is 24 px long (about 0.3 s) with contact in the middle, and two comparators split it into early, on-time and late thirds. No swing, or a swing outside the window, is a miss.

**Scoring.** Points, games and sets with deuce and advantage, a tiebreak at 6-6 (first to 7, win by 2), server rotation, and best of 3 sets. I checked the scoring rules against a separate Python model over 20,000 random matches.

**Opponent.** A 16-bit LFSR decides whether the opponent returns the ball (it misses about 1 in 10) and which direction it hits. It never aims wide, so it rarely hits out.

**3D view.** The game logic stays in flat court coordinates, and a lookup table turns a position along the court into a screen row and a scale:

$$y_s = y_h + \frac{A}{c_x + c_0}, \qquad s = \frac{S}{c_x + c_0}$$

The court is a pre-rendered perspective image stored in ROM, and the ball, its shadow and both players are drawn on top. The ball follows a height arc with one bounce.

**Sound.** Short tones for hits, misses, bounces and points, LFSR noise for the crowd (a cheer when you win a point or game, a boo when you lose a game), and an umpire that plays recorded words from ROM (15 words, 8 kHz, 8-bit) after each point.

## Build

1. Open `ece241_project.qpf` in Quartus Prime 18.1. The device is 5CSEMA5F31C6 and the top level is `milestone2_top`.
2. Compile and program the board.
3. Connect a VGA monitor, a PS/2 keyboard, and speakers on line out.

## Simulation

The testbenches are in `ModelSim/`. From that folder, run `source game_fsm.tcl` for the game FSM and hit detection, or `score.tcl`, `hit_window.tcl` or `keyboard.tcl` for the other modules. Each one prints PASS or FAIL at the end.

`tools/make_3d.py` makes the 3D court image and the perspective table, and `tools/make_voice.py` makes the voice ROM from the recorded words.

## Known issues

- If P is pressed on the exact clock the ball moves (about 1 in 600,000 presses), the event on that clock can be missed.
- Tiebreak points are not called out by the umpire, since only the words for regular scores were recorded.
- Serves always go down the centre instead of alternating between the deuce and ad courts.
- In a very long tiebreak, a tie at 14-14 is shown as 12-12 to keep the counters at 4 bits.

## Next steps

- A racket with an accelerometer to replace the space bar.
- Two-player mode on one keyboard.
- Moving the player with the arrow keys instead of tracking the ball automatically.
- Diagonal serves that alternate courts, and umpire calls for tiebreak points.

## Team

- **Katherine Zhang:** PS/2 keyboard input, hit-window timing, tennis scoring, game FSM, 3D view, top-level integration, crowd sounds and the umpire score caller, ModelSim testbenches
- **Bonnie Sun:** VGA drawing (flat court, banners, live scoreboard), ball datapath, swing animation and players, opponent (LFSR), audio codec, hit and bounce sounds

The `vga_adapter` folder is provided by the ECE241 course.
