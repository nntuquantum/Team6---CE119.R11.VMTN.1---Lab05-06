# Trang thai dung chung:
#   $s5 = dia chi doc chuoi, $s6 = dia chi ghi ma tiep theo.
#   $s7 = d, so thanh ghi tam dang chua gia tri trong ma sinh ra.

# sum() -> trang thai, dia chi loi neu co
# Dau vao: $s5 tro vao vi tri doc; $s6 va $s7 la trang thai sinh ma.
# Ket qua: $v0 = 0 khi thanh cong; 1 = E1, 2 = E2, 3 = E3.
#          $v1 = dia chi byte bao loi khi $v0 khac 0.
# Thanh cong: $s7 tang 1 so voi luc vao.
# Co the doi qua loi goi: $a0-$a3, $t0-$t9, $v0-$v1, $s5-$s7.
# Bao toan $s0-$s4; luu va khoi phuc $ra, $sp bang khung 8 byte.
# Dung truc tiep: $t0 = hang '+' hoac '-'; $a0 = ky tu truyen gen_op.
# Khung: 0($sp) luu dau '+'/'-'; 4($sp) luu $ra.
# Goi factor, peek, gen_op.

.text
.globl sum
sum:
    addi $sp, $sp, -8
    sw   $ra, 4($sp)

    # Kiem tra factor
    jal factor
    bne $v0, 0, sum_done

    # Kiem tra dau "+"/ "-"
loop_check:
    jal peek
    beq $v0, 0x2B, sum_loop # Dau cong
    beq $v0, 0x2D, sum_loop # Dau truc
    li  $v0, 0
    j   sum_done

sum_loop:
    addi $s5, $s5, 1
    sw   $v0, 0($sp)
    jal  factor
    bne  $v0, $0, sum_done
    lw   $a0, 0($sp)        # op : dau "+" hoac "-"
    jal  gen_op
    j    loop_check
        
sum_done:
    lw   $ra, 4($sp)
    addi $sp, $sp , 8
    jr   $ra
