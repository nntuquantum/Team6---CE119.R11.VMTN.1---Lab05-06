# ==============================================================================
#                  Cac thanh ghi $s dung chung trong CE119_Lab05_6
# ==============================================================================
# $s0: Chi so cua bien ben trai dau = (a = 0, ..., h = 7).
#      run_statement giu chi so nay de in ten bien sau khi chay ma da sinh.
# $s4: Co toi uu O1 (0 = tat, 1 = bat). Khoi tao bang 0, nhap '!' de dao co.
# $s5: Con tro doc chuoi nguon. compile khoi tao tu $a0.
# $s6: Dia chi ghi lenh tiep theo trong vung code. Moi lenh chiem 4 byte.
# $s7: So thanh ghi tam dang dung trong ma sinh ra (d = 0..8).
#      TR(i) la thanh ghi thu i trong day $t0 den $t7.
# ==============================================================================

.data
	vars: .word 18, 25, 3, 92, 0, 0, 0, 0		# Gia tri ban dau cua a, b, c, d, e, f, g, h
	prompt: .asciiz "> "
	input:  .space 81		# Toi da 80 ky tu va mot byte NUL
	.align 2
	code: .space 512		# Vung chua 128 lenh MIPS, moi lenh 4 byte
	O_str: .asciiz "O1 = "
	eq_str: .asciiz " = "
	err_str: .asciiz "Loi E"
	cot_str: .asciiz " tai cot "
	nl: .asciiz "\n"

# Sau cau demo chay lien tiep tren cung mang vars. Cau 6 dung e cua cau 2.
	demo1: .asciiz "e = a + 5"
	demo2: .asciiz "e = a + (b - 3)"
	demo3: .asciiz "f = d - b - c"
	demo4: .asciiz "g = a + b < d - 70"
	demo5: .asciiz "h = (a < b) + (c < d) - 1"
	demo6: .asciiz "e = e + 1"

    .align 2
    demo_list: .word demo1, demo2, demo3, demo4, demo5, demo6, 0

.text
.globl main
# ==============================================================================
# main: Khoi tao O1 va xu ly tung dong nhap
# Tham so : Khong co
# Ket qua : Nhap ! de dao O1, # de chay demo, dong trong de thoat.
# Thay doi: Truc tiep dung $s4, $a0, $a1, $v0, $t0, $ra.
# ==============================================================================
main:
	li $s4 0
input_loop:
	li $v0 4
	la $a0 prompt
	syscall
	li $v0 8
	la $a0 input
	li $a1 81
	syscall

	lbu $t0, 0($a0)		# Xet ky tu dau cua dong nhap

	beq $t0, 33, dao_toi_uu
	beq $t0, 10, exit
	beq $t0, 35, demo

	jal run_statement
	j input_loop

# ==============================================================================
# run_statement: Bien dich, in ma va chay mot cau gan
# Tham so : $a0 = dia chi chuoi nguon, $s4 = co O1
# Ket qua : Cap nhat vars va in ket qua, hoac in ma loi va cot bi sai.
# Thay doi: $a0-$a3, $v0-$v1, $t0-$t7, $s0, $s5-$s7
# Ngan xep: 0($sp) luu $ra de tro ve input_loop hoac demo.
# ==============================================================================
run_statement:
	addi $sp $sp -4
	sw $ra 0($sp)

	jal compile

	bne $v0 $zero print_err		# Neu co loi thi bo qua ca in ma va chay ma
	move $s0 $v1		# Giu chi so bien dich qua loi goi ma da sinh
	la $t0 code

# Duyet cac word tu code den truoc $s6. Moi dong in mot lenh dang hex.
print_code:
	lw $a0 0($t0)
	li $v0 34		# Syscall 34 in word o dang hex
	syscall

	la $a0 nl
	li $v0 4
	syscall

	addi $t0 $t0 4
	bne $t0 $s6 print_code		# $s6 tro ngay sau lenh cuoi cung

	la $t1 code
	la $a0 vars		# Truyen dia chi mang vars cho ma vua sinh
	jalr $t1		# Chay ma tai code, jr $ra se tro ve dong ke tiep
	move $t1 $v0		# Giu ket qua truoc khi dung $v0 cho syscall

	addi $a0 $s0 97		# Doi chi so 0..7 thanh ma ASCII cua a..h
	li $v0 11
	syscall

	la $a0 eq_str
	li $v0 4
	syscall

	move $a0 $t1
	li $v0 1
	syscall

	la $a0 nl
	li $v0 4
	syscall

