# ==========================================================================
# 				Cac thanh ghi $s dung chung trong cac chuong trinh
# ==========================================================================
# $s0: Chi so bien dich (a = 0, ..., h = 7).
#      Main_final va Interactive dung de in ten bien sau khi chay ma.
#      CompileBenchmark khong dung thanh ghi nay.

# $s4: Co toi uu O1 (0 = tat, 1 = bat).
#      Ca ba ban khoi tao bang 0. Chi Interactive cho phep doi co bang '!'.

# $s5: Con tro doc chuoi. compile khoi tao tu $a0.
# $s6: Con tro ghi lenh tiep theo trong vung code.
# $s7: So thanh ghi tam dang dung trong ma sinh ra ($t0 den $t7).
# ==========================================================================
.data
	vars: .word 18, 25, 3, 92, 0, 0, 0, 0
	
	prompt: .asciiz "> "
	input:  .space 81
	.align 2
	code: .space 512
	
	eq_str: .asciiz " = "
	err_str: .asciiz "Loi E"
	cot_str: .asciiz " tai cot "
	nl: .asciiz "\n"
.text
.globl main
main:
	# In ra ki tu ">" de san sang nhap
	li $s4 0
	li $v0 4
	la $a0 prompt
	syscall

	# Syscall cho phep nhap vao chuoi bieu thuc do dai toi da la 81 byte
	li $v0 8
	la $a0 input
	li $a1 81
	syscall
	
	# Khoi tao $v0 nhay vao phan compile
	li $v0 0
	jal compile
	

	# Neu khong bien dich thanh cong thi nhay vao nhanh in loi (error)
	bne $v0 $zero print_err
	move $s0 $v1
	la $t0 code
	
print_code:
	# In ra code - cac cum hex 32 bit
	lw $a0 0($t0)
	li $v0 34 
	syscall 
	# Xuong dong
	la $a0 nl
	li $v0 4
	syscall
	# nhay qua lenh tiep theo, neu nhu chua la vi tri cuoi cung thi tiep tuc in
	addi $t0 $t0 4
	bne $t0 $s6 print_code
	
	#In xong ma code roi thi bat dau chay cac lenh trong vung .code
	la $t1 code 
	la $a0 vars
	jalr $t1

	# Chay xong thi luu gia tri v0 vao t1
	move $t1 $v0
	
	# Doi tu chi so bien thanh ki tu bien ASCII
	addi $a0 $s0 97 
	li $v0 11 
	syscall 

	# In dau bang	
	la $a0 eq_str
	li $v0 4
	syscall
	# In ra gia tri cua ve phai
	move $a0 $t1
	li $v0 1
	syscall
	# In ra \n
	la $a0 nl
	li $v0 4
	syscall
	
	j exit

compile:
	# Truyen a0 vao s5, a0 chua dia chi dau vung dem input ma user vua nhap vao
	move $s5 $a0
	la $s6 code
	li $s7 0
	
	# Store dia chi de nhay ve
	addi $sp $sp -8
	sw $ra 4($sp)
	
	jal peek
	
	# Lay gia tri bien va kiem tra co thuoc [a,h] khong
	addi $t0 $v0 -97
	blt $t0 $zero compile_e1
	bgt $t0 7 compile_e1
	# Luu lai gia tri bien do vao 0($sp)
	sw $t0 0($sp) 
	# Nhay qua vi tri tiep theo
	addi $s5 $s5 1
	  
	jal peek
	# Kiem tra co phai dau bang hay khong
	bne $v0 61 compile_e1
	addi $s5 $s5 1	
	

	# Xu li ve ben phai
	jal expr 
	bne $v0 $zero compile_done
	
	# Null hoac endline thi tra ve thanh cong, vi expr se tra ve ma trang thai trong $v0 neu bien dich xong 
	# Neu compile phat hien mot gia tri khac null va endline thi tra ve ma loi, chang han e = b 3
	jal peek
	beq $v0 0 compile_ok
	beq $v0 10 compile_ok
	j compile_e1

#TV2
peek:
		#Kiem tra ki tu tai $s5
    	lbu $t0, 0($s5)
		#Dau cach thi bo qua
    	addi $t1, $t0, -0x20
    	beq $t1, $0, continue
		#Gap ki tu thi tra ve
    	move $v0, $t0
		#Return_compile la nhan chung cho viec quay ve dia chi luu trong $ra
    	j return_compile
    
