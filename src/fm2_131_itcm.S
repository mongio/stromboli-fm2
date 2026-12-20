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
    bhs p2_more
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
p2_more:
    ldr pc, =PD_EXT               @ 1.31.4 rE and the other CZ shapes (ITCM 0x3B04)
    .ltorg

/* 1.31.3 light Pd kernel (ITCM 0x1774..0x17FF, original FF padding after
 * gl_isr; pk_kernel must stay at 0x1774) and its selector pk_sel (ITCM
 * 0x1F90..0x1FFF, original FF padding after the 1.17 texts).
 * A Casio CZ style voice: two phase distortion lines sharing one DCW
 * envelope, nothing else.
 *   OP4 envelope = DCW (sl), as before;
 *   OSC1 (OP1, record 5): PD shape SA Sq PU rE (pd_itcm);
 *   OSC2 (OP2, record 4), when its level is not 0: the same PD shapes on its
 *     own pitch (coarse / fine: CZ "1+2'" detune and intervals); OSC2 wave
 *     SA Sq PU tr -> SA Sq PU rE, Si -> sine;
 *   ALGORITHM (1.31.5, mode & 3): 0 MIX, 1 OCT (line 2 an octave up),
 *     2 RING (the two lines multiplied), 3 N2 (MIX, OP3 noise on line 2 only);
 *     the knob gives 4 positions in Pd (alg_limit, glide blob).
 * No OP3 sub / noise, no OP5 pitch envelope of OSC2, no SYNC / FM / CROSS:
 * about half the work of the VA kernel the Pd used up to 1.31.2.
 * VA_ENV, VA_BODY, VA_SIN, VA_KERNEL_OF come from the builder; the kernel
 * returns to the Korg voice loop at 0x123A like va_simple. va_env, va_body,
 * pd_itcm and va_sin keep r9 (ip = r12 is the voice). */
