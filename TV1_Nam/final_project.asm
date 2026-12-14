.data
vars: 	.word 18, 25, 3, 92, 0, 0, 0, 0
code: 	.space 512
.text
.globl main
main:   
	li $s4, 0			# mode O1 (= 1 nghia la dang bat) 
	la $s6, code			# con tro dia chi ma 
	li $s7, 0			# d
	
	li $a0, 0			# a
	jal gen_var
	li $a0, 1			# b
	jal gen_var			
	li $a0, 3			# 3
	jal gen_const
	li $a0, '-'			# -
	jal gen_op
	li $a0 '+'			# + 
	jal gen_op			
	li $a0, 4			# e
	jal gen_end			# end
	 
	la $a0, vars 
	la $t9, code 
	jalr $t9
	
	move $a0, $v0
	li $v0, 1
	syscall
	
        li $v0, 10
        syscall

#encode R
enc_r:	sll $t0, $a2, 11
	sll $t1, $a1, 16
	sll $t2, $a0, 21 
	or $v0, $a3, $t0
	or $v0, $v0, $t1
	or $v0, $v0, $t2
	jr $ra 
#encode I
enc_i: 	andi $a3, $a3, 0xFFFF
	sll $t0, $a2, 16
	sll $t1, $a1, 21
	sll $t2, $a0, 26 
	or $v0, $a3, $t0
	or $v0, $v0, $t1
	or $v0, $v0, $t2
	jr $ra
#emit
emit: 	sw $a0, 0($s6)
	addi $s6, $s6, 4
	jr $ra
	
#gen const
gen_const:	addi $sp, $sp, -4
		sw $ra, 0($sp)
		
		move $a3, $a0		#immediate 
		li $a0, 0x8		#opcode
		li $a1, 0  		#rs
		addi $a2, $s7, 8	#rt
		addi $s7, $s7, 1	#d++
		jal enc_i
		move $a0, $v0
		jal emit
		
		lw $ra, 0($sp)
		addi $sp, $sp, 4
		jr $ra

#gen var
gen_var:	addi $sp, $sp, -4
		sw $ra, 0($sp)

		sll $a0, $a0, 2
		move $a3, $a0		#immediate 
		li $a0, 0x23		#opcode
		li $a1, 4		#rs
		addi $a2, $s7, 8	#rt
		addi $s7, $s7, 1	#d++
		jal enc_i
		move $a0, $v0
		jal emit
		
		lw $ra, 0($sp)
		addi $sp, $sp, 4
		jr $ra

#gen op 
gen_op:		addi $sp, $sp, -4
		sw $ra, 0($sp)
		
		seq $t0, $a0, '+'
		seq $t1, $a0, '-'
		
		bne $t0, 1, else_if
		li $a3, 0x20		# add
		beq $s4, $zero, next
		lw $t0, -4($s6)
		andi $t1, $t0, 0xFFFF	# get previous immediate field code   
		srl $t0, $t0, 16
		andi $t2, $t0, 0x1F	# get previous rt field code 
		srl $t0, $t0, 5
		andi $t3, $t0, 0x1F 	# get previous rs field code 
		srl $t0, $t0, 5
		andi $t4, $t0, 0x3F	# get previous op field code 
		addi $t5, $s7, 7	# TR(d - 1)
		bne $t4, 0x8, next	
		bne $t3, $zero, next
		bne $t2, $t5, next  	
		addi $s6, $s6, -4
		addi $t0, $s7, 6	#TR(d-2)
		li $a0, 0x8		#opcode = 0x8
		move $a1, $t0		#rs = TR(d-2)
		move $a2, $t0		#rt = TR(d-2) + immediate
		move $a3, $t1		#immediate
		addi $s7, $s7, -1	#d--
		jal enc_i	
		move $a0, $v0
		jal emit
		j end_gen_op
else_if:	bne $t1, 1, else
		li $a3, 0x22		# sub
		beq $s4, $zero, next
		lw $t0, -4($s6)
		andi $t1, $t0, 0xFFFF	# get previous immediate field code   
		srl $t0, $t0, 16
		andi $t2, $t0, 0x1F	# get previous rt field code 
		srl $t0, $t0, 5
		andi $t3, $t0, 0x1F 	# get previous rs field code 
		srl $t0, $t0, 5
		andi $t4, $t0, 0x3F	# get previous op field code 
		addi $t5, $s7, 7	# TR(d - 1)
		bne $t4, 0x8, next	
		bne $t3, $zero, next
		bne $t2, $t5, next  	
		addi $s6, $s6, -4
		addi $t0, $s7, 6	#TR(d-2)
		sub $t1, $zero, $t1	#-immdediate
		li $a0, 0x8		#opcode = 0x8
		move $a1, $t0		#rs = TR(d-2)
		move $a2, $t0		#rt = TR(d-2) + -immediate
		move $a3, $t1		#immediate
		addi $s7, $s7, -1	#d--
		jal enc_i	
		move $a0, $v0
		jal emit
		j end_gen_op
else:		li $a3, 0x2a

next:		addi $t0, $s7, 6	#TR(d-2)
		addi $t1, $s7, 7  	#TR(d-1)
		move $a0, $t0		#rs
		move $a1, $t1		#rt
		move $a2, $t0		#rd
		addi $s7, $s7, -1	#d--
		jal enc_r
		move $a0, $v0
		jal emit
		
end_gen_op:	lw $ra, 0($sp)
		addi $sp, $sp, 4
		jr $ra

#gen end 
gen_end:	addi $sp, $sp, -4	
		sw $ra, 0($sp)
		#================================#
		#       sw   TR(0), 16($a0)	 #
		#================================#

		sll $a0, $a0, 2
		move $a3, $a0		#immediate = 4 * k
		li $a0, 0x2b		#opcode = sw
		li $a1, 4		#rs = $a0
		li $a2, 8		#rt = TR(0)
		addi $s7, $s7, -1	#d--
		jal enc_i
		move $a0, $v0
		jal emit
		
		#================================#
		#    add  $v0, TR(0), $zero	 #
		#================================#
		
		li $a3, 0x20		#func = 0x20
		li $a0, 8		#rs = TR(0)
		li $a1, 0		#rt = 0
		li $a2, 2		#rd = $v0
		jal enc_r
		move $a0, $v0
		jal emit
		
		#================================#
		#   	     jr   $ra		 #
		#================================#
		
		li $a3, 0x08		#func = 0x08
		li $a0, 31		#rs = $ra
		li $a1, 0		#rt = 0
		li $a2, 0		#rd = 0
		jal enc_r
		move $a0, $v0
		jal emit
		
		lw $ra, 0($sp)
		addi $sp, $sp, 4
		jr $ra