continue:
    	addi $s5, $s5, 1
    	j peek
    
expr:
    	addi $sp, $sp, -4
    	sw   $ra, 0($sp)

    	# Kiem tra sum
    	jal sum
    	bne $v0, $0, expr_done

expr_loop:
    	jal   peek
		# Tim ki tu '<' neu khong co thi tra ve, co thi doc tiep ve phai
    	bne   $v0, 0x3C, expr_ok
    	addi  $s5, $s5, 1
		# Doc tiep ve phai 
    	jal   sum
    	bne   $v0, $0, expr_done
		# Doc xong ve phai roi thi tao ra dau '<', sau do loop tiep den khi khong doc duoc nua
    	addiu $a0, $0, 0x3C
    	jal   gen_op
    	j     expr_loop
expr_ok:
		# OK roi thi tra ve ma thanh cong
    	li $v0, 0
expr_done:
	# Done thi nhay ve cho cu
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra 
    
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
    sw   $v0, 0($sp)		# Cat dau vao trong stack de goi factor
    jal  factor
    bne  $v0, $0, sum_done
    lw   $a0, 0($sp)        # op : dau "+" hoac "-"
    jal  gen_op				# Doc xong ve phai thi tra ve hai so va dau, sau do duyet tiep den khi het chuoi
    j    loop_check
        
sum_done:
    lw   $ra, 4($sp)
    addi $sp, $sp , 8
    jr   $ra
    
factor:

    addi $sp, $sp, -4
    sw   $ra, 0($sp)

    jal  peek      # $v0 dang giu gia tri ASCII cua ki tu sau peek

    # Kiem tra co phai chu so khong ? Chu so se thuoc [0,9]
    addiu $t0, $v0, -48
    sltiu $t0, $t0, 10
    bne   $t0, $zero, is_number

    # Kiem tra co phai ki tu khong  ? Tru 97 de kiem tra bien [a,h]
    addiu $t0, $v0, -97
    sltiu $t0, $t0, 8
    bne   $t0, $0, is_char

    # Kiem tra co phai mo ngoac tron khong ? 0x28 la ASCII cua '('
    beq $v0, 0x28, is_bracket

	# Neu ki tuc factor doc dung khac 
    # Tra ve loi syntax khi khong co ki tu hop le
    j E1
is_number:
    # $t0 luu vi tri doc, $t1 luu gia tri, $t2 luu number start
    move $t0, $s5
    addi $t1, $0, 0

is_number_loop:
	# t1 luu val 
    mul   $t1, $t1, 10
    lbu   $t2, 0($s5)
    addi  $t2, $t2, -48

	# val = val*10 + so dang doc
    add   $t1, $t1, $t2

	# Kiem tra overflow
    li    $t3, 32767
    slt   $t3, $t3, $t1
    bne   $t3, $zero, E2

	# Kiem tra ki tu tiep theo co con la so khong 
    addi  $s5, $s5, 1
    lbu   $t3, 0($s5)
still_number:
    addi  $t3, $t3, -48
    sltiu $t4, $t3, 10
    bne   $t4, $0, is_number_loop


check_depth:	# Check xem so bien tam da > 8 chua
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
    beq  $t4, $0, E3        # Du roi thi xuat ma loi 

    addi $s5, $s5, 1
    addi $t0, $v0, -0x61    # - 97 de tra ve chi so a->0, ... h->7
    move $a0, $t0
    jal  gen_var
    li   $v0, 0
    j    Done
is_bracket:
    addi $s5, $s5, 1		# Neu gap ngoac thi goi expr
    jal  expr
    bne  $v0, 0, Done
    jal  peek				# Kiem tra sau ve phai den het
    bne  $v0, 0x29, E1		# Neu khong la dau ')' thi tra ve ma loi 
    addi $s5, $s5, 1        # Dung thi tra ve ma thanh cong va move pointer sang vi tri tiep theo 

    move $v0, $0
    j Done

