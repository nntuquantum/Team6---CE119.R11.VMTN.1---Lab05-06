#include <stdio.h>
#include <stdint.h>

// Tuong duong vung .data
int32_t  vars[8] = {18, 25, 3, 92, 0, 0, 0, 0}; // a..h
uint32_t code[128];                             // .space 512 (128 lenh x 4 byte)

// Tuong duong 3 thanh ghi toan cuc
int       mode_o1  = 0;     // $s4: 0 = tat O1, 1 = bat O1
uint32_t *code_ptr = code;  // $s6: con tro dia chi ghi ma
int       d        = 0;     // $s7: so thanh ghi tam dang dung

// encode R: op = 0, shamt = 0
uint32_t enc_r(uint32_t rs, uint32_t rt, uint32_t rd, uint32_t funct) {
    return (rs << 21) | (rt << 16) | (rd << 11) | (funct & 0x3F);
}

// encode I: cat 16 bit thap cho imm am
uint32_t enc_i(uint32_t op, uint32_t rs, uint32_t rt, int32_t imm) {
    return (op << 26) | (rs << 21) | (rt << 16) | ((uint32_t)imm & 0xFFFF);
}

// emit: ghi 1 lenh 32-bit va tang con tro len 4 byte (1 phan tu uint32_t)
void emit(uint32_t instr) {
    *code_ptr = instr;
    code_ptr++;
}

// gen_const: addi TR(d), $zero, n; d++
void gen_const(int32_t n) {
    uint32_t rt = d + 8;
    d++;
    uint32_t instr = enc_i(0x8, 0, rt, n);
    emit(instr);
}

// gen_var: lw TR(d), 4k($a0); d++
void gen_var(int k) {
    int32_t  imm = k << 2;   // 4 * k
    uint32_t rt  = d + 8;
    d++;
    uint32_t instr = enc_i(0x23, 4, rt, imm);
    emit(instr);
}

// gen_op: TR(d-2) = TR(d-2) op TR(d-1), co ho tro toi uu O1; d--
void gen_op(char op_char) {
    uint32_t funct;
    if (op_char == '+') {
        funct = 0x20;        // add
    } else if (op_char == '-') {
        funct = 0x22;        // sub
    } else {
        funct = 0x2a;        // slt ('<')
    }

    // Kiem tra toi uu O1 (chi cho '+' va '-' khi mode_o1 == 1)
    if (mode_o1 != 0 && (op_char == '+' || op_char == '-')) {
        uint32_t prev = *(code_ptr - 1);          // lw $t0, -4($s6)
        int32_t  imm  = prev & 0xFFFF;            // 16 bit immediate
        uint32_t rt   = (prev >> 16) & 0x1F;      // 5 bit rt
        uint32_t rs   = (prev >> 21) & 0x1F;      // 5 bit rs
        uint32_t op   = (prev >> 26) & 0x3F;      // 6 bit opcode
        uint32_t tr_d_minus_1 = d + 7;            // TR(d - 1)

        if (op == 0x8 && rs == 0 && rt == tr_d_minus_1) {
            code_ptr--;                           // addi $s6, $s6, -4
            uint32_t tr_d_minus_2 = d + 6;        // TR(d - 2)
            if (op_char == '-') {
                imm = -imm;                       // sub $t1, $zero, $t1
            }
            d--;
            emit(enc_i(0x8, tr_d_minus_2, tr_d_minus_2, imm));
            return;
        }
    }

    // Nhanh binh thuong (R-type)
    uint32_t rs = d + 6;     // TR(d - 2)
    uint32_t rt = d + 7;     // TR(d - 1)
    uint32_t rd = d + 6;     // TR(d - 2)
    d--;
    emit(enc_r(rs, rt, rd, funct));
}

// gen_end: sw TR(0), 4k($a0); add $v0, TR(0), $zero; jr $ra
void gen_end(int k) {
    d--;
    emit(enc_i(0x2b, 4, 8, k << 2));   // sw $t0, 4k($a0)
    emit(enc_r(8, 0, 2, 0x20));        // add $v0, $t0, $zero
    emit(enc_r(31, 0, 0, 0x08));       // jr $ra
}

int main(void) {
    mode_o1  = 0;            // doi thanh 1 de bat O1
    code_ptr = code;
    d        = 0;

    // Sinh ma cho: e = a + (b - 3)
    gen_var(0);              // a
    gen_var(1);              // b
    gen_const(3);            // 3
    gen_op('-');             // -
    gen_op('+');             // +
    gen_end(4);              // e = ...

    // In ma may vua sinh ra (tuong duong syscall 34 trong MARS)
    for (uint32_t *p = code; p < code_ptr; p++) {
        printf("0x%08x\n", *p);
    }

    /*
     * Tuong duong doan jalr $t9 trong MIPS (chi chay duoc tren CPU MIPS):
     *   int32_t (*jit_func)(int32_t *) = (int32_t (*)(int32_t *))code;
     *   int32_t res = jit_func(vars);
     *   printf("%d\n", res);
     */

    return 0;
}