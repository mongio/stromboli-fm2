/* STROMBOLI 1.31 - two ITCM pieces placed by the builder.
 * gl_isr (ITCM 0x174C, original FF padding): while a voice glides or
 * drifts, the literal of the modulation call of the audio interrupt
 * (0x0238) points here (set by gl_on, given back by gl_tick). It counts the
 * samples (glide state 0x3890 +0) and calls gl_tick every 4 samples; then
 * mod_audio (entry 0x2060) as before. The interrupt passes r0, r1 and takes
 * back r0, r1; r2, r3, r12 are free at the call site (it reloads them).
 * GL_TICK comes from the builder. */
.syntax unified
.thumb
.equ GLS, 0x3890
.section .text.isr, "ax"
gl_isr:
    movw r12, #GLS
    ldr r2, [r12]
    adds r2, #1
    str r2, [r12]
    tst r2, #3
    bne gi_mod
    push {r0, r1, r4, lr}
    ldr r3, =GL_TICK
    blx r3
    pop {r0, r1, r4, lr}
gi_mod:
    ldr r12, =0x2061
    bx r12
    .ltorg

/* Korg voice loop 0x11C6..0x1215, same length (80 bytes), same instruction
 * count and same work, plus the glide offset of the voice (+0x18) added to
 * the pitch EG in r6. Room from shorter encodings of two constants:
 * mov.w + lsl.w -> mov.w #0x1000000, mov.w + sub.w (r0 lsl 23) -> sub.w
 * #0x800000. r0 is free at 0x11C6. */
.section .text.loop, "ax"
vl_start:
    ldr.w r0, [ip, #0x18]
    add.w r6, r6, r0
    mov.w r4, #0x1000000
    ldr.w r0, [ip, #0x2c]
    mov fp, r4
    orrs r0, r0
    ite pl
    ldrpl.w r1, [ip, #0x30]
    ldrmi.w r1, [ip, #0x34]
    adds r0, r0, r1
    bhs vl_lfo
    str.w r0, [ip, #0x2c]
    itee pl
    subpl r4, r4, r4
    submi r4, #1
    andmi.w r4, r4, r0, lsr #7
vl_lfo:
    ldrb.w r2, [ip, #0x11]
    mul r2, r4, r2
    lsr.w r2, r2, #1
    ldrb.w r1, [ip, #0x10]
    sub.w r3, r5, #0x800000
    mul r3, r1, r3
    smull r0, r3, r3, r2
    add.w r6, r6, r3, asr #6
vl_end:

/* 1.31 Pd oscillator in ITCM (0x1D10, free space after the chain state; it
 * replaces the 1.30 pd_osc of the SRAM blob, still there but unused).
 * va_osc (ITCM) jumps here for the PD shapes 5..9 with ldr pc: r0 = shape
 * (5 SA, 6 Sq, 7 PU, 8+ rE), r5 = phase (bits 0..23), r3 = level, sl = DCW
 * amount (OP4 envelope, 0..0x1000000) -> r0 = sample x level; returns with
 * bx lr and uses only r0, r1, r2, r4, as before.
 * Same shapes as 1.30, lighter: the 1.30 code ran from the SRAM and divided
 * (UDIV) every sample of every voice; here it runs from the ITCM and every
 * shape is one division 0.5 num / den done with a table of reciprocals
 * (PD_RTAB, 512 words in the glide blob; exact for DCW 0, elsewhere at most
 * 0.2 % at the knees of the phase, where the cosine is flat):
 *   SA  x < m: num x, den m;  else num x + 1 - 2m, den 1 - m  (m = 0.5 - 0.49 d)
 *   Sq  u = 2x mod 1: num min(u, m) (+ m in the second half), den m (m = 1 - 0.98 d)
 *   PU  x < m: num 2x, else 0; den m (m = 1 - 0.94 d)
 *   rE  cosine at (1 + 15 d) x the pitch under a falling saw window (no division) */
.section .text.pd, "ax"
.macro PD_COS
    add r0, r0, #0x400000
    ldr r2, =0x20006810
    ubfx r4, r0, #14, #10
    add r2, r2, r4, lsl #3
    ubfx r4, r0, #0, #14
    ldrd r0, r2, [r2]
    mul r2, r4, r2
    add r0, r0, r2, asr #14
.endm
pd_itcm:
    push {r4}
    subs r0, #5
    cmp r0, #3
    bhs p2_re
    ubfx r1, r5, #0, #24          @ x
    cmp r0, #1
    beq p2_sq
    bhi p2_pu
p2_sa:
    lsr r2, sl, #8                @ SA
    movs r0, #125
    mul r2, r2, r0
    rsb r2, r2, #0x800000         @ m
    cmp r1, r2
    blo p2_div
    add r1, r1, #0x1000000
    sub r1, r1, r2, lsl #1
    rsb r2, r2, #0x1000000
    b p2_div
p2_sq:
    lsr r2, sl, #8
    movs r0, #250
    mul r2, r2, r0
    rsb r2, r2, #0x1000000        @ m
    ubfx r0, r1, #0, #23
    lsls r0, r0, #1               @ u
    cmp r0, r2
    it hs
    movhs r0, r2
    tst r1, #0x800000
    it ne
    addne r0, r0, r2
    mov r1, r0
    b p2_div
p2_pu:
    lsr r2, sl, #8
    movs r0, #240
    mul r2, r2, r0
    rsb r2, r2, #0x1000000        @ m
    cmp r1, r2
    ite lo
    lsllo r1, r1, #1
    movhs r1, #0
p2_div:
    /* r0 = 0.5 r1 / r2 (Q24): r2 = n / 2^z, R = 2^40 / (n >> 22) */
    clz r4, r2
    lsls r2, r2, r4
    lsrs r2, r2, #22
    ldr r0, =PD_RTAB-2048
    ldr r2, [r0, r2, lsl #2]
    umull r0, r2, r1, r2
    subs r4, #7
    lsl r0, r2, r4
    movs r1, #0                   @ no window
p2_cos:
    PD_COS                        @ keeps r1
    cbz r1, p2_out
    smull r4, r2, r0, r1          @ rE: falling saw window
    lsr r4, r4, #24
    orr r0, r4, r2, lsl #8
p2_out:
    smull r1, r0, r0, r3
    lsl r0, r0, #8
    orr r0, r0, r1, lsr #24
    pop {r4}
    bx lr
p2_re:
    lsr r2, sl, #8
    rsb r2, r2, r2, lsl #4
    add r2, r2, #0x10000
    ubfx r1, r5, #0, #24
    umull r0, r2, r1, r2
    lsr r0, r0, #16
    orr r0, r0, r2, lsl #16
    rsb r1, r1, #0x1000000        @ window 1 - x (never 0)
    b p2_cos
    .ltorg