#   Ma E1 la loi cu phap, E2 la Overflow, E3 la nhieu hon 8 temporary registers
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
	sll $t1, $a1, 16			# Dich rt vao bit 20..16
	sll $t2, $a0, 21 			# Dich rs vao bit 25..21
	or $v0, $a3, $t0			# Ghep funct (bit 5..0) voi rd
	or $v0, $v0, $t1			# Ghep tiep rt
	or $v0, $v0, $t2			# Ghep tiep rs
	jr $ra 						# Tra ve thu tuc goi

# ==============================================================================
# enc_i: Ma hoa lenh MIPS dinh dang I (ho tro immediate am 16-bit bu 2)
# Tham so : $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate
# Ket qua : $v0 = ma may 32-bit
# Thay doi: $v0, $a3, $t0, $t1, $t2
# ==============================================================================
enc_i: 	andi $a3, $a3, 0xFFFF		# Giu 16 bit thap cua immediate (tranh tran bit 1 khi so am)
	sll $t0, $a2, 16				# Dich rt vao bit 20..16
	sll $t1, $a1, 21				# Dich rs vao bit 25..21
	sll $t2, $a0, 26 				# Dich op vao bit 31..26
	or $v0, $a3, $t0				# Ghep immediate voi rt
	or $v0, $v0, $t1				# Ghep tiep rs
	or $v0, $v0, $t2				# Ghep tiep op
	jr $ra							# Tra ve thu tuc goi

# ==============================================================================
# emit: Ghi 1 lenh ma may 32-bit vao vung code va tang con tro $s6 len 4 byte
# Tham so : $a0 = ma may 32-bit
# Ket qua : Ghi tai 0($s6), $s6 = $s6 + 4
# Thay doi: $s6
# ==============================================================================
emit: 	
	sw $a0, 0($s6)					# Luu ma may 32-bit vao o nho hien tai cua code
	addi $s6, $s6, 4				# Dich con tro ghi sang word ke tiep (+4 byte)
	jr $ra							# Tra ve thu tuc goi
	
# ==============================================================================
# gen_const: Sinh lenh nap hang so: addi TR(d), $zero, n va tang d
# Tham so : $a0 = hang so n (0..32767)
# Ket qua : Ghi 1 lenh vao code, $s7 = $s7 + 1
# Thay doi: $a0-$a3, $v0, $t0-$t2, $s6, $s7
# ==============================================================================
gen_const:	
		addi $sp, $sp, -4	# Cap phat 4 byte stack de luu $ra
		sw $ra, 0($sp)
		
		move $a3, $a0		# immediate = n
		li $a0, 0x8			# opcode = 0x8 (addi)
		li $a1, 0  			# rs = 0 ($zero)
		addi $a2, $s7, 8	# rt = TR(d) = 8 + d
		addi $s7, $s7, 1	# Tang so thanh ghi tam dang dung: d++
		jal enc_i			# Ma hoa lenh addi
		move $a0, $v0
		jal emit			# Ghi lenh vao vung code
		
		lw $ra, 0($sp)		# Khoi phuc $ra va giai phong stack
		addi $sp, $sp, 4
		jr $ra

