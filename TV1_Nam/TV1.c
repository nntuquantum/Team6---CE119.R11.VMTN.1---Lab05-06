#include <stdio.h>
#include <stdint.h>

// Du lieu bien va bo dem ma may
int32_t  vars[8] = {18, 25, 3, 92, 0, 0, 0, 0}; // a..h
uint32_t code[128];

// Cac bien trang thai toan cuc
uint32_t  s4 = 0;      // Che do toi uu O1 (0 = tat, 1 = bat)
uint32_t *s6 = code;   // Con tro vi tri ghi lenh tiep theo
int32_t   s7 = 0;      // So luong thanh ghi tam dang dung (d)

// Ma hoa lenh dinh dang R
uint32_t enc_r(uint32_t a0, uint32_t a1, uint32_t a2, uint32_t a3) {
    uint32_t t0 = a2 << 11;
    uint32_t t1 = a1 << 16;
    uint32_t t2 = a0 << 21;
    uint32_t v0 = a3 | t0;
    v0 = v0 | t1;
    v0 = v0 | t2;
    return v0;
}

// Ma hoa lenh dinh dang I
uint32_t enc_i(uint32_t a0, uint32_t a1, uint32_t a2, int32_t a3) {
    uint32_t imm16 = (uint32_t)a3 & 0xFFFF;
    uint32_t t0 = a2 << 16;
    uint32_t t1 = a1 << 21;
    uint32_t t2 = a0 << 26;
    uint32_t v0 = imm16 | t0;
    v0 = v0 | t1;
    v0 = v0 | t2;
    return v0;
}

// Ghi 1 lenh 32-bit vao mang code va tang con tro
void emit(uint32_t a0) {
    *s6 = a0;
    s6 = s6 + 1;
}

// Sinh lenh nap hang so n vao thanh ghi tam ke tiep
void gen_const(int32_t a0) {
    int32_t  a3 = a0;
    uint32_t op = 0x8;
    uint32_t a1 = 0;
    uint32_t a2 = s7 + 8;
    s7 = s7 + 1;
    uint32_t v0 = enc_i(op, a1, a2, a3);
    emit(v0);
}

// Sinh lenh doc bien thu k vao thanh ghi tam ke tiep
void gen_var(int32_t a0) {
    a0 = a0 << 2;
    int32_t  a3 = a0;
    uint32_t op = 0x23;
    uint32_t a1 = 4;
    uint32_t a2 = s7 + 8;
    s7 = s7 + 1;
    uint32_t v0 = enc_i(op, a1, a2, a3);
    emit(v0);
}

// Sinh lenh thuc hien phep toan (+, -, <) va xu ly toi uu O1
void gen_op(char a0) {
    uint32_t t0 = (a0 == '+') ? 1 : 0;
    uint32_t t1 = (a0 == '-') ? 1 : 0;
    uint32_t a3 = 0;

    if (t0 != 1) goto else_if;
    a3 = 0x20;
    if (s4 == 0) goto next;
    {
        uint32_t prev = *(s6 - 1);
        uint32_t imm  = prev & 0xFFFF;
        uint32_t rt   = (prev >> 16) & 0x1F;
        uint32_t rs   = (prev >> 21) & 0x1F;
        uint32_t op   = (prev >> 26) & 0x3F;
        uint32_t t5   = s7 + 7;

        if (op != 0x8) goto next;
        if (rs != 0)   goto next;
        if (rt != t5)  goto next;

        s6 = s6 - 1;
        uint32_t reg_d2 = s7 + 6;
        s7 = s7 - 1;
        uint32_t v0 = enc_i(0x8, reg_d2, reg_d2, (int32_t)imm);
        emit(v0);
        goto end_gen_op;
    }

else_if:
    if (t1 != 1) goto else_label;
    a3 = 0x22;
    if (s4 == 0) goto next;
    {
        uint32_t prev = *(s6 - 1);
        int32_t  imm  = prev & 0xFFFF;
        uint32_t rt   = (prev >> 16) & 0x1F;
        uint32_t rs   = (prev >> 21) & 0x1F;
        uint32_t op   = (prev >> 26) & 0x3F;
        uint32_t t5   = s7 + 7;

        if (op != 0x8) goto next;
        if (rs != 0)   goto next;
        if (rt != t5)  goto next;

        s6 = s6 - 1;
        uint32_t reg_d2 = s7 + 6;
        imm = 0 - imm;
        s7 = s7 - 1;
        uint32_t v0 = enc_i(0x8, reg_d2, reg_d2, imm);
        emit(v0);
        goto end_gen_op;
    }

else_label:
    a3 = 0x2a;

next:
    {
        uint32_t reg_d2 = s7 + 6;
        uint32_t reg_d1 = s7 + 7;
        s7 = s7 - 1;
        uint32_t v0 = enc_r(reg_d2, reg_d1, reg_d2, a3);
        emit(v0);
    }

end_gen_op:
    return;
}

// Sinh 3 lenh ket thuc: luu bien dich, tra ket qua va thoat
void gen_end(int32_t a0) {
    a0 = a0 << 2;
    s7 = s7 - 1;
    emit(enc_i(0x2b, 4, 8, a0));
    emit(enc_r(8, 0, 2, 0x20));
    emit(enc_r(31, 0, 0, 0x08));
}

// Bo gia lap thuc thi mang ma may da sinh ra
int32_t jalr_exec(uint32_t *code_buf, int32_t *vars_buf) {
    int32_t reg[32] = {0};
    uint32_t pc = 0;

    while (1) {
        uint32_t instr = code_buf[pc++];
        uint32_t op    = (instr >> 26) & 0x3F;
        uint32_t rs    = (instr >> 21) & 0x1F;
        uint32_t rt    = (instr >> 16) & 0x1F;
        uint32_t rd    = (instr >> 11) & 0x1F;
        uint32_t funct = instr & 0x3F;
        int16_t  imm   = (int16_t)(instr & 0xFFFF);

        if (op == 0x23) {
            reg[rt] = vars_buf[(reg[rs] + imm) / 4];
        } else if (op == 0x2B) {
            vars_buf[(reg[rs] + imm) / 4] = reg[rt];
        } else if (op == 0x08) {
            reg[rt] = reg[rs] + imm;
        } else if (op == 0x00) {
            if (funct == 0x20)      reg[rd] = reg[rs] + reg[rt];
            else if (funct == 0x22) reg[rd] = reg[rs] - reg[rt];
            else if (funct == 0x2A) reg[rd] = (reg[rs] < reg[rt]) ? 1 : 0;
            else if (funct == 0x08) return reg[2];
        }
    }
}

int main(void) {
    s4 = 0;
    s6 = code;
    s7 = 0;

    // Sinh ma cho bieu thuc: e = a + (b - 3)
    gen_var(0);
    gen_var(1);
    gen_const(3);
    gen_op('-');
    gen_op('+');
    gen_end(4);

    int32_t v0 = jalr_exec(code, vars);
    printf("%d\n", v0);

    return 0;
}
