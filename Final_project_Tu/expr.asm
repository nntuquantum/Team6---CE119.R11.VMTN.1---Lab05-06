# Trang thai dung chung:
#   $s5 = dia chi doc chuoi, $s6 = dia chi ghi ma tiep theo.
#   $s7 = d, so thanh ghi tam dang chua gia tri trong ma sinh ra.

# expr() -> trang thai, dia chi loi neu co
# Dau vao: $s5 tro vao vi tri doc; $s6 va $s7 la trang thai sinh ma.
# Ket qua: $v0 = 0 khi thanh cong; 1 = E1, 2 = E2, 3 = E3.
#          $v1 = dia chi byte bao loi khi $v0 khac 0.
# Thanh cong: $s7 tang 1 so voi luc vao.
# Co the doi qua loi goi: $a0-$a3, $t0-$t9, $v0-$v1, $s5-$s7.
# Bao toan $s0-$s4; luu va khoi phuc $ra, $sp bang khung 8 byte.
# Dung truc tiep: $t0 = hang OP; $a0 = OP truyen gen_op.
# Nhom 6: m = 8, OP = '<' (ASCII 0x3C), neu m theo MSSV.
# Khung: 4($sp) luu $ra.
# Goi sum, peek, gen_op.

.text
.globl expr
expr:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)

    # Kiem tra sum
    jal sum
    bne $v0, $0, expr_done

expr_loop:
    jal   peek
    bne   $v0, 0x3C, expr_ok
    addi  $s5, $s5, 1
    jal   sum
    bne   $v0, $0, expr_done
    addiu $a0, $0, 0x3C
    jal   gen_op
    j     expr_loop
expr_ok:
    li $v0, 0
expr_done:
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra 

