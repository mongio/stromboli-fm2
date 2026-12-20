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

/* Pd reciprocals for pd_itcm (ITCM): entry i = 512..1023 (top 10 bits of
 * the normalised divisor n) = 2^40 / i, exact at the start of each step, so
 * exact for DCW 0 (pure cosine) and at most 0.2 % high elsewhere */
    .align 2
pd_rtab:
    .word 2147483648, 2143297520, 2139127680, 2134974035, 2130836488, 2126714947, 2122609320, 2118519514
    .word 2114445438, 2110387001, 2106344115, 2102316688, 2098304633, 2094307862, 2090326289, 2086359825
    .word 2082408386, 2078471886, 2074550241, 2070643367, 2066751180, 2062873598, 2059010539, 2055161921
    .word 2051327664, 2047507687, 2043701910, 2039910256, 2036132644, 2032368998, 2028619239, 2024883292
    .word 2021161080, 2017452528, 2013757560, 2010076102, 2006408080, 2002753420, 1999112051, 1995483898
    .word 1991868891, 1988266958, 1984678028, 1981102032, 1977538899, 1973988560, 1970450946, 1966925989
    .word 1963413621, 1959913775, 1956426384, 1952951381, 1949488702, 1946038279, 1942600049, 1939173947
    .word 1935759908, 1932357870, 1928967768, 1925589541, 1922223125, 1918868460, 1915525484, 1912194135
    .word 1908874354, 1905566079, 1902269252, 1898983813, 1895709703, 1892446864, 1889195237, 1885954765
    .word 1882725390, 1879507056, 1876299706, 1873103284, 1869917734, 1866743001, 1863579030, 1860425766
    .word 1857283155, 1854151143, 1851029676, 1847918702, 1844818167, 1841728020, 1838648207, 1835578677
    .word 1832519380, 1829470263, 1826431275, 1823402368, 1820383490, 1817374591, 1814375623, 1811386537
    .word 1808407283, 1805437812, 1802478078, 1799528032, 1796587627, 1793656815, 1790735550, 1787823785
    .word 1784921474, 1782028570, 1779145029, 1776270804, 1773405851, 1770550125, 1767703582, 1764866176
    .word 1762037865, 1759218604, 1756408351, 1753607062, 1750814694, 1748031205, 1745256552, 1742490694
    .word 1739733588, 1736985194, 1734245470, 1731514374, 1728791868, 1726077909, 1723372457, 1720675474
    .word 1717986918, 1715306752, 1712634934, 1709971427, 1707316192, 1704669190, 1702030384, 1699399734
    .word 1696777203, 1694162755, 1691556350, 1688957954, 1686367527, 1683785035, 1681210440, 1678643707
    .word 1676084798, 1673533680, 1670990316, 1668454670, 1665926709, 1663406396, 1660893698, 1658388579
    .word 1655891006, 1653400944, 1650918360, 1648443220, 1645975491, 1643515139, 1641062131, 1638616435
    .word 1636178018, 1633746847, 1631322890, 1628906115, 1626496491, 1624093985, 1621698566, 1619310203
    .word 1616928864, 1614554519, 1612187138, 1609826688, 1607473140, 1605126464, 1602786629, 1600453607
    .word 1598127366, 1595807878, 1593495113, 1591189042, 1588889636, 1586596865, 1584310703, 1582031119
    .word 1579758086, 1577491575, 1575231558, 1572978008, 1570730897, 1568490197, 1566255880, 1564027920
    .word 1561806289, 1559590961, 1557381909, 1555179106, 1552982525, 1550792141, 1548607926, 1546429856
    .word 1544257904, 1542092045, 1539932252, 1537778500, 1535630765, 1533489021, 1531353242, 1529223404
    .word 1527099483, 1524981453, 1522869291, 1520762971, 1518662469, 1516567762, 1514478826, 1512395637
    .word 1510318170, 1508246403, 1506180312, 1504119874, 1502065065, 1500015863, 1497972245, 1495934187
    .word 1493901668, 1491874665, 1489853154, 1487837115, 1485826524, 1483821360, 1481821601, 1479827224
    .word 1477838209, 1475854534, 1473876177, 1471903116, 1469935331, 1467972801, 1466015504, 1464063419
    .word 1462116526, 1460174804, 1458238233, 1456306792, 1454380460, 1452459218, 1450543045, 1448631921
    .word 1446725826, 1444824741, 1442928645, 1441037520, 1439151345, 1437270102, 1435393770, 1433522331
    .word 1431655765, 1429794054, 1427937179, 1426085120, 1424237860, 1422395379, 1420557659, 1418724681
    .word 1416896428, 1415072880, 1413254020, 1411439830, 1409630292, 1407825388, 1406025099, 1404229410
    .word 1402438301, 1400651755, 1398869755, 1397092284, 1395319325, 1393550859, 1391786871, 1390027342
    .word 1388272257, 1386521599, 1384775350, 1383033494, 1381296015, 1379562896, 1377834120, 1376109672
    .word 1374389535, 1372673693, 1370962129, 1369254829, 1367551776, 1365852954, 1364158347, 1362467940
    .word 1360781718, 1359099664, 1357421763, 1355748000, 1354078359, 1352412826, 1350751385, 1349094022
    .word 1347440720, 1345791466, 1344146244, 1342505040, 1340867839, 1339234626, 1337605387, 1335980107
    .word 1334358772, 1332741367, 1331127879, 1329518292, 1327912594, 1326310769, 1324712805, 1323118686
    .word 1321528399, 1319941930, 1318359266, 1316780393, 1315205296, 1313633964, 1312066382, 1310502536
    .word 1308942414, 1307386002, 1305833287, 1304284256, 1302738895, 1301197193, 1299659134, 1298124708
    .word 1296593901, 1295066699, 1293543092, 1292023064, 1290506605, 1288993702, 1287484342, 1285978512
    .word 1284476201, 1282977395, 1281482084, 1279990254, 1278501893, 1277016989, 1275535531, 1274057506
    .word 1272582903, 1271111708, 1269643912, 1268179501, 1266718465, 1265260791, 1263806469, 1262355485
    .word 1260907830, 1259463491, 1258022457, 1256584717, 1255150260, 1253719074, 1252291148, 1250866471
    .word 1249445032, 1248026819, 1246611823, 1245200031, 1243791434, 1242386020, 1240983779, 1239584699
    .word 1238188770, 1236795982, 1235406323, 1234019784, 1232636354, 1231256022, 1229878778, 1228504612
    .word 1227133513, 1225765471, 1224400476, 1223038518, 1221679586, 1220323671, 1218970763, 1217620850
    .word 1216273925, 1214929975, 1213588993, 1212250968, 1210915890, 1209583749, 1208254536, 1206928241
    .word 1205604855, 1204284368, 1202966770, 1201652052, 1200340205, 1199031219, 1197725085, 1196421793
    .word 1195121335, 1193823700, 1192528880, 1191236866, 1189947649, 1188661219, 1187377568, 1186096686
    .word 1184818564, 1183543195, 1182270568, 1181000674, 1179733506, 1178469054, 1177207310, 1175948265
    .word 1174691910, 1173438237, 1172187236, 1170938901, 1169693221, 1168450189, 1167209796, 1165972034
    .word 1164736894, 1163504368, 1162274448, 1161047125, 1159822392, 1158600240, 1157380661, 1156163646
    .word 1154949189, 1153737280, 1152527912, 1151321076, 1150116765, 1148914972, 1147715687, 1146518903
    .word 1145324612, 1144132807, 1142943480, 1141756623, 1140572228, 1139390288, 1138210795, 1137033741
    .word 1135859120, 1134686922, 1133517142, 1132349771, 1131184802, 1130022228, 1128862041, 1127704234
    .word 1126548799, 1125395730, 1124245018, 1123096658, 1121950641, 1120806960, 1119665609, 1118526580
    .word 1117389866, 1116255460, 1115123355, 1113993544, 1112866020, 1111740776, 1110617806, 1109497102
    .word 1108378657, 1107262465, 1106148519, 1105036812, 1103927337, 1102820088, 1101715058, 1100612240
    .word 1099511628, 1098413215, 1097316994, 1096222959, 1095131103, 1094041421, 1092953904, 1091868548
    .word 1090785345, 1089704289, 1088625374, 1087548593, 1086473940, 1085401409, 1084330994, 1083262687
    .word 1082196484, 1081132377, 1080070361, 1079010430, 1077952576, 1076896795, 1075843080, 1074791425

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

