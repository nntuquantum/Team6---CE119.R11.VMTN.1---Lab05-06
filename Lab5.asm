
.data
	.align 2
	prompt: .asciiz "> "
	input:  .space 81
	code: .space 512
.text
.globl main
main:
	li $v0 4
	la $a0 prompt
	syscall

	li $v0 8
	la $a0 input
	li $a1 81
	syscall

	li $v0 4
	syscall

	li $v0 0
	jal compile
	
Xuat:	move $a0 $v0
	li $v0 1
	syscall
	
	move $a0 $v1
	li $v0 1
	syscall
	
	la $a0 0($s5)
	li $v0 4
	syscall
	
	li $v0 10
	syscall
compile:
	move $s5 $a0
	la $s6 code
	li $s7 0
	
	addiu $sp $sp -4
	sw $ra 0($sp)
	jal skip_space
	lw $ra 0($sp)

	lbu $t1 0($s5)
	addi $v1 $t1 -97
	

	sw $ra 0($sp)
	jal check_vars
	lw $ra 0($sp)
	
	addi $s5 $s5 1
	
	sw $ra 0($sp)
	jal skip_space
	lw $ra 0($sp)

	sw $ra 0($sp)
	jal check_eq
	lw $ra 0($sp)
	
	sw $ra 0($sp)
	jal skip_space
	lw $ra 0($sp)
	
	lbu $t0 0($s5)
	beq $t0 0 compile_error
	beq $t0 10 compile_error
	
	jr $ra

skip_space:
	lbu $t0 0($s5)
	bne $t0 32 return_compile
	addi $s5 $s5 1
	j skip_space

check_vars: 
	lbu $t0 0($s5)
	li  $t2 7
	blt $v1 $zero compile_error   
	bgt $v1 $t2   compile_error   
	j return_compile

check_eq:
	lbu $t0 0($s5)
	bne $t0 61 compile_error
	addi $s5 $s5 1
	j return_compile


compile_error:
	li $v0 1
	j Xuat
	
return_compile:
	jr $ra

	
	