run_statement_done:
	lw $ra 0($sp)
	addi $sp $sp 4
	jr $ra


# ==============================================================================
# compile: Phan tich cau gan theo dang bien = expr
# Tham so : $a0 = dia chi chuoi ket thuc bang NUL hoac LF, $s4 = co O1
# Ket qua : $v0 = 0, $v1 = chi so bien dich neu thanh cong.
#           Neu loi, $v0 = 1, 2 hoac 3 va $v1 = dia chi bao loi.
# Thay doi: $a0-$a3, $v0-$v1, $t0-$t5, $s5-$s7
# Ngan xep: 0($sp) luu chi so bien dich, 4($sp) luu $ra.
# ==============================================================================
compile:
	move $s5 $a0
	la $s6 code
	li $s7 0

	addi $sp $sp -8
	sw $ra 4($sp)

	jal peek

	addi $t0 $v0 -97		# Tru ma ASCII cua 'a' de lay chi so bien
	blt $t0 $zero compile_e1
	bgt $t0 7 compile_e1
	sw $t0 0($sp)
	addi $s5 $s5 1

	jal peek
	bne $v0 61 compile_e1		# Sau bien dich phai la dau '='
	addi $s5 $s5 1

	jal expr
	bne $v0 $zero compile_done


	jal peek
	beq $v0 0 compile_ok		# Chuoi demo ket thuc bang NUL
	beq $v0 10 compile_ok		# Dong nhap co the ket thuc bang LF
	j compile_e1

#TV2
# ==============================================================================
# peek: Bo qua dau cach va xem ky tu tiep theo
# Tham so : $s5 = vi tri dang doc
# Ket qua : $v0 = ma ASCII cua ky tu tai $s5, chua doc qua ky tu nay.
# Thay doi: $t0, $t1, $v0, $s5
# ==============================================================================
peek:
    	lbu $t0, 0($s5)
    	addi $t1, $t0, -0x20
    	beq $t1, $0, continue
    	move $v0, $t0
    	j return_compile

continue:
    	addi $s5, $s5, 1
    	j peek

# ==============================================================================
# expr: Phan tich sum va cac phep so sanh < tu trai sang phai
# Tham so : $s5 = dau bieu thuc, $s6 = vi tri ghi ma, $s7 = do sau
# Ket qua : $v0 = 0 khi thanh cong. Neu loi, $v0 = ma loi, $v1 = vi tri loi.
# Thay doi: $a0-$a3, $v0-$v1, $t0-$t5, $s5-$s7
# Moi lan goi luu $ra tai 0($sp). Phep + va - duoc xu ly trong sum.
# ==============================================================================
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
    	addiu $a0, $0, 0x3C		# Chi sinh slt sau khi da doc xong ve phai
    	jal   gen_op
    	j     expr_loop
expr_ok:
    	li $v0, 0
expr_done:
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

# ==============================================================================
# sum: Phan tich cac factor noi voi nhau boi dau + hoac -
# Tham so : $s5 = dau tong, $s6 = vi tri ghi ma, $s7 = do sau
# Ket qua : $v0 = 0 khi thanh cong. Neu loi, $v0 = ma loi, $v1 = vi tri loi.
# Thay doi: $a0-$a3, $v0-$v1, $t0-$t5, $s5-$s7
# Ngan xep: 0($sp) giu toan tu qua loi goi factor, 4($sp) luu $ra.
# ==============================================================================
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
    beq $v0, 0x2D, sum_loop # Dau tru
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

# ==============================================================================
# factor: Doc hang so, bien a..h hoac bieu thuc trong ngoac
# Tham so : $s5 = dau toan hang, $s6 = vi tri ghi ma, $s7 = do sau
# Ket qua : $v0 = 0 neu da sinh ma cho mot toan hang. Khi loi, $v1 tro den
#           vi tri loi va $v0 = 1 (cu phap), 2 (hang qua lon) hoac 3 (het TR).
# Thay doi: $a0-$a3, $v0-$v1, $t0-$t5, $s5-$s7
# Moi lan goi luu $ra tai 0($sp) de co the goi lai expr trong ngoac.
# ==============================================================================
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
    # $t0 tro den chu so dau de bao loi, $t1 giu gia tri, $t2 giu chu so moi
    move $t0, $s5
    addi $t1, $0, 0

