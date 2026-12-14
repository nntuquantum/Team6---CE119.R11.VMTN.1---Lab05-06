#include <stdio.h>
#include <stdint.h>

// ==================== VUNG .DATA (ANH XA 1-1 VOI MIPS) ====================
int32_t  vars[8] = {18, 25, 3, 92, 0, 0, 0, 0}; // vars: .word 18, 25, 3, 92, 0, 0, 0, 0
uint32_t code[128];                            // code: .space 512 (128 word x 4 byte)

// ==================== THANH GHI TOAN CUC CUA NHOM ==========================
uint32_t  s4 = 0;      // $s4: mode O1 (0 = tat, 1 = bat)
uint32_t *s6 = code;   // $s6: con tro dia chi ghi ma trong mang code
int32_t   s7 = 0;      // $s7: d (so thanh ghi tam dang dung)

// ==================== enc_r: Ma hoa dinh dang R ============================
// MIPS: enc_r ($a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct) -> $v0
uint32_t enc_r(uint32_t a0, uint32_t a1, uint32_t a2, uint32_t a3) {
    uint32_t t0 = a2 << 11;             // sll $t0, $a2, 11
    uint32_t t1 = a1 << 16;             // sll $t1, $a1, 16
    uint32_t t2 = a0 << 21;             // sll $t2, $a0, 21
    uint32_t v0 = a3 | t0;              // or  $v0, $a3, $t0
    v0 = v0 | t1;                       // or  $v0, $v0, $t1
    v0 = v0 | t2;                       // or  $v0, $v0, $t2
    return v0;                          // jr  $ra
}

// ==================== enc_i: Ma hoa dinh dang I ============================
// MIPS: enc_i ($a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate) -> $v0
uint32_t enc_i(uint32_t a0, uint32_t a1, uint32_t a2, int32_t a3) {
    uint32_t imm16 = (uint32_t)a3 & 0xFFFF; // andi $a3, $a3, 0xFFFF
    uint32_t t0 = a2 << 16;                 // sll  $t0, $a2, 16
    uint32_t t1 = a1 << 21;                 // sll  $t1, $a1, 21
    uint32_t t2 = a0 << 26;                 // sll  $t2, $a0, 26
    uint32_t v0 = imm16 | t0;               // or   $v0, $a3, $t0
    v0 = v0 | t1;                           // or   $v0, $v0, $t1
    v0 = v0 | t2;                           // or   $v0, $v0, $t2
    return v0;                              // jr   $ra
}

// ==================== emit: Ghi 1 lenh 32-bit vao code =====================
// MIPS: emit ($a0 = ma may 32-bit)
void emit(uint32_t a0) {
    *s6 = a0;                           // sw   $a0, 0($s6)
    s6 = s6 + 1;                        // addi $s6, $s6, 4 (con tro uint32_t tang 1 = +4 byte)
}

// ==================== gen_const: Nap hang so n vao TR(d) ===================
// MIPS: gen_const ($a0 = n)
void gen_const(int32_t a0) {
    int32_t  a3 = a0;                   // move $a3, $a0 (immediate)
    uint32_t op = 0x8;                  // li   $a0, 0x8 (opcode addi)
    uint32_t a1 = 0;                    // li   $a1, 0   (rs = $zero)
    uint32_t a2 = s7 + 8;               // addi $a2, $s7, 8 (rt = TR(d))
    s7 = s7 + 1;                        // addi $s7, $s7, 1 (d++)
    uint32_t v0 = enc_i(op, a1, a2, a3);// jal  enc_i
    emit(v0);                           // move $a0, $v0 ; jal emit
}

// ==================== gen_var: Doc bien thu k vao TR(d) ====================
// MIPS: gen_var ($a0 = k)
void gen_var(int32_t a0) {
    a0 = a0 << 2;                       // sll  $a0, $a0, 2
    int32_t  a3 = a0;                   // move $a3, $a0 (immediate = 4 * k)
    uint32_t op = 0x23;                 // li   $a0, 0x23 (opcode lw)
    uint32_t a1 = 4;                    // li   $a1, 4    (rs = $a0)
    uint32_t a2 = s7 + 8;               // addi $a2, $s7, 8 (rt = TR(d))
    s7 = s7 + 1;                        // addi $s7, $s7, 1 (d++)
    uint32_t v0 = enc_i(op, a1, a2, a3);// jal  enc_i
    emit(v0);                           // move $a0, $v0 ; jal emit
}