# ==============================================================================
# gen_var: Sinh lenh doc bien thu k: lw TR(d), 4k($a0) va tang d
# Tham so : $a0 = chi so bien k (0..7 tuong ung a..h)
# Ket qua : Ghi 1 lenh vao code, $s7 = $s7 + 1
# Thay doi: $a0-$a3, $v0, $t0-$t2, $s6, $s7
# ==============================================================================
gen_var:	
		addi $sp, $sp, -4	# Cap phat 4 byte stack de luu $ra
		sw $ra, 0($sp)

		sll $a0, $a0, 2		# Tinh offset byte = k * 4
		move $a3, $a0		# immediate = 4 * k
		li $a0, 0x23		# opcode = 0x23 (lw)
		li $a1, 4			# rs = 4 ($a0 - dia chi mang vars)
		addi $a2, $s7, 8	# rt = TR(d) = 8 + d
		addi $s7, $s7, 1	# Tang so thanh ghi tam dang dung: d++
		jal enc_i			# Ma hoa lenh lw
		move $a0, $v0
		jal emit			# Ghi lenh vao vung code
		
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
		
		seq $t0, $a0, '+'		# $t0 = 1 neu phep toan la '+'
		seq $t1, $a0, '-'		# $t1 = 1 neu phep toan la '-'
		
		# --- Truong hop 1: Phep cong '+' ---
		bne $t0, 1, else_if		# Neu khong phai '+' thi kiem tra '-'
		li $a3, 0x20			# funct = 0x20 (add)
		beq $s4, $zero, next	# Neu O1 dang tat ($s4 == 0) -> sinh lenh R binh thuong
		
		# Giai ma nguoc lenh vua ghi tai -4($s6) de kiem tra mau: addi TR(d-1), $zero, imm
		lw $t0, -4($s6)			# Doc ma may 32-bit cua lenh ngay truoc do
		andi $t1, $t0, 0xFFFF	# Tach 16 bit immediate (hang so n)
		srl $t0, $t0, 16
		andi $t2, $t0, 0x1F		# Tach 5 bit rt
		srl $t0, $t0, 5
		andi $t3, $t0, 0x1F 	# Tach 5 bit rs
		srl $t0, $t0, 5
		andi $t4, $t0, 0x3F		# Tach 6 bit opcode
		addi $t5, $s7, 7		# Tinh so hieu TR(d - 1) = 8 + d - 1
		bne $t4, 0x8, next		# Khong phai lenh addi (0x8) -> bo qua O1
		bne $t3, $zero, next	# rs khong phai $zero (0) -> bo qua O1
		bne $t2, $t5, next  	# rt khong phai TR(d - 1) -> bo qua O1
		
		# Thoa dieu kien O1: xoa lenh addi cu va ghi de lenh addi TR(d-2), TR(d-2), imm
		addi $s6, $s6, -4		# Lui con tro code lai 4 byte de xoa lenh cu
		addi $t0, $s7, 6		# Tinh so hieu TR(d - 2) = 8 + d - 2
		li $a0, 0x8				# opcode = 0x8 (addi)
		move $a1, $t0			# rs = TR(d - 2)
		move $a2, $t0			# rt = TR(d - 2)
		move $a3, $t1			# immediate = +n
		addi $s7, $s7, -1		# Giam so thanh ghi tam dang dung: d--
		jal enc_i				# Ma hoa lenh addi toi uu
		move $a0, $v0
		jal emit				# Ghi de vao vung code
		j end_gen_op

		# --- Truong hop 2: Phep tru '-' ---
else_if:	
		bne $t1, 1, else		# Neu khong phai '-' thi la toan tu '<' cua nhom
		li $a3, 0x22			# funct = 0x22 (sub)
		beq $s4, $zero, next	# Neu O1 dang tat ($s4 == 0) -> sinh lenh R binh thuong
		
		# Giai ma nguoc lenh vua ghi tai -4($s6) de kiem tra mau: addi TR(d-1), $zero, imm
		lw $t0, -4($s6)			# Doc ma may 32-bit cua lenh ngay truoc do
		andi $t1, $t0, 0xFFFF	# Tach 16 bit immediate (hang so n)
		srl $t0, $t0, 16
		andi $t2, $t0, 0x1F		# Tach 5 bit rt
		srl $t0, $t0, 5
		andi $t3, $t0, 0x1F 	# Tach 5 bit rs
		srl $t0, $t0, 5
		andi $t4, $t0, 0x3F		# Tach 6 bit opcode
		addi $t5, $s7, 7		# Tinh so hieu TR(d - 1) = 8 + d - 1
		bne $t4, 0x8, next		# Khong phai lenh addi (0x8) -> bo qua O1
		bne $t3, $zero, next	# rs khong phai $zero (0) -> bo qua O1
		bne $t2, $t5, next  	# rt khong phai TR(d - 1) -> bo qua O1
		
		# Thoa dieu kien O1: doi dau thanh -n va ghi de lenh addi TR(d-2), TR(d-2), -n
		addi $s6, $s6, -4	# Lui con tro code lai 4 byte de xoa lenh cu
		addi $t0, $s7, 6	# Tinh so hieu TR(d - 2) = 8 + d - 2
		sub $t1, $zero, $t1	# Doi dau hang so: immediate = -n
		li $a0, 0x8			# opcode = 0x8 (addi)
		move $a1, $t0		# rs = TR(d - 2)
		move $a2, $t0		# rt = TR(d - 2)
		move $a3, $t1		# immediate = -n
		addi $s7, $s7, -1	# Giam so thanh ghi tam dang dung: d--
		jal enc_i			# Ma hoa lenh addi toi uu
		move $a0, $v0
		jal emit			# Ghi de vao vung code
		j end_gen_op

		# --- Truong hop 3: Toan tu nhom '<' (m = 8, khong toi uu O1) ---
