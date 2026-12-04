# ============================================================
# LED Memory Game (RISC-V, single-cycle processor, 1 MHz)
#
# How to play:
#   1. Each game starts with all LEDs on for 2 s. If any switch
#      is up, the raised switches blink; put all switches down to
#      start the round.
#   2. LEDs show a random pattern.
#   3. The pattern hides. Flip up the matching switches, any order.
#   4. Wrong switch = game over. All correct = all LEDs on for
#      1 s, then next level.
#   5. Each level: one more LED, less time to see it.
#   6. Game over: the correct pattern blinks 3 times. Then the
#      left 4 LEDs stay on and the right LEDs show the level
#      reached (binary) for 2 s. Win: all LEDs blink 5 times.
#   7. After game over or win a new game starts (step 1).
#
# Memory map (AddressDecoder selects on address[9:8]):
#   0x000 - 0x0FF  data memory (stack)
#   0x100          LEDs     (write, low 16 bits)
#   0x200          switches (read, low 16 bits)
#   0x300          BTNU button (read, bit 0; not used by this game)
#
# Registers used by main:
#   x8  = I/O base address 0x100
#         LEDs     = 0(x8)   -> 0x100
#         switches = 256(x8) -> 0x200
#   x9  = random number state
#   x18 = level (how many LEDs in the pattern)
#   x19 = pattern
#   x20 = show time in ms
#
# All functions use x8 (I/O base). get_input, next_rand and
# make_pattern (through next_rand) also change x9 (random state).
# x9 is 0 after reset, so the first pattern after reset is always
# the same. Player timing in get_input mixes x9 after that.
#
# Additional instructions: jal, jalr, bne, blt, bge, lui
# ============================================================

main:
    addi x2, x0, 0x100       # stack starts at top of data memory
    addi x8, x0, 0x100       # x8 = 0x100 (I/O base)

    new_game:
        addi x18, x0, 2          # level 1 = 2 LEDs
        addi x20, x0, 2000       # show pattern for 2000 ms
        addi x5, x0, -1
        sw   x5, 0(x8)           # all LEDs on: new game
        addi x10, x0, 2000
        jal  x1, delay           # for 2 s
        sw   x0, 0(x8)           # LEDs off
        addi x10, x0, 500
        jal  x1, delay           # short gap before the first pattern

        round:
            jal  x1, wait_switches_down

            add  x10, x18, x0
            jal  x1, make_pattern    # x10 = random pattern
            add  x19, x10, x0        # save pattern

            add  x10, x19, x0
            add  x11, x20, x0
            jal  x1, show_pattern    # show pattern, then hide it

            add  x10, x19, x0
            jal  x1, get_input       # x10 = 1 correct, 0 wrong
            beq  x10, x0, lose

            # ---- player was correct ----
            addi x10, x0, -1         # all LEDs
            addi x11, x0, 1
            addi x12, x0, 1000
            jal  x1, blink           # blink all LEDs once, 1 s on, 1 s off

            addi x5, x0, 12
            bge  x18, x5, win        # 12 LEDs done -> player wins

            addi x18, x18, 1         # next level: one more LED
            addi x20, x20, -150      # next level: less time
            addi x5, x0, 500
            bge  x20, x5, round      # time still >= 500 ms -> next round
            addi x20, x0, 500        # never go below 500 ms
            jal  x0, round

    lose:
        add  x10, x19, x0        # show the correct pattern
        addi x11, x0, 3
        addi x12, x0, 250
        jal  x1, blink           # blink it 3 times
        lui  x5, 0xF             # x5 = 0xF000 (left 4 LEDs)
        or   x5, x5, x18         # add level reached (binary)
        sw   x5, 0(x8)           # show game over + level
        addi x10, x0, 2000
        jal  x1, delay           # keep it on for 2 s
        jal  x0, new_game

    win:
        addi x10, x0, -1         # all LEDs
        addi x11, x0, 5
        addi x12, x0, 250
        jal  x1, blink           # blink all LEDs 5 times
        jal  x0, new_game


# ------------------------------------------------------------
# wait_switches_down: blink the LEDs of switches that are up.
# Returns when all switches are down.
#
# Input:  none
# Output: none
# ------------------------------------------------------------
wait_switches_down:
    addi x2, x2, -4
    sw   x1, 0(x2)           # save return address
    wsd_loop:
        lw   x5, 256(x8)         # read switches
        beq  x5, x0, wsd_done    # all down -> done
        sw   x5, 0(x8)           # light LEDs of raised switches
        addi x10, x0, 200
        jal  x1, delay
        sw   x0, 0(x8)           # LEDs off
        addi x10, x0, 200
        jal  x1, delay
        jal  x0, wsd_loop
    wsd_done:
        lw   x1, 0(x2)           # restore return address
        addi x2, x2, 4
        jalr x0, 0(x1)


# ------------------------------------------------------------
# make_pattern: make a random pattern with some LEDs on.
#
# Input:  x10 = how many LEDs to turn on
# Output: x10 = pattern (bit n on = LED n on)
# ------------------------------------------------------------
make_pattern:
    addi x2, x2, -16         # save x1, x21, x22, x23
    sw   x1, 12(x2)
    sw   x21, 8(x2)
    sw   x22, 4(x2)
    sw   x23, 0(x2)

    add  x23, x10, x0        # x23 = LEDs wanted
    addi x21, x0, 0          # x21 = pattern
    addi x22, x0, 0          # x22 = LEDs on so far
    mp_loop:
        jal  x1, next_rand       # x10 = random LED number (0..15)
        addi x5, x0, 1
        sll  x5, x5, x10         # x5 = bit for that LED
        and  x6, x21, x5
        bne  x6, x0, mp_loop     # LED already on -> pick again
        or   x21, x21, x5        # add LED to pattern
        addi x22, x22, 1         # one more LED on
        blt  x22, x23, mp_loop   # need more LEDs -> repeat

    add  x10, x21, x0        # return pattern
    lw   x23, 0(x2)          # restore registers
    lw   x22, 4(x2)
    lw   x21, 8(x2)
    lw   x1, 12(x2)
    addi x2, x2, 16
    jalr x0, 0(x1)


# ------------------------------------------------------------
# next_rand: make the next random number.
# x9 = (x9 * 5 + 1) mod 256
#
# Input:  x9  = random state
# Output: x10 = random number 0..15
#         x9  = new random state
# ------------------------------------------------------------
next_rand:
    slli x5, x9, 2           # x5 = x9 * 4
    add  x9, x9, x5          # x9 = x9 * 5
    addi x9, x9, 1           # x9 = x9 * 5 + 1
    andi x9, x9, 0xFF        # keep 0..255
    srli x10, x9, 4          # x10 = top 4 bits (0..15)
    jalr x0, 0(x1)


# ------------------------------------------------------------
# show_pattern: show the pattern on LEDs, then hide it.
#
# Input:  x10 = pattern
#         x11 = show time in ms
# Output: none
# ------------------------------------------------------------
show_pattern:
    addi x2, x2, -4
    sw   x1, 0(x2)
    sw   x10, 0(x8)          # LEDs = pattern
    add  x10, x11, x0
    jal  x1, delay           # wait x11 ms
    sw   x0, 0(x8)           # hide pattern
    lw   x1, 0(x2)
    addi x2, x2, 4
    jalr x0, 0(x1)


# ------------------------------------------------------------
# get_input: player flips switches to match the pattern.
# Any order is fine. LEDs show the switches.
#
# Input:  x10 = pattern
# Output: x10 = 1 if correct, 0 if a wrong switch goes up
# ------------------------------------------------------------
get_input:
    xori x7, x10, -1         # x7 = LEDs NOT in pattern
    gi_loop:
        addi x9, x9, 1           # mix player timing into random
        lw   x5, 256(x8)         # read switches
        sw   x5, 0(x8)           # show switches on LEDs
        and  x6, x5, x7          # any wrong switch up?
        bne  x6, x0, gi_wrong    # yes -> wrong
        bne  x5, x10, gi_loop    # not done yet -> keep reading
    addi x10, x0, 1          # all correct
    jalr x0, 0(x1)
    gi_wrong:
        addi x10, x0, 0          # wrong
        jalr x0, 0(x1)


# ------------------------------------------------------------
# blink: blink LEDs (x12 ms on, x12 ms off).
#
# Input:  x10 = LEDs to blink
#         x11 = how many times
#         x12 = on time and off time in ms
# Output: none
# ------------------------------------------------------------
blink:
    addi x2, x2, -12         # save x1, x21, x22
    sw   x1, 8(x2)
    sw   x21, 4(x2)
    sw   x22, 0(x2)
    add  x21, x10, x0        # x21 = LEDs to blink
    add  x22, x11, x0        # x22 = times left
    bl_loop:
        sw   x21, 0(x8)          # LEDs on
        add  x10, x12, x0
        jal  x1, delay
        sw   x0, 0(x8)           # LEDs off
        add  x10, x12, x0
        jal  x1, delay
        addi x22, x22, -1
        bne  x22, x0, bl_loop    # more blinks left -> repeat
    lw   x22, 0(x2)          # restore registers
    lw   x21, 4(x2)
    lw   x1, 8(x2)
    addi x2, x2, 12
    jalr x0, 0(x1)


# ------------------------------------------------------------
# delay: wait some milliseconds.
# 1 MHz clock: 1 instruction = 1 us.
# Inner loop: 500 x 2 instructions = 1000 us = 1 ms.
#
# Input:  x10 = time in ms (must be > 0)
# Output: none
# ------------------------------------------------------------
delay:
    d_ms:
        addi x5, x0, 500
        d_loop:
            addi x5, x5, -1
            bne  x5, x0, d_loop
        addi x10, x10, -1
        bne  x10, x0, d_ms       # more ms left -> repeat
    jalr x0, 0(x1)