// ==================== gen_op: Sinh phep toan (+, -, <) + O1 ================
// MIPS: gen_op ($a0 = ky tu phep toan) -> giu nguyen cau truc nhanh ASM
void gen_op(char a0) {
    uint32_t t0 = (a0 == '+') ? 1 : 0;  // seq $t0, $a0, '+'
    uint32_t t1 = (a0 == '-') ? 1 : 0;  // seq $t1, $a0, '-'
    uint32_t a3 = 0;

    if (t0 != 1) goto else_if;          // bne $t0, 1, else_if
    a3 = 0x20;                          // li  $a3, 0x20 (add)
    if (s4 == 0) goto next;             // beq $s4, $zero, next
    {
        uint32_t prev = *(s6 - 1);      // lw   $t0, -4($s6)
        uint32_t imm  = prev & 0xFFFF;  // andi $t1, $t0, 0xFFFF
        uint32_t rt   = (prev >> 16) & 0x1F; // srl 16 ; andi $t2, $t0, 0x1F
        uint32_t rs   = (prev >> 21) & 0x1F; // srl 5  ; andi $t3, $t0, 0x1F
        uint32_t op   = (prev >> 26) & 0x3F; // srl 5  ; andi $t4, $t0, 0x3F
        uint32_t t5   = s7 + 7;         // addi $t5, $s7, 7 (TR(d - 1))

        if (op != 0x8) goto next;       // bne $t4, 0x8, next
        if (rs != 0)   goto next;       // bne $t3, $zero, next
        if (rt != t5)  goto next;       // bne $t2, $t5, next

        s6 = s6 - 1;                    // addi $s6, $s6, -4
        uint32_t reg_d2 = s7 + 6;       // addi $t0, $s7, 6 (TR(d - 2))
        s7 = s7 - 1;                    // addi $s7, $s7, -1 (d--)
        uint32_t v0 = enc_i(0x8, reg_d2, reg_d2, (int32_t)imm); // jal enc_i
        emit(v0);                       // move $a0, $v0 ; jal emit
        goto end_gen_op;                // j end_gen_op
    }

else_if:
    if (t1 != 1) goto else_label;       // bne $t1, 1, else
    a3 = 0x22;                          // li  $a3, 0x22 (sub)
    if (s4 == 0) goto next;             // beq $s4, $zero, next
    {
        uint32_t prev = *(s6 - 1);      // lw   $t0, -4($s6)
        int32_t  imm  = prev & 0xFFFF;  // andi $t1, $t0, 0xFFFF
        uint32_t rt   = (prev >> 16) & 0x1F; // srl 16 ; andi $t2, $t0, 0x1F
        uint32_t rs   = (prev >> 21) & 0x1F; // srl 5  ; andi $t3, $t0, 0x1F
        uint32_t op   = (prev >> 26) & 0x3F; // srl 5  ; andi $t4, $t0, 0x3F
        uint32_t t5   = s7 + 7;         // addi $t5, $s7, 7 (TR(d - 1))

        if (op != 0x8) goto next;       // bne $t4, 0x8, next
        if (rs != 0)   goto next;       // bne $t3, $zero, next
        if (rt != t5)  goto next;       // bne $t2, $t5, next

        s6 = s6 - 1;                    // addi $s6, $s6, -4
        uint32_t reg_d2 = s7 + 6;       // addi $t0, $s7, 6 (TR(d - 2))
        imm = 0 - imm;                  // sub  $t1, $zero, $t1 (-immediate)
        s7 = s7 - 1;                    // addi $s7, $s7, -1 (d--)
        uint32_t v0 = enc_i(0x8, reg_d2, reg_d2, imm); // jal enc_i
        emit(v0);                       // move $a0, $v0 ; jal emit
        goto end_gen_op;                // j end_gen_op
    }

else_label:
    a3 = 0x2a;                          // else: li $a3, 0x2a (slt)

next:
    {
        uint32_t reg_d2 = s7 + 6;       // addi $t0, $s7, 6 (TR(d - 2))
        uint32_t reg_d1 = s7 + 7;       // addi $t1, $s7, 7 (TR(d - 1))
        s7 = s7 - 1;                    // addi $s7, $s7, -1 (d--)
        uint32_t v0 = enc_r(reg_d2, reg_d1, reg_d2, a3); // jal enc_r
        emit(v0);                       // move $a0, $v0 ; jal emit
    }

end_gen_op:
    return;                             // lw $ra ; addi $sp, $sp, 4 ; jr $ra
}