is_number_loop:
    mul   $t1, $t1, 10		# n = n * 10 + chu so moi
    lbu   $t2, 0($s5)
    addi  $t2, $t2, -48
    add   $t1, $t1, $t2
    li    $t3, 32767
    slt   $t3, $t3, $t1
    bne   $t3, $zero, E2		# Bao loi ngay khi gia tri vuot 32767
    addi  $s5, $s5, 1
    lbu   $t3, 0($s5)
still_number:
    addi  $t3, $t3, -48
    sltiu $t4, $t3, 10
    bne   $t4, $0, is_number_loop

check_depth:
    slti  $t4, $s7, 8		# Can mot TR trong de nap hang so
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
    jal  expr		# Goi de quy de dich bieu thuc trong ngoac
    bne  $v0, 0, Done
    jal  peek
    bne  $v0, 0x29, E1		# Bieu thuc phai ket thuc bang ')'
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
#TV1


# ==============================================================================
# enc_r: Ma hoa lenh MIPS dinh dang R (op = 0, shamt = 0)
# Tham so : $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
# Ket qua : $v0 = ma may 32-bit
# Thay doi: $v0, $t0, $t1, $t2
# ==============================================================================
enc_r:	sll $t0, $a2, 11		# Dich rd vao bit 15..11
	sll $t1, $a1, 16		# Dich rt vao bit 20..16
	sll $t2, $a0, 21 		# Dich rs vao bit 25..21
	or $v0, $a3, $t0		# Ghep funct (bit 5..0) voi rd
	or $v0, $v0, $t1		# Ghep tiep rt
	or $v0, $v0, $t2		# Ghep tiep rs
	jr $ra 				# Tra ve thu tuc goi

# ==============================================================================
# enc_i: Ma hoa lenh MIPS dinh dang I (ho tro immediate am 16-bit bu 2)
# Tham so : $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate
# Ket qua : $v0 = ma may 32-bit
# Thay doi: $v0, $a3, $t0, $t1, $t2
# ==============================================================================
enc_i: 	andi $a3, $a3, 0xFFFF		# Giu 16 bit thap cua immediate (tranh tran bit 1 khi so am)
	sll $t0, $a2, 16		# Dich rt vao bit 20..16
	sll $t1, $a1, 21		# Dich rs vao bit 25..21
	sll $t2, $a0, 26 		# Dich op vao bit 31..26
	or $v0, $a3, $t0		# Ghep immediate voi rt
	or $v0, $v0, $t1		# Ghep tiep rs
	or $v0, $v0, $t2		# Ghep tiep op
	jr $ra				# Tra ve thu tuc goi

# ==============================================================================
# emit: Ghi 1 lenh ma may 32-bit vao vung code va tang con tro $s6 len 4 byte
# Tham so : $a0 = ma may 32-bit
# Ket qua : Ghi tai 0($s6), $s6 = $s6 + 4
# Thay doi: $s6
# ==============================================================================
emit: 	sw $a0, 0($s6)			# Luu ma may 32-bit vao o nho hien tai cua code
	addi $s6, $s6, 4		# Dich con tro ghi sang word ke tiep (+4 byte)
	jr $ra				# Tra ve thu tuc goi

# ==============================================================================
# gen_const: Sinh lenh nap hang so: addi TR(d), $zero, n va tang d
# Tham so : $a0 = hang so n (0..32767)
# Ket qua : Ghi 1 lenh vao code, $s7 = $s7 + 1
# Thay doi: $a0-$a3, $v0, $t0-$t2, $s6, $s7
# ==============================================================================
gen_const:	addi $sp, $sp, -4	# Cap phat 4 byte stack de luu $ra
		sw $ra, 0($sp)

		move $a3, $a0		# immediate = n
		li $a0, 0x8		# opcode = 0x8 (addi)
		li $a1, 0  		# rs = 0 ($zero)
		addi $a2, $s7, 8	# rt = TR(d) = 8 + d
		addi $s7, $s7, 1	# Tang so thanh ghi tam dang dung: d++
		jal enc_i		# Ma hoa lenh addi
		move $a0, $v0
		jal emit		# Ghi lenh vao vung code

		lw $ra, 0($sp)		# Khoi phuc $ra va giai phong stack
		addi $sp, $sp, 4
		jr $ra

