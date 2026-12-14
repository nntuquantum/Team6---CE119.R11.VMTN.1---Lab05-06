# ==============================================================================
# CE119 - LAB 05 - NHOM 6 (m = 8, OP = '<' / slt, TR(d) = 8 + d)
# Phan TV1: Bo sinh ma may MIPS (enc_r, enc_i, emit, gen_*) + toi uu O1
#
# QUY UOC THANH GHI TOAN CUC CUA NHOM:
#   $s4 = co bat/tat toi uu O1 (0 = tat, 1 = bat)
#   $s5 = con tro vi tri doc chuoi (TV2, TV3 su dung - TV1 khong cham vao)
#   $s6 = con tro dia chi ghi lenh tiep theo trong vung code
#   $s7 = d (so luong thanh ghi tam dang chua gia tri, d = 0..7)
#   TR(d) = $t0..$t7 (tuong ung so hieu thanh ghi 8 + d)
# ==============================================================================

.data
vars: 	.word 18, 25, 3, 92, 0, 0, 0, 0	# Mang 8 bien a..h (a=18, b=25, c=3, d=92, e..h=0)
code: 	.space 512		# Vung nho chua ma may sinh ra (toi da 128 lenh x 4 byte)

.text
.globl main

# ==============================================================================
# main: Chuong trinh kiem thu Moc 1 - bien dich va chay thu: e = a + (b - 3)
# ==============================================================================
main:   
	li $s4, 0			# mode O1 (= 0 la tat, = 1 la bat)
	la $s6, code			# Khoi tao con tro ghi ma tai dau vung code
	li $s7, 0			# Khoi tao so thanh ghi tam dang dung d = 0
	
	# Sinh ma theo thu tu hau to (postfix) cho bieu thuc: a + (b - 3)
	li $a0, 0			# Tham so k = 0 (bien a)
	jal gen_var			# Sinh: lw $t0, 0($a0)        ; d = 1
	li $a0, 1			# Tham so k = 1 (bien b)
	jal gen_var			# Sinh: lw $t1, 4($a0)        ; d = 2
	li $a0, 3			# Tham so n = 3 (hang so 3)
	jal gen_const			# Sinh: addi $t2, $zero, 3    ; d = 3
	li $a0, '-'			# Phep tru: b - 3
	jal gen_op			# Sinh: sub $t1, $t1, $t2 (hoac addi $t1, $t1, -3 neu bat O1) ; d = 2
	li $a0, '+'			# Phep cong: a + (b - 3)
	jal gen_op			# Sinh: add $t0, $t0, $t1     ; d = 1
	li $a0, 4			# Tham so k = 4 (bien dich e)
	jal gen_end			# Sinh 3 lenh ket thuc: sw e, tra $v0, jr $ra
	 
	# Chay doan ma may vua sinh ra trong vung .data
	la $a0, vars 			# Truyen dia chi mang bien vars vao $a0
	la $t9, code 			# Nap dia chi bat dau vung code vao $t9
	jalr $t9			# Nhay vao vung code de thuc thi (ket qua tra ve trong $v0)
	
	# In ket qua tinh toan ra man hinh (e = 40)
	move $a0, $v0
	li $v0, 1			# Syscall 1: in so nguyen
	syscall
	
        li $v0, 10			# Syscall 10: ket thuc chuong trinh
        syscall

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
# gen_end: Sinh 3 lenh ket thuc thu tuc JIT (luu bien dich, tra $v0, jr $ra)
# Tham so : $a0 = chi so bien dich k (0..7)
# Ket qua : Ghi 3 lenh vao code, $s7 = $s7 - 1
# Thay doi: $a0-$a3, $v0, $t0-$t2, $s6, $s7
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
