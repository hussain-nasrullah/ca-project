# ============================================================
# Task 1: Lab 10 FSM (RISC-V, single-cycle processor, 1 MHz)
#
# Behavior (same as Lab 5 FSM):
#   INPUT WAITING: LEDs off. Read the switches. Zero -> stay.
#   Switch value not zero -> capture it and go to COUNTDOWN.
#   COUNTDOWN: LEDs show the counter, from the captured value
#   down to 0, one step every 500 ms. Switches are ignored.
#   Counter reaches 0 -> back to INPUT WAITING.
#   Reset button (BTNU) pressed during the countdown -> clear the
#   counter and LEDs, back to INPUT WAITING at once. While BTNU is
#   held, the FSM stays in INPUT WAITING.
#
# Demo tip: hold BTNU, set the switches, release BTNU. The full
# switch value is captured. If the switches stay up, a new
# countdown starts after each one ends (as in Lab 5).
#
# Memory map (AddressDecoder selects on address[9:8]):
#   0x000 - 0x0FF  data memory (stack)
#   0x100          LEDs     (write, low 16 bits)
#   0x200          switches (read, low 16 bits)
#   0x300          BTNU reset button (read, bit 0)
#
# Registers:
#   x2  = stack pointer
#   x8  = I/O base address 0x100
#         LEDs     = 0(x8)   -> 0x100
#         switches = 256(x8) -> 0x200
#         button   = 512(x8) -> 0x300
#   x10 = argument / return value
#   x18 = counter (saved on the stack by countdown)
# ============================================================

main:
    addi x2, x0, 0x100       # stack starts at top of data memory
    addi x8, x0, 0x100       # x8 = 0x100 (I/O base)

    # ---- state: INPUT WAITING ----
    wait_input:
        sw   x0, 0(x8)           # LEDs off
        lw   x5, 512(x8)         # read reset button
        bne  x5, x0, wait_input  # button held -> stay waiting
        lw   x10, 256(x8)        # read switches
        beq  x10, x0, wait_input # zero -> stay waiting

    # ---- state: COUNTDOWN ----
        jal  x1, countdown       # capture value, count down to 0
        jal  x0, wait_input      # done or reset -> wait again


# ------------------------------------------------------------
# countdown: show the counter on the LEDs and count down to 0.
# Stops early if the reset button is pressed.
#
# Input:  x10 = start value (not zero)
# Output: x10 = 0 if it reached 0, 1 if reset was pressed
# ------------------------------------------------------------
countdown:
    addi x2, x2, -8          # save x1 and x18 on the stack
    sw   x1, 4(x2)
    sw   x18, 0(x2)

    add  x18, x10, x0        # x18 = counter = captured value
    cd_loop:
        sw   x18, 0(x8)          # LEDs = counter
        beq  x18, x0, cd_done    # counter is 0 -> done (x10 = 0)
        addi x10, x0, 500
        jal  x1, wait_ms         # wait 500 ms, x10 = 1 if reset
        bne  x10, x0, cd_reset   # reset pressed -> stop
        addi x18, x18, -1        # counter - 1
        jal  x0, cd_loop
    cd_reset:
        sw   x0, 0(x8)           # clear LEDs
    cd_done:
    lw   x18, 0(x2)          # restore registers
    lw   x1, 4(x2)
    addi x2, x2, 8
    jalr x0, 0(x1)


# ------------------------------------------------------------
# wait_ms: wait some milliseconds, check the reset button.
# 1 MHz clock: 1 instruction = 1 us.
# Inner loop: 250 x 4 instructions = 1000 us = 1 ms.
#
# Input:  x10 = time in ms (must be > 0)
# Output: x10 = 1 if the reset button was pressed (returns at
#         once), else 0
# ------------------------------------------------------------
wait_ms:
    wm_ms:
        addi x5, x0, 250
        wm_loop:
            lw   x6, 512(x8)         # read reset button
            bne  x6, x0, wm_reset    # pressed -> return at once
            addi x5, x5, -1
            bne  x5, x0, wm_loop
        addi x10, x10, -1
        bne  x10, x0, wm_ms      # more ms left -> repeat
    jalr x0, 0(x1)               # x10 = 0: not pressed
    wm_reset:
        addi x10, x0, 1          # pressed
        jalr x0, 0(x1)