# ==============================================================================
# gen_var: Sinh lenh doc bien thu k: lw TR(d), 4k($a0) va tang d
# Tham so : $a0 = chi so bien k (0..7 tuong ung a..h)
# Ket qua : Ghi 1 lenh vao code, $s7 = $s7 + 1
# Thay doi: $a0-$a3, $v0, $t0-$t2, $s6, $s7
# ==============================================================================
gen_var:	addi $sp, $sp, -4	# Cap phat 4 byte stack de luu $ra
		sw $ra, 0($sp)

		sll $a0, $a0, 2		# Tinh offset byte = k * 4
		move $a3, $a0		# immediate = 4 * k
		li $a0, 0x23		# opcode = 0x23 (lw)
		li $a1, 4		# rs = 4 ($a0 - dia chi mang vars)
		addi $a2, $s7, 8	# rt = TR(d) = 8 + d
		addi $s7, $s7, 1	# Tang so thanh ghi tam dang dung: d++
		jal enc_i		# Ma hoa lenh lw
		move $a0, $v0
		jal emit		# Ghi lenh vao vung code

		lw $ra, 0($sp)		# Khoi phuc $ra va giai phong stack
		addi $sp, $sp, 4
		jr $ra

# ==============================================================================
# gen_op: Sinh lenh tinh TR(d-2) = TR(d-2) op TR(d-1), co ho tro toi uu O1
# Tham so : $a0 = ky tu phep toan ('+', '-', '<')
# Ket qua : Ghi 1 lenh (hoac gop voi lenh addi truoc neu bat O1), $s7 = $s7 - 1
# Thay doi: $a0-$a3, $v0, $t0-$t5, $s6, $s7
# ==============================================================================
gen_op:	addi $sp, $sp, -4		# Cap phat 4 byte stack de luu $ra
		sw $ra, 0($sp)

		seq $t0, $a0, '+'	# $t0 = 1 neu phep toan la '+'
		seq $t1, $a0, '-'	# $t1 = 1 neu phep toan la '-'

		# --- Truong hop 1: Phep cong '+' ---
		bne $t0, 1, else_if	# Neu khong phai '+' thi kiem tra '-'
		li $a3, 0x20		# funct = 0x20 (add)
		beq $s4, $zero, next	# Neu O1 dang tat ($s4 == 0) -> sinh lenh R binh thuong

		# Giai ma nguoc lenh vua ghi tai -4($s6) de kiem tra mau: addi TR(d-1), $zero, imm
		lw $t0, -4($s6)		# Doc ma may 32-bit cua lenh ngay truoc do
		andi $t1, $t0, 0xFFFF	# Tach 16 bit immediate (hang so n)
		srl $t0, $t0, 16
		andi $t2, $t0, 0x1F	# Tach 5 bit rt
		srl $t0, $t0, 5
		andi $t3, $t0, 0x1F 	# Tach 5 bit rs
		srl $t0, $t0, 5
		andi $t4, $t0, 0x3F	# Tach 6 bit opcode
		addi $t5, $s7, 7	# Tinh so hieu TR(d - 1) = 8 + d - 1
		bne $t4, 0x8, next	# Khong phai lenh addi (0x8) -> bo qua O1
		bne $t3, $zero, next	# rs khong phai $zero (0) -> bo qua O1
		bne $t2, $t5, next  	# rt khong phai TR(d - 1) -> bo qua O1

		# Thoa dieu kien O1: xoa lenh addi cu va ghi de lenh addi TR(d-2), TR(d-2), imm
		addi $s6, $s6, -4	# Lui con tro code lai 4 byte de xoa lenh cu
		addi $t0, $s7, 6	# Tinh so hieu TR(d - 2) = 8 + d - 2
		li $a0, 0x8		# opcode = 0x8 (addi)
		move $a1, $t0		# rs = TR(d - 2)
		move $a2, $t0		# rt = TR(d - 2)
		move $a3, $t1		# immediate = +n
		addi $s7, $s7, -1	# Giam so thanh ghi tam dang dung: d--
		jal enc_i		# Ma hoa lenh addi toi uu
		move $a0, $v0
		jal emit		# Ghi de vao vung code
		j end_gen_op

		# --- Truong hop 2: Phep tru '-' ---
