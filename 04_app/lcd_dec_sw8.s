# ============================================================================
# File   : lcd_dec_sw8.s
# Author : NGUYEN DINH TRONG KHOI
# Muc dich:
#   Chuong trinh chay tren kit DE2 voi core RV32I, doc gia tri tu SW[7:0]
#   va hien len LCD dong 1 theo dang: "DEC: ___"
#   Trong do ___ la gia tri thap phan (0..255) cua 8 switch thap.
#
# Yeu cau tren kit DE2:
#   - Core RISC-V RV32I single-cycle da map MMIO nhu ben duoi.
#   - Nhap so bang SW[7:0].
#   - LCD duoc dieu khien qua cac thanh ghi MMIO tai base 0x10004000.
#   - Chuong trinh tu dong:
#       + Khoi tao LCD (clear, entry mode, display on),
#       + Lien tuc doc SW,
#       + Neu gia tri thay doi thi cap nhat lai chu "DEC: xxx" tren LCD.
# ============================================================================

# LCD DEC SW8 (RV32I)
# SW[7:0] -> in ra LCD "DEC: ___ "
# LCD MMIO:
#   LCD_DATA = 0x10004000 (ghi 1 byte ASCII)
#   LCD_CMD  = 0x10004004 (ghi 1 byte lenh)
#   LCD_STAT = 0x10004008 (doc, bit0=busy=1 khi LCD ban)
# SW MMIO:
#   SW       = 0x10010000 (doc 32-bit, dung 8 bit thap)
#
# KEY0 la reset phan cung (active-low) => khong can xu ly trong phan mem.

    .text
    .globl _start
_start:
    # Base
    lui     t0, 0x10004         # t0 = 0x10004000 (LCD base)
    lui     t1, 0x10010         # t1 = 0x10010000 (SW base)

# --- Cho LCD san sang (busy==0) ---
wait_boot:
    lw      t2, 8(t0)
    andi    t2, t2, 1
    bne     t2, x0, wait_boot

# --- Init LCD: Clear(0x01), EntryMode(0x06), DisplayON(0x0C) ---
    li      a0, 0x01
w1: lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, w1
    sw      a0, 4(t0)

    li      a0, 0x06
w2: lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, w2
    sw      a0, 4(t0)

    li      a0, 0x0C
w3: lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, w3
    sw      a0, 4(t0)

    # Hang so
    li      s4, 200             # dung cho tach hang tram
    li      s5, 100
    li      s6, 10
    li      s7, ' '             # space
    li      s8, '0'             # base cho ky tu so

    # last value (dat -1 de lan dau in)
    li      s1, -1

loop:
    # Doc SW va lay 8-bit thap
    lw      t3, 0(t1)
    andi    a0, t3, 0xFF

    # Neu giong lan truoc thi bo qua (tranh nhap nhay)
    beq     a0, s1, loop
    add     s1, a0, x0

    # Dat con tro ve dau dong 1 (DDRAM 0x00)
    li      a1, 0x80
wpos:
    lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, wpos
    sw      a1, 4(t0)

    # In "DEC: "
    li      a1, 'D'
wd0:lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, wd0
    sw      a1, 0(t0)
    li      a1, 'E'
wd1:lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, wd1
    sw      a1, 0(t0)
    li      a1, 'C'
wd2:lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, wd2
    sw      a1, 0(t0)
    li      a1, ':'
wd3:lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, wd3
    sw      a1, 0(t0)
    li      a1, ' '
wd4:lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, wd4
    sw      a1, 0(t0)

    # -------- Chuyen a0 (0..255) sang 3 chu so thap phan --------
    add     a2, a0, x0        # a2 = value
    li      a3, 0             # a3 = hundreds
    bltu    a2, s5, chk200    # <100 ?
    li      a3, 1
    sub     a2, a2, s5        # -100
    bltu    a2, s5, hund_done # <100 ?
    li      a3, 2
    sub     a2, a2, s5        # -200
    j       hund_done
chk200:
    # a3=0
hund_done:

    li      a4, 0             # a4 = tens
tloop:
    bltu    a2, s6, tdone
    sub     a2, a2, s6
    addi    a4, a4, 1
    j       tloop
tdone:
    add     a5, a2, x0        # a5 = ones

    # In hang tram (blank neu =0)
    beq     a3, x0, ph_blank
    add     a1, a3, s8        # '0'+a3
    j       ph_put
ph_blank:
    add     a1, s7, x0        # ' '
ph_put:
wh: lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, wh
    sw      a1, 0(t0)

    # In hang chuc (blank neu a3=0 va a4=0)
    bne     a3, x0, pt_digit
    beq     a4, x0, pt_blank
pt_digit:
    add     a1, a4, s8        # '0'+a4
    j       pt_put
pt_blank:
    add     a1, s7, x0        # ' '
pt_put:
wt: lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, wt
    sw      a1, 0(t0)

    # In hang don vi (luon la so)
    add     a1, a5, s8
wo: lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, wo
    sw      a1, 0(t0)

    # Them 1 space de ghi de khi so truoc dai hon
    add     a1, s7, x0
ws: lw      t2, 8(t0); andi t2, t2, 1; bne t2, x0, ws
    sw      a1, 0(t0)

    j       loop
