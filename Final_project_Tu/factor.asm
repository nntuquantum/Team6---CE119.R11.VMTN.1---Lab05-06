# Trang thai dung chung:
#   $s5 = dia chi doc chuoi, $s6 = dia chi ghi ma tiep theo.
#   $s7 = d, so thanh ghi tam dang chua gia tri trong ma sinh ra.

# factor() -> trang thai, dia chi loi neu co
# Dau vao: $s5 tro vao vi tri doc; $s6 va $s7 la trang thai sinh ma.
# Ket qua: $v0 = 0 khi thanh cong; 1 = E1, 2 = E2, 3 = E3.
#          $v1 = dia chi byte bao loi khi $v0 khac 0.
# Thanh cong: $s7 tang 1 so voi luc vao.
# Co the doi qua loi goi: $a0-$a3, $t0-$t9, $v0-$v1, $s5-$s7.
# Bao toan $s0-$s4; luu va khoi phuc $ra, $sp bang khung 8 byte.
# Dung truc tiep: $a0 = hang so hoac chi so bien (a=0, ..., h=7).
# $t0 = hang so so sanh, $t1 = dau so, $t2 = gia tri tich luy,
# $t3 = ky tu/chu so, $t4 = gia tri tam khi nhan 10.
# Khung: 4($sp) luu $ra.
# Goi peek, expr, gen_const, gen_var.

.text

.globl factor
factor:

    addi $sp, $sp, -4
    sw   $ra, 0($sp)

    jal  peek      # $v0 dang giu gia tri ASCII cua ki tu sau peek

    # Kiem tra co phai chu so khong ?
    addiu $t0, $v0, -48
    sltiu $t0, $t0, 10
    bne   $t0, $zero, is_number

    # Kiem tra co phai ki tu khong
    addiu $t0, $v0, -97
    sltiu $t0, $t0, 8
    bne   $t0, $0, is_char

    # Kiem tra co phai mo ngoac tron khong
    beq $v0, 0x28, is_bracket


    # Tra ve loi syntax khi khong co ki tu hop le
    j E1
is_number:
    # $t0 luu vi tri doc, $t1 luu gia tri, $t2 luu number start
    move $t0, $s5
    addi $t1, $0, 0

is_number_loop:
    mul   $t1, $t1, 10
    lbu   $t2, 0($s5)
    addi  $t2, $t2, -48
    add   $t1, $t1, $t2
    li    $t3, 32767
    slt   $t3, $t3, $t1
    bne   $t3, $zero, E2
    addi  $s5, $s5, 1
    lbu   $t3, 0($s5)
still_number:
    addi  $t3, $t3, -48
    sltiu $t4, $t3, 10
    bne   $t4, $0, is_number_loop

check_depth:
    slti  $t4, $s7, 8
    move $v1, $t0
    beq  $t4, $0, E3

    move $a0, $t1
    jal  gen_const
    addi $v0, $0, 0
    j Done
is_char:
    # check_depth
    slti  $t4, $s7, 8
    move $v1, $s5
    beq  $t4, $0, E3

    addi $s5, $s5, 1
    addi $t0, $v0, -0x61
    move $a0, $t0
    jal  gen_var
    li   $v0, 0
    j    Done
is_bracket:
    addi $s5, $s5, 1
    jal  expr
    bne  $v0, 0, Done
    jal  peek
    bne  $v0, 0x29, E1
    addi $s5, $s5, 1

    move $v0, $0
    j Done

E1:
    addi $v0, $0, 1
    move $v1, $s5
    j Done

E2: 
    addi $v0, $0, 2
    move $v1, $t0
    j Done
E3:
    addi $v0, $0, 3
    # Viec tra ve $v1 da thuc hien o hai nhanh is_number va is_char

Done:
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra