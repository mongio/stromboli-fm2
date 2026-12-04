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
