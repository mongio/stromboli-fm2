/* STROMBOLI 1.31 - glide (portamento), DRIFT and dEPt.
 * Blob in RAM at 0x2000EF40: free tail of the Korg section ff12 (copied by
 * the loader from the image to 0x20006000..0x2000FFFF; Korg data ends at
 * 0x2000EF27, nothing refers to the tail, as for the ff13 tail used by the
 * SRAM blob since 1.22). Position independent, no outside symbols: the
 * SRAM blob and the ITCM stub call it through the symbols the builder
 * exports (gl_*).
 *
 * How it sounds
 *   Every Korg operator plays the pitch "record +8 + r6", r6 = pitch EG +
 *   pitch LFO of the voice, in log units (1 << 24 = one octave). The voice
 *   loop of Korg (ITCM 0x11C6..0x1215, rewritten in place by the builder,
 *   same length, same instruction count) now also adds G, the glide offset
 *   of the voice (voice header +0x18). Bytes +0x18..+0x1F of the voice
 *   header are never read or written by Korg (checked in the emulator with
 *   sentinel values). With G = 0 the voice is the Korg voice.
 *   G decays in gl_tick: the audio interrupt literal of the modulation call
 *   (ITCM 0x0238) points to the stub GL_ISR only while a voice glides or
 *   drifts (gl_on sets it, gl_tick gives it back): no cost otherwise.
 *
 * Program block (48 bytes, version 1 unchanged): bytes 37..46 were always 0
 *   37 GLId mode 0 OFF, 1 ON, 2 LEGATO, 3 DRIFT
 *   38 GLti time 0..99 (0 = none; 1..99 = 5 ms .. 3 s to arrive)
 *   39 GLcU curve 0 constant time, 1 constant rate (time per octave)
 *   40 dEPt depth 0..99 (instability, all modes)
 *   Old blocks read as glide OFF, depth 0; 1.30.1 accepts the new blocks.
 *
 * gl_on (from multi_gain, SRAM, after every Korg voice start): r0 = voice,
 *   r1 = note << 8. ON: from the last note of the part. LEGATO: only if
 *   another key is held (voice record state 1, other note). DRIFT: from a
 *   random pitch around the note (depth 50 = +-1 semitone). Same note again
 *   while another voice holds it (voices per note): from the note before.
 *   dEPt > 0:
 *   ON/LEGATO glide time varies (up to +-39 %), slow random drift after the
 *   arrival (also with OFF); dEPt > 50: the operators of the voice are
 *   detuned from each other at the start (up to +-30 cents).
 * gl_tick (from the ITCM stub at 0x174C, in the audio interrupt, every 4
 *   samples while active): one voice per call, so every voice every 24
 *   samples: G -= G * D >> 32 (D at +0x1C, per 24 samples). Gliding: when
 *   |G| < 2 cents the glide is over: G = 0, or the slow drift decay with
 *   dEPt. Drifting: random kick on G (Ornstein-Uhlenbeck, about 0.4 s).
 *   At the end of a round with no voice active the literal goes back.
 * gl_cc: CC 5 glide time, CC 65 glide on / off (live program).
 * ext_desc, ext_names, ext_name_at: EDIT descriptors of the program block
 *   (moved here from the SRAM blob, 1.31 adds GLId GLti GLcU dEPt). */
.syntax unified
.thumb

.equ VOICES, 0x200040BC
.equ VREC, 0x2000330C
.equ MULTI, 0x3900
.equ M_ACTIVE, 0x30
.equ M_PART, 0x32
.equ EXT_LIVE, 0x2001B3C0
.equ EXT_BANK, 0x2001B400
.equ GLS, 0x3890
.equ G_CNT, 0x00
.equ G_RNG, 0x04
.equ G_ANY, 0x08
.equ G_RR, 0x09
.equ G_CUR, 0x10
.equ G_PREV, 0x16
.equ G_HAS, 0x1C
.equ G_KICK, 0x20
.equ G_FLAG, 0x50
.equ SEMI, 1398101
.equ DSLOW, 5150870
.equ ISR_LIT, 0x0238
.equ GL_ISR, 0x174D
.equ MOD_ENTRY, 0x2061
.equ GL_DONE, 27962

.text
    /* fixed entry table (the builder checks it) */
    b.w gl_on
    b.w gl_tick
    b.w gl_cc
    b.w gl_rand