else:	li $a3, 0x2a		# funct = 0x2a (slt)

		# --- Sinh lenh dinh dang R chuan: op TR(d-2), TR(d-2), TR(d-1) ---
next:	addi $t0, $s7, 6	# $t0 = TR(d - 2) = 8 + d - 2
		addi $t1, $s7, 7  	# $t1 = TR(d - 1) = 8 + d - 1
		move $a0, $t0		# rs = TR(d - 2)
		move $a1, $t1		# rt = TR(d - 1)
		move $a2, $t0		# rd = TR(d - 2)
		addi $s7, $s7, -1	# Giam so thanh ghi tam dang dung: d--
		jal enc_r			# Ma hoa lenh R (add / sub / slt)
		move $a0, $v0
		jal emit			# Ghi lenh vao vung code
		
end_gen_op:	lw $ra, 0($sp)	# Khoi phuc $ra va giai phong stack
		addi $sp, $sp, 4
		jr $ra
gen_end:
		addi $sp, $sp, -4	# Cap phat 4 byte stack de luu $ra
		sw $ra, 0($sp)
		
		# 1. Sinh lenh luu ket qua vao vars[k]: sw TR(0), 4k($a0)
		sll $a0, $a0, 2		# Offset = 4 * k
		move $a3, $a0		# immediate = 4 * k
		li $a0, 0x2b		# opcode = 0x2b (sw)
		li $a1, 4			# rs = 4 ($a0 - dia chi mang vars)
		li $a2, 8			# rt = 8 (TR(0) = $t0)
		addi $s7, $s7, -1	# Giam d ve 0
		jal enc_i			# Ma hoa lenh sw
		move $a0, $v0
		jal emit			# Ghi lenh vao vung code
		
		# 2. Sinh lenh chuyen ket qua vao thanh ghi tra ve: add $v0, TR(0), $zero
		li $a3, 0x20		# funct = 0x20 (add)
		li $a0, 8			# rs = 8 (TR(0) = $t0)
		li $a1, 0			# rt = 0 ($zero)
		li $a2, 2			# rd = 2 ($v0)
		jal enc_r			# Ma hoa lenh add
		move $a0, $v0
		jal emit			# Ghi lenh vao vung code
		
		# 3. Sinh lenh quay ve chuong trinh chinh: jr $ra
		li $a3, 0x08		# funct = 0x08 (jr)
		li $a0, 31			# rs = 31 ($ra)
		li $a1, 0			# rt = 0
		li $a2, 0			# rd = 0
		jal enc_r			# Ma hoa lenh jr
		move $a0, $v0
		jal emit			# Ghi lenh vao vung code
		
		lw $ra, 0($sp)		# Khoi phuc $ra va giai phong stack
		addi $sp, $sp, 4
		jr $ra

	
compile_ok: 
	# Lay chi so bien dich o ve trai roi nhay vao gen_end 
	lw $a0 0($sp) 
	jal gen_end

	# Luu ve ma chay thanh cong 
	li $v0 0
	lw $v1 0($sp) 
	j compile_done
	

compile_e1: # Bao loi cu phap va tra ve vi tri loi 
	li $v0 1
	move $v1 $s5
compile_done:
	lw $ra 4($sp)
	addi $sp $sp 8
	jr $ra

return_compile:
	jr $ra

print_err: 
	move $t0 $v0				# $t0 se luu ma loi
	la $t1 input                # $t1 se luu vi tri bat dau 
	sub $t2 $v1 $t1             # vi tri loi = end - begin +1
	addi $t2 $t2 1
	
	la $a0 err_str				# In ra thong bao loi 
	li $v0 4
	syscall
	
	move $a0 $t0				# In ra ma cua loi 
	li $v0 1
	syscall
	
	la $a0 cot_str				# In ra thong bao cot chua ki tu loi 
	li $v0 4
	syscall
	
	move $a0 $t2				# In ra vi tri tri loi 
	li $v0 1
	syscall
	
	la $a0 nl
	li $v0 4
	syscall
	
	j exit
	
	
exit:
	li $v0 10
	syscall 
		
	