/* 1.31.4: the wave tables of the EDIT moved here from the SRAM blob (full) */
/* 1.31.4 Pd, operators 1..6: OP1, OP2 the CZ shapes (SA Sq PU rE, dS double
 * sine, SP saw-pulse, r2 / r3 resonance with triangle / trapezoid window),
 * OP3 noise, OP4 DCW, OP5, OP6 unused */
pd_wave_names:
    .ascii "SASqPUrEdSSPr2r3"
    .ascii "SASqPUrEdSSPr2r3"
    .ascii "nononononononono"
    .ascii "dCdCdCdCdCdCdCdC"
    .ascii "----------------"
    .ascii "----------------"
pd_wave_max:
    .byte 7, 7, 0, 0, 0, 0
    .align 1
/* 1.29 VA, operators 1..6: names of the waves (2 characters, 8 each) */
va_wave_names:
    .ascii "SASqPUtrSiSiSiSi"
    .ascii "SASqPUtrSiSiSiSi"
    .ascii "S1S2nononononono"
    .ascii "PWPWPWPWPWPWPWPW"
    .ascii "PiPiPiPiPiPiPiPi"
    .ascii "----------------"
va_wave_max:
    .byte 4, 4, 2, 0, 0, 0
    .align 2

/* 1.31.4 OPERATOR +/- in EDIT (in place of 0x200129B4: ldrb r3, [r0, #4];
 * add r1, r3): r0 = Korg edit state, r1 = step. Operators 0..5 = OP1..OP6,
 * 6 = page A, going round (1.31.2). VA skips OP6, Pd OP5 and OP6: the
 * operators the engine does not use are never reached. Then the native
 * store of 0x200129A4. */
