# Trang thai dung chung:
#   $s5 = dia chi doc chuoi, $s6 = dia chi ghi ma tiep theo.
#   $s7 = d, so thanh ghi tam dang chua gia tri trong ma sinh ra.

# peek() -> ky tu ASCII hien tai
# Dau vao: $s5 tro vao vi tri doc.
# Ket qua: $v0 = byte ASCII sau khi bo qua cac dau cach (0x20).
#          $s5 dung tai byte vua tra ve, ke ca LF hoac NUL.
# Thanh ghi thay doi: $s5, $v0, $t0 - $t1.
# Thu tuc la, giu nguyen $ra, $sp, $s6, $s7.

.text
.globl peek
peek:

    lbu $t0, 0($s5)
    addi $t1, $t0, -0x20
    beq $t1, $0, continue
    move $v0, $t0
    j done
continue:
    addi $s5, $s5, 1
    j peek
done:
    jr $ra