/* -> r0 = xorshift32; clobbers r1 */
.thumb_func
gl_rand:
    movw r1, #GLS
    ldr r0, [r1, #G_RNG]
    eor r0, r0, r0, lsl #13
    eor r0, r0, r0, lsr #17
    eor r0, r0, r0, lsl #5
    str r0, [r1, #G_RNG]
    bx lr

/* r0 = voice, r1 = note << 8 */
.thumb_func
gl_on:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    mov r4, r0
    mov r5, r1
    ldr r2, =VOICES
    subs r0, r4, r2
    mov r1, #624
    udiv r6, r0, r1
    cmp r6, #5
    bhi go_out
    /* part of the voice and its program block */
    movw r12, #MULTI
    movs r7, #0
    ldrb r0, [r12, #M_ACTIVE]
    cbz r0, go_a
    add r0, r12, r6
    ldrb r7, [r0, #M_PART]
    cmp r7, #2
    it hi
    movhi r7, #0
go_a:
    ldr r8, =EXT_LIVE
    cbz r7, go_blk
    lsls r0, r7, #4
    ldrb r0, [r12, r0]
    cmp r0, #63
    bhi go_blk
    ldr r8, =EXT_BANK
    movs r1, #48
    mla r8, r0, r1, r8
go_blk:
    ldrb r9, [r8, #37]
    and r9, r9, #3
    ldrb r10, [r8, #40]
    cmp r10, #99
    it hi
    movhi r10, #99
    movw r11, #GLS
    /* the PRNG also follows the time of the notes */
    ldr r0, [r11, #G_CNT]
    ldr r1, [r11, #G_RNG]
    eors r1, r0
    it eq
    moveq r1, #1
    str r1, [r11, #G_RNG]
    /* last notes of the part -> r3 = starting note */
    add r2, r11, r7, lsl #1
    ldrh r1, [r2, #G_CUR]
    add r3, r11, r7
    ldrb r12, [r3, #G_HAS]
    cmp r12, #0
    bne go_has
    movs r12, #1
    strb r12, [r3, #G_HAS]
    strh r5, [r2, #G_CUR]
    strh r5, [r2, #G_PREV]
    mov r3, r5
    b go_from
go_has:
    cmp r1, r5
    beq go_same
    strh r1, [r2, #G_PREV]
    strh r5, [r2, #G_CUR]
    mov r3, r1
    b go_from
go_same:
    /* the same note: another voice holding it = the same note event
     * (voices per note), from the note before; else no glide */
    mov r3, r5
    ldr r1, =VREC
    movs r0, #0
gs_lp:
    cmp r0, r6
    beq gs_nx
    ldrb r12, [r1, #4]
    cmp r12, #1
    bne gs_nx
    ldrb r12, [r1, #5]
    cmp.w r12, r5, lsr #8
    it eq
    ldrheq r3, [r2, #G_PREV]
gs_nx:
    adds r1, #0x34
    adds r0, #1
    cmp r0, #6
    blo gs_lp
go_from:
    movs r0, #0
    cmp r9, #1
    beq go_glide
    cmp r9, #2
    beq go_legato
    cmp r9, #3
    beq go_drift
    b go_g
go_legato:
    ldr r1, =VREC
    movs r2, #0
gl_lp:
    cmp r2, r6
    beq gl_nx
    ldrb r12, [r1, #4]
    cmp r12, #1
    bne gl_nx
    ldrb r12, [r1, #5]
    cmp.w r12, r5, lsr #8
    bne go_glide
gl_nx:
    adds r1, #0x34
    adds r2, #1
    cmp r2, #6
    blo gl_lp
    b go_g
go_glide:
    /* G = (from - note) in log units: note << 8 -> * 2^24 / (12 * 256) */
    subs r0, r3, r5
    movw r1, #21845
    mul r0, r0, r1
    asrs r0, r0, #2
    b go_g
go_drift:
    bl gl_rand
    asrs r0, r0, #22
    movw r1, #27962
    mul r1, r1, r10
    mul r0, r0, r1
    asrs r0, r0, #9
go_g:
    /* r0 = G -> r1 = D */
    ldrb r1, [r8, #38]
    cmp r1, #99
    it hi
    movhi r1, #99
    cmp r1, #0
    it eq
    moveq r0, #0
    adr r2, gl_dtab
    ldr r1, [r2, r1, lsl #2]
    ldrb r2, [r8, #39]
    cbz r2, go_jit
    /* constant rate: the time is per octave */
    eor r2, r0, r0, asr #31
    sub r2, r2, r0, asr #31
    ldr r3, =SEMI
    udiv r2, r2, r3
    cmp r2, #1
    it lo
    movlo r2, #1
    udiv r1, r1, r2
    movs r3, #12
    umull r1, r2, r1, r3
    cmp r2, #0
    it ne
    mvnne r1, #0x80000000
    cmp r1, #0
    it lt
    mvnlt r1, #0x80000000
go_jit:
    cmp r10, #0
    beq go_store
    cmp r9, #1
    beq go_jit2
    cmp r9, #2
    bne go_store
go_jit2:
    mov r7, r0
    mov r3, r1
    bl gl_rand
    asrs r0, r0, #21
    mul r0, r0, r10
    asrs r2, r3, #17
    mul r0, r0, r2
    add r1, r3, r0, asr #1
    cmp r1, #0
    it le
    movle r1, r3
    mov r0, r7
go_store:
    /* no glide: the voice header stays as Korg left it (0, 0) */
    cmp r0, #0
    it eq
    moveq r1, #0
    str r0, [r4, #0x18]
    str r1, [r4, #0x1C]
    /* depth > 50: the operators of the voice apart from each other */
    subs r2, r10, #50
    ble go_drift_set
    movw r3, #8560
    mul r7, r2, r3
    add r8, r4, #0x98
    movs r9, #6
sc_lp:
    bl gl_rand
    asrs r0, r0, #21
    mul r0, r0, r7
    asrs r0, r0, #10
    ldr r1, [r8]
    add r1, r1, r0
    str r1, [r8]
    add r8, r8, #0x50
    subs r9, #1
    bne sc_lp
go_drift_set:
    add r3, r11, r6
    movs r1, #0
    cmp r10, #0
    beq go_flag
    movw r0, #296
    mul r0, r0, r10
    add r1, r11, r6, lsl #2
    str r0, [r1, #G_KICK]
    movs r1, #1
    /* no glide: the drift starts now */
    ldr r0, [r4, #0x18]
    cbnz r0, go_flag
    ldr r0, =DSLOW
    str r0, [r4, #0x1C]
    movs r1, #3
    b go_flag2
go_flag:
    /* glide without dEPt: flag 4 (G only) */
    ldr r0, [r4, #0x18]
    cmp r0, #0
    it ne
    orrne r1, r1, #4
go_flag2:
    strb r1, [r3, #G_FLAG]
    cbz r1, go_out
    /* a voice glides or drifts: the interrupt goes through GL_ISR */
    ldr r0, =ISR_LIT
    ldr r1, =GL_ISR
    str r1, [r0]
go_out:
    pop {r4, r5, r6, r7, r8, r9, r10, r11, pc}
    .ltorg

/* audio interrupt, every 4 samples while active: one voice (each one every
 * 24 samples). Flags: 1 drift on, 2 drifting (glide over), 4 glide only. */
.thumb_func
gl_tick:
    push {r4, r5, r6, lr}
    movw r6, #GLS
    ldrb r0, [r6, #G_RR]
    adds r0, #1
    cmp r0, #6
    it hs
    movhs r0, #0
    strb r0, [r6, #G_RR]
    add r5, r6, r0
    ldrb r1, [r5, #G_FLAG]
    cbz r1, gt_round
    ldr r4, =VOICES
    mov r2, #624
    mla r4, r0, r2, r4
    ldrb r2, [r4, #0xE]
    cbz r2, gt_stop
    /* decay */
    ldrd r2, r3, [r4, #0x18]
    smmul r3, r2, r3
    subs r2, r2, r3
    tst r1, #2
    bne gt_kick
    /* gliding: over at 2 cents */
    eor r3, r2, r2, asr #31
    sub r3, r3, r2, asr #31
    movw r12, #GL_DONE
    cmp r3, r12
    bhs gt_put
    tst r1, #1
    beq gt_stop
    ldr r3, =DSLOW
    str r3, [r4, #0x1C]
    movs r1, #3
    strb r1, [r5, #G_FLAG]
    b gt_put
gt_kick:
    push {r2}
    bl gl_rand
    pop {r2}
    asrs r0, r0, #21
    sub r3, r5, r6
    add r3, r6, r3, lsl #2
    ldr r3, [r3, #G_KICK]
    mul r0, r0, r3
    add r2, r2, r0, asr #10
gt_put:
    str r2, [r4, #0x18]
    b gt_round
gt_stop:
    movs r1, #0
    strb r1, [r5, #G_FLAG]
    str r1, [r4, #0x18]
gt_round:
    /* end of a round with no voice active: the literal back to mod_audio */
    ldrb r0, [r6, #G_RR]
    cmp r0, #5
    bne gt_out
    ldr r0, [r6, #G_FLAG]
    ldrh r1, [r6, #G_FLAG+4]
    orrs r0, r1
    bne gt_out
    ldr r0, =ISR_LIT
    ldr r1, =MOD_ENTRY
    str r1, [r0]
gt_out:
    pop {r4, r5, r6, pc}
    .ltorg

/* r0 = CC, r1 = value -> r0 = 0xFF if it was a glide CC (live program) */
.thumb_func
gl_cc:
    cmp r0, #5
    beq cc_time
    cmp r0, #65
    bne cc_no
    ldr r2, =EXT_LIVE
    ldrb r3, [r2, #37]
    cmp r1, #64
    bhs cc_on
    movs r3, #0
    b cc_put
cc_on:
    cmp r3, #0
    it eq
    moveq r3, #1
cc_put:
    strb r3, [r2, #37]
    movs r0, #0xFF
    bx lr
cc_time:
    ldr r2, =EXT_LIVE
    movs r3, #99
    mul r1, r1, r3
    movs r3, #127
    udiv r1, r1, r3
    strb r1, [r2, #38]
    movs r0, #0xFF
cc_no:
    bx lr
    .ltorg

    .align 2
/* D per 24 samples for GLti 0..99: 2^32 (1 - exp(-24 / tau)), tau = T / 3
 * at 50 kHz, T = 5 ms * 600 ^ ((t - 1) / 98) (time to arrive); 0 = no glide */
gl_dtab:
    .word 2147483647, 1074765778, 1015625727, 959237770, 905533665
    .word 854438997, 805874454, 759756988, 716000835, 674518433
    .word 635221217, 598020317, 562827160, 529553983, 498114273
    .word 468423129, 440397564, 413956750, 389022210, 365517970
    .word 343370665, 322509617, 302866880, 284377260, 266978318
    .word 250610344, 235216327, 220741904, 207135306, 194347287
    .word 182331052, 171042180, 160438542, 150480215, 141129395
    .word 132350315, 124109153, 116373948, 109114518, 102302369
    .word 95910623, 89913932, 84288402, 79011522, 74062089
    .word 69420140, 65066884, 60984642, 57156782, 53567666
    .word 50202588, 47047727, 44090095, 41317487, 38718440
    .word 36282186, 33998614, 31858230, 29852121, 27971922
    .word 26209781, 24558329, 23010653, 21560266, 20201082
    .word 18927393, 17733843, 16615412, 15567389, 14585358
    .word 13665177, 12802963, 11995075, 11238098, 10528834
    .word 9864282, 9241629, 8658239, 8111642, 7599521
    .word 7119706, 6670161, 6248980, 5854377, 5484675
    .word 5138306, 4813798, 4509774, 4224942, 3958091
    .word 3708087, 3473868, 3254437, 3048862, 2856269
    .word 2675837, 2506801, 2348439, 2200079, 2061090

/* EDIT, page A after EnG (0x27): name (4), block byte, max, kind (0 0..99,
 * 1 0..99 with 50 = 0, 2..5 and 7..8 names of 2 characters, 6 raw number) */
ext_desc:
    .ascii "FLtr"; .byte 2, 3, 2
    .ascii "CUtF"; .byte 3, 127, 0
    .ascii "rESo"; .byte 4, 127, 0
    .ascii "EnvA"; .byte 5, 126, 1
    .ascii "FAtK"; .byte 6, 127, 0
    .ascii "FdEC"; .byte 7, 127, 0
    .ascii "FSUS"; .byte 8, 127, 0
    .ascii "FrEL"; .byte 9, 127, 0
    .ascii "FtrK"; .byte 10, 100, 0
    .ascii "FvEL"; .byte 11, 127, 0
    .ascii "L1Fr"; .byte 12, 5, 3
    .ascii "L1rt"; .byte 13, 127, 0
    .ascii "L1dP"; .byte 14, 127, 0
    .ascii "L1to"; .byte 15, 3, 4
    .ascii "L1Sy"; .byte 16, 1, 5
    .ascii "L1dv"; .byte 17, 6, 6
    .ascii "L2Fr"; .byte 18, 5, 3
    .ascii "L2rt"; .byte 19, 127, 0
    .ascii "L2dP"; .byte 20, 127, 0
    .ascii "L2to"; .byte 21, 4, 4
    .ascii "L2Sy"; .byte 22, 1, 5
    .ascii "L2dv"; .byte 23, 6, 6
    .ascii "GLId"; .byte 37, 3, 7
    .ascii "GLti"; .byte 38, 99, 0
    .ascii "GLcU"; .byte 39, 1, 8
    .ascii "dEPt"; .byte 40, 99, 0
ext_names:
    .ascii "OFLPbPHP"              @ 2 filter type
    .ascii "SitrSUSdSqSH"          @ 3 LFO wave
    .ascii "CurEAMXFL1"            @ 4 LFO destination
    .ascii "OFOn"                  @ 5
    .ascii "OFOnLEdr"              @ 7 glide: OFF ON LEGATO DRIFT
    .ascii "tiSP"                  @ 8 curve: constant time / speed
    .align 2
ext_name_at:
    .byte 0, 8, 20, 30, 0, 34, 42
    .align 2