// ==================== gen_end: Sinh 3 lenh ket thuc thu tuc JIT ==============
// MIPS: gen_end ($a0 = chi so bien dich k)
void gen_end(int32_t a0) {
    // 1. sw TR(0), 4k($a0)
    a0 = a0 << 2;                       // sll  $a0, $a0, 2
    s7 = s7 - 1;                        // addi $s7, $s7, -1
    emit(enc_i(0x2b, 4, 8, a0));        // enc_i(0x2b, 4, 8, 4*k) ; emit

    // 2. add $v0, TR(0), $zero
    emit(enc_r(8, 0, 2, 0x20));         // enc_r(8, 0, 2, 0x20) ; emit

    // 3. jr $ra
    emit(enc_r(31, 0, 0, 0x08));        // enc_r(31, 0, 0, 0x08) ; emit
}

// ==================== Mo phong CPU MIPS chay vung code (jalr $t9) ==========
int32_t jalr_exec(uint32_t *code_buf, int32_t *vars_buf) {
    int32_t reg[32] = {0};              // 32 thanh ghi MIPS ($zero..$ra)
    uint32_t pc = 0;

    while (1) {
        uint32_t instr = code_buf[pc++];
        uint32_t op    = (instr >> 26) & 0x3F;
        uint32_t rs    = (instr >> 21) & 0x1F;
        uint32_t rt    = (instr >> 16) & 0x1F;
        uint32_t rd    = (instr >> 11) & 0x1F;
        uint32_t funct = instr & 0x3F;
        int16_t  imm   = (int16_t)(instr & 0xFFFF); // Mo rong dau 16-bit

        if (op == 0x23) {               // lw rt, imm(rs)
            reg[rt] = vars_buf[(reg[rs] + imm) / 4];
        } else if (op == 0x2B) {        // sw rt, imm(rs)
            vars_buf[(reg[rs] + imm) / 4] = reg[rt];
        } else if (op == 0x08) {        // addi rt, rs, imm
            reg[rt] = reg[rs] + imm;
        } else if (op == 0x00) {        // Dinh dang R
            if (funct == 0x20)      reg[rd] = reg[rs] + reg[rt];          // add
            else if (funct == 0x22) reg[rd] = reg[rs] - reg[rt];          // sub
            else if (funct == 0x2A) reg[rd] = (reg[rs] < reg[rt]) ? 1 : 0;// slt
            else if (funct == 0x08) return reg[2];                        // jr $ra -> tra $v0
        }
    }
}

// ==================== main: Tuong duong main trong final_project.asm =======
int main(void) {
    s4 = 0;                             // li $s4, 0 (doi thanh 1 de bat O1)
    s6 = code;                          // la $s6, code
    s7 = 0;                             // li $s7, 0

    gen_var(0);                         // a
    gen_var(1);                         // b
    gen_const(3);                       // 3
    gen_op('-');                        // -
    gen_op('+');                        // +
    gen_end(4);                         // e

    // Chay vung code va in ket qua (tuong duong jalr $t9 + syscall 1)
    int32_t v0 = jalr_exec(code, vars);
    printf("%d\n", v0);                 // In ra: 40 (va vars[4] = 40)

    return 0;                           // li $v0, 10 ; syscall
}