else_if:
		bne $t1, 1, else	# Neu khong phai '-' thi la toan tu '<' cua nhom
		li $a3, 0x22		# funct = 0x22 (sub)
		beq $s4, $zero, next	# Neu O1 dang tat ($s4 == 0) -> sinh lenh R binh thuong

		# Giai ma nguoc lenh vua ghi tai -4($s6) de kiem tra mau: addi TR(d-1), $zero, imm
		lw $t0, -4($s6)		# Doc ma may 32-bit cua lenh ngay truoc do
		andi $t1, $t0, 0xFFFF	# Tach 16 bit immediate (hang so n)
		srl $t0, $t0, 16
		andi $t2, $t0, 0x1F	# Tach 5 bit rt
		srl $t0, $t0, 5
		andi $t3, $t0, 0x1F 	# Tach 5 bit rs
		srl $t0, $t0, 5
		andi $t4, $t0, 0x3F	# Tach 6 bit opcode
		addi $t5, $s7, 7	# Tinh so hieu TR(d - 1) = 8 + d - 1
		bne $t4, 0x8, next	# Khong phai lenh addi (0x8) -> bo qua O1
		bne $t3, $zero, next	# rs khong phai $zero (0) -> bo qua O1
		bne $t2, $t5, next  	# rt khong phai TR(d - 1) -> bo qua O1

		# Thoa dieu kien O1: doi dau thanh -n va ghi de lenh addi TR(d-2), TR(d-2), -n
		addi $s6, $s6, -4	# Lui con tro code lai 4 byte de xoa lenh cu
		addi $t0, $s7, 6	# Tinh so hieu TR(d - 2) = 8 + d - 2
		sub $t1, $zero, $t1	# Doi dau hang so: immediate = -n
		li $a0, 0x8		# opcode = 0x8 (addi)
		move $a1, $t0		# rs = TR(d - 2)
		move $a2, $t0		# rt = TR(d - 2)
		move $a3, $t1		# immediate = -n
		addi $s7, $s7, -1	# Giam so thanh ghi tam dang dung: d--
		jal enc_i		# Ma hoa lenh addi toi uu
		move $a0, $v0
		jal emit		# Ghi de vao vung code
		j end_gen_op

		# --- Truong hop 3: Toan tu nhom '<' (m = 8, khong toi uu O1) ---
else:	li $a3, 0x2a		# funct = 0x2a (slt)

		# --- Sinh lenh dinh dang R chuan: op TR(d-2), TR(d-2), TR(d-1) ---
next:		addi $t0, $s7, 6	# $t0 = TR(d - 2) = 8 + d - 2
		addi $t1, $s7, 7  	# $t1 = TR(d - 1) = 8 + d - 1
		move $a0, $t0		# rs = TR(d - 2)
		move $a1, $t1		# rt = TR(d - 1)
		move $a2, $t0		# rd = TR(d - 2)
		addi $s7, $s7, -1	# Giam so thanh ghi tam dang dung: d--
		jal enc_r		# Ma hoa lenh R (add / sub / slt)
		move $a0, $v0
		jal emit		# Ghi lenh vao vung code

end_gen_op:	lw $ra, 0($sp)	# Khoi phuc $ra va giai phong stack
		addi $sp, $sp, 4
		jr $ra

# ==============================================================================
# gen_end: Sinh ba lenh cuoi cua cau gan (sw, add, jr)
# Tham so : $a0 = chi so bien dich k, $s7 = 1 (ket qua o TR(0))
# Ket qua : Ma sinh ra ghi vars[k], tra gia tri qua $v0 roi quay ve.
# Thay doi: $a0-$a3, $v0, $t0-$t2, $s6, $s7 (ve 0)
# ==============================================================================
gen_end:
		addi $sp, $sp, -4	# Cap phat 4 byte stack de luu $ra
		sw $ra, 0($sp)

		# 1. Sinh lenh luu ket qua vao vars[k]: sw TR(0), 4k($a0)
		sll $a0, $a0, 2		# Offset = 4 * k
		move $a3, $a0		# immediate = 4 * k
		li $a0, 0x2b		# opcode = 0x2b (sw)
		li $a1, 4		# rs = 4 ($a0 - dia chi mang vars)
		li $a2, 8		# rt = 8 (TR(0) = $t0)
		addi $s7, $s7, -1	# Giam d ve 0
		jal enc_i		# Ma hoa lenh sw
		move $a0, $v0
		jal emit		# Ghi lenh vao vung code

		# 2. Sinh lenh chuyen ket qua vao thanh ghi tra ve: add $v0, TR(0), $zero
		li $a3, 0x20		# funct = 0x20 (add)
		li $a0, 8		# rs = 8 (TR(0) = $t0)
		li $a1, 0		# rt = 0 ($zero)
		li $a2, 2		# rd = 2 ($v0)
		jal enc_r		# Ma hoa lenh add
		move $a0, $v0
		jal emit		# Ghi lenh vao vung code

		# 3. Sinh lenh quay ve chuong trinh chinh: jr $ra
		li $a3, 0x08		# funct = 0x08 (jr)
		li $a0, 31		# rs = 31 ($ra)
		li $a1, 0		# rt = 0
		li $a2, 0		# rd = 0
		jal enc_r		# Ma hoa lenh jr
		move $a0, $v0
		jal emit		# Ghi lenh vao vung code

		lw $ra, 0($sp)		# Khoi phuc $ra va giai phong stack
		addi $sp, $sp, 4
		jr $ra


# Cac nhanh ket thuc cua compile cung khoi phuc khung ngan xep 8 byte.
compile_ok:
	lw $a0 0($sp)
	jal gen_end
	li $v0 0
	lw $v1 0($sp)
	j compile_done

compile_e1:
	li $v0 1
	move $v1 $s5
compile_done:
	lw $ra 4($sp)
	addi $sp $sp 8
	jr $ra

# peek tra ve noi goi qua $ra, khong dung khung ngan xep cua compile.
return_compile:
	jr $ra

# Nhanh loi cua run_statement. $v0 la ma loi, $v1 tro den vi tri sai.
# Cot trong dong nhap = dia chi loi - dia chi input + 1 (dem tu cot 1).
# Dung $t0-$t2, $a0, $v0 roi ve run_statement_done de khoi phuc $ra.
print_err:
	move $t0 $v0
	la $t1 input
	sub $t2 $v1 $t1
	addi $t2 $t2 1

	la $a0 err_str
	li $v0 4
	syscall

	move $a0 $t0
	li $v0 1
	syscall

	la $a0 cot_str
	li $v0 4
	syscall

	move $a0 $t2
	li $v0 1
	syscall

	la $a0 nl
	li $v0 4
	syscall

	j run_statement_done


exit:
	li $v0 10
	syscall

# Nhanh '!': dao bit thap cua $s4, in trang thai O1 moi va cho nhap tiep.
dao_toi_uu:
	xori $s4 $s4 1
	la $a0 O_str
	li $v0 4
	syscall

	move $a0 $s4
	li $v0 1
	syscall

	la $a0 nl
	li $v0 4
	syscall

	j input_loop

# Nhanh '#': in va chay tung cau tren cung mang vars, giu nguyen co O1.
# Luu con tro bang tren stack vi run_statement co the thay doi cac thanh ghi $t.
demo:
    addi $sp $sp -4
    la $t0 demo_list
demo_loop:
    lw $a0 0($t0)           # Dia chi chuoi tiep theo, 0 la het danh sach
    beq $a0 $zero demo_done
    addi $t0 $t0 4
    sw $t0 0($sp)
    jal print_demo          # $a0 van tro den chuoi vua in
    jal run_statement
    lw $t0 0($sp)
    j demo_loop
demo_done:
    addi $sp $sp 4
    j input_loop

# ==============================================================================
# print_demo: In cau gan va xuong dong
# Tham so : $a0 = dia chi chuoi demo
# Ket qua : $a0 van tro den chuoi demo de run_statement bien dich.
# Thay doi: $t0, $v0
# ==============================================================================
print_demo:
	move $t0 $a0		# Giu dia chi bieu thuc trong luc in ky tu xuong dong
	li $v0 4
	syscall
	la $a0 nl
	syscall
	move $a0 $t0		# Tra lai dia chi chuoi truoc khi ve demo
	jr $ra