.equ OS_LIVE, 0x20004F5C
op_step:
    push {r4, r5}
    ldrb r3, [r0, #4]
    ldr r2, =OS_LIVE
    ldrb r2, [r2, #110]
    movs r4, #0
    tst r2, #0x80
    beq os_dir
    movs r4, #0x20
    tst r2, #0x40
    it ne
    movne r4, #0x30
os_dir:
    movs r5, #1
    cmp r1, #0
    it lt
    movlt r5, #-1
os_loop:
    cbz r1, os_done
    sub r1, r1, r5
os_next:
    add r3, r3, r5
    cmp r3, #6
    itt hi
    asrhi r2, r3, #31
    andhi r3, r2, #6
    lsr r2, r4, r3
    tst r2, #1
    bne os_next
    b os_loop
os_done:
    /* 1.31.6: on an operator the engine uses only in part, a parameter it
     * does not use (frequency, wave) moves to OLvL, the last one before */
    mov r1, r3
    mov r2, r3
    push {lr}
    bl pm_mask
    pop {lr}
    cmp r2, #6
    beq os_store
    ldrb r12, [r0, #2]
    lsr r12, r4, r12
    tst r12, #1
    beq os_store
    movs r12, #0x11
    strb r12, [r0, #2]
    movs r12, #0xff
    strb r12, [r0, #5]
    movs r12, #0
    strb r12, [r0, #6]
os_store:
    pop {r4, r5}
    ldr r12, =0x200129A5
    bx r12
    .ltorg

/* 1.31.5 ALGORITHM in VA and Pd: only the modes the engine has. In place of
 * the entry of the Korg setter 0x20014AF0 (cmp r0, #0x1f; push {r3-r7, lr};
 * r0 = knob 0..31, also from motion and MIDI): VA 8 positions -> modes 0..7,
 * Pd 4 positions -> 0..3 (MIX, OCT, RING, N2) over the whole travel. FM
 * unchanged (32 algorithms). Programs saved with 8..31 play as before (VA
 * reads algorithm & 7, Pd & 3). */
alg_limit:
    ldr r12, =OS_LIVE
    ldrb r12, [r12, #110]
    tst r12, #0x80
    beq al_go
    cmp r0, #0x1f
    bhi al_go
    tst r12, #0x40
    ite eq
    lsleq r0, r0, #3
    lslne r0, r0, #2
    lsrs r0, r0, #5
al_go:
    cmp r0, #0x1f
    push {r3, r4, r5, r6, r7, lr}
    ldr r12, =0x20014AF5
    bx r12
    .ltorg

/* 1.31.6 parameters the engine does not use: r2 = operator 0..5, 6 = page A
 * -> r4 = mask (bit n = parameter n of the operator, page A parameter
 * 0x16 + n), r12 clobbered. FM uses everything. VA: OP3 (sub / noise) no
 * frequency (OSCM FreC FrEf dEtU), OP4 (PWM) and OP5 (pitch of OSC2) are
 * envelopes: no frequency, no wave. Pd: OP3 (noise) and OP4 (DCW) no
 * frequency, no wave. VA and Pd: no FdbK (FM feedback) on page A. */
pm_mask:
    ldr r12, =OS_LIVE
    ldrb r12, [r12, #110]
    tst r12, #0x80
    beq pm_fm
    tst r12, #0x40
    ite eq
    adreq r4, pm_va
    adrne r4, pm_pd
    ldr r4, [r4, r2, lsl #2]
    bx lr
pm_fm:
    movs r4, #0
    bx lr
    .align 2
pm_va:
    .word 0, 0, 0x3C0000, 0x7C0000, 0x7C0000, 0, 0x100
pm_pd:
    .word 0, 0, 0x7C0000, 0x7C0000, 0, 0, 0x100

/* 1.31.6 PARAMETER +/- in EDIT (in place of 0x20012978: ldrb r2, [r0, #4];
 * cmp r2, #6): r0 = Korg edit state, r1 = step. Goes round like 1.31.2
 * (operators 0x00..0x16 WAvE, page A 0x16..0x41 dEPt) and skips the
 * parameters the engine does not use (pm_mask). Then the native stores
 * 0x20012958 (operator) / 0x20012968 (page A). */
par_step:
    push {r4, r5, lr}
    ldrb r2, [r0, #4]
    bl pm_mask
    cmp r2, #6
    ite eq
    ldrbeq r3, [r0, #3]
    ldrbne r3, [r0, #2]
    movs r5, #1
    cmp r1, #0
    it lt
    movlt r5, #-1
ps_loop:
    cbz r1, ps_done
    sub r1, r1, r5
ps_next:
    add r3, r3, r5
    cmp r2, #6
    beq ps_a
    cmp r3, #0x16
    itt hi
    asrhi r12, r3, #31
    andhi r3, r12, #0x16
    mov r12, r3
    b ps_chk
ps_a:
    cmp r3, #0x41
    it gt
    movgt r3, #0x16
    cmp r3, #0x16
    it lt
    movlt r3, #0x41
    sub r12, r3, #0x16
ps_chk:
    lsr r12, r4, r12
    tst r12, #1
    bne ps_next
    b ps_loop
ps_done:
    mov r1, r3
    cmp r2, #6
    pop {r4, r5, lr}
    ite eq
    ldreq r12, =0x20012969
    ldrne r12, =0x20012959
    bx r12
    .ltorg