.equ PD_OSC, 0x1D11
.equ PK_KERNEL_AT, 0x1775
.section .text.pdk, "ax"
pk_kernel:
    ldr r9, =VA_ENV
    add r7, ip, #0x130
    blx r9
    cmp r3, #0x1000000
    it hi
    movhi r3, #0x1000000
    mov sl, r3
    /* 1.31.4 OP3 = noise modulation (Casio CZ): its envelope sets how much
     * white noise moves the phase of both lines (up to 1/4 period) */
    movs r0, #0
    ldr r3, [ip, #0x194]          @ OP3 off (output level 0): no noise, no work
    lsls r3, r3, #18
    beq pk_quiet
    add r7, ip, #0x180
    blx r9
    ldr r2, =PK_NOISE
    blx r2
pk_quiet:
    push {r0}
    ldr r9, =VA_BODY
    add r7, ip, #0x1D0
    blx r9
    movs r0, #0
    cbz r3, pk_two
    ldr r1, [sp]
    add r5, r5, r1
    ldr r1, [ip, #0xA4]           @ 1.31.5 mode 1 (OCT): line 2 an octave up
    and r1, r1, #3
    cmp r1, #1
    it eq
    lsleq r5, r5, #1
    ldr r0, [r7, #0x14]
    adds r0, #4
    ldr r2, =PD_OSC
    blx r2
pk_two:
    push {r0}
    add r7, ip, #0x220
    blx r9
    movs r0, #0
    cbz r3, pk_mix
    ldr r1, [ip, #0xA4]           @ 1.31.5 mode 3 (N2): the noise on line 2 only
    and r1, r1, #3
    cmp r1, #3
    beq pk_clean
    ldr r1, [sp, #4]
    add r5, r5, r1
pk_clean:
    ldr r0, [r7, #0x14]
    subs r0, #1
    ldr r2, =PD_OSC
    blx r2
pk_mix:
    ldr pc, =PK_MIX
    .ltorg

/* kernel of the voice (BL at 0x0020DFA8 in place of the table entry 0x209C,
 * r0 = algorithm, r6 = program): Pd (byte 110, bits 7 and 6) -> pk_kernel,
 * else va_kernel_of (FM table or va_simple) */
.section .text.pks, "ax"
pk_sel:
    ldrb r1, [r6, #110]
    and r1, r1, #0xC0
    cmp r1, #0xC0
    bne ps_other
    ldr r0, =PK_KERNEL_AT
    bx lr
ps_other:
    ldr pc, =VA_KERNEL_OF
    .ltorg


/* 1.31.4 second part of the Pd kernel (ITCM 0x1F90..0x1FFF, original FF
 * padding after the 1.17 texts): the noise of OP3 and the mix of the lines */
.section .text.pk2, "ax"
pk_noise:
    /* r3 = OP3 envelope (0 = off) -> r0 = phase offset, white noise up to
     * 1/4 period (xorshift32 at NOISE_STATE) */
    movs r0, #0
    cbz r3, pn_out
    cmp r3, #0x1000000
    it hi
    movhi r3, #0x1000000
    movw r2, #NOISE_STATE
    ldr r0, [r2]
    eor r0, r0, r0, lsl #13
    eor r0, r0, r0, lsr #17
    eor r0, r0, r0, lsl #5
    str r0, [r2]
    lsrs r3, r3, #1
    smmul r0, r0, r3
pn_out:
    bx lr
pk_mixer:
    pop {r2, r3}
    ldr r1, [ip, #0xA4]
    and r1, r1, #3
    cmp r1, #2
    bne pm_add
    smull r1, r0, r0, r2
    lsl r0, r0, #8
    orr r0, r0, r1, lsr #24
    b pm_out
pm_add:
    add r0, r0, r2
pm_out:
    add r8, r0
    ldr pc, =0x123B
    .ltorg

/* 1.31.4 the Casio CZ shapes after PU (ITCM 0x3B04..0x3B7F, original FF
 * padding after the phaser table), reached from pd_itcm with r0 = shape
 * 3..7, r4 pushed, r5 phase, sl DCW, r3 level:
 *   3 rE  resonance, falling saw window (1.30)
 *   4 dS  double sine: phase x + d (frac(2x) - x)
 *   5 SP  saw-pulse: phase 0.5 x / m up to 2m, then held (cos = 1)
 *   6 r2  resonance, triangle window
 *   7 r3  resonance, trapezoid window (flat, then falling)
 * P2_DIV and P2_COS come from the builder (second pass). */
.section .text.pdx, "ax"
px_ext:
    ubfx r1, r5, #0, #24          @ x
    cmp r0, #4
    beq px_far
    cmp r0, #5
    beq px_far
    mov r4, r0
    lsr r2, sl, #8
    rsb r2, r2, r2, lsl #4
    add r2, r2, #0x10000
    umull r0, r2, r1, r2
    lsr r0, r0, #16
    orr r0, r0, r2, lsl #16
    cmp r4, #6
    beq px_tri
    rsb r1, r1, #0x1000000        @ rE, r3: 1 - x
    blo px_cos
    lsls r1, r1, #1               @ r3: 2 (1 - x), at most 1
    cmp r1, #0x1000000
    it hs
    movhs r1, #0x1000000
    b px_cos
px_tri:
    cmp r1, #0x800000             @ r2: 2x, then 2 (1 - x)
    it hs
    rsbhs r1, r1, #0x1000000
    lsls r1, r1, #1
    orr r1, r1, #1
px_cos:
    ldr pc, =P2_COS
px_far:
    ldr pc, =PX_DS_SP
    .ltorg

/* 1.31.4 dS and SP (ITCM 0x198C..0x19FF, original FF padding after the CR
 * names): r0 = 4 or 5, r1 = x */
.section .text.pdx2, "ax"
py_ds_sp:
    cmp r0, #5
    beq py_sp
py_ds:
    ubfx r0, r1, #0, #23
    rsb r0, r1, r0, lsl #1
    smull r2, r0, r0, sl
    lsr r2, r2, #24
    orr r0, r2, r0, lsl #8
    add r0, r0, r1
    movs r1, #0
    b py_cos
py_sp:
    lsr r2, sl, #8
    movs r0, #125
    mul r2, r2, r0
    rsb r2, r2, #0x800000         @ m
    cmp r1, r2, lsl #1
    bhs py_flat
    ldr pc, =P2_DIV
py_flat:
    movs r0, #0
    movs r1, #0
    b py_cos
py_cos:
    ldr pc, =P2_COS
    .ltorg
