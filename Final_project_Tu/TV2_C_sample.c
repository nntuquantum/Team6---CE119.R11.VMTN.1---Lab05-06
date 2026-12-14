#include <stddef.h>

enum {
    PARSE_OK = 0,
    E1_SYNTAX = 1,
    E2_NUMBER_TOO_LARGE = 2,
    E3_TEMP_LIMIT = 3
};

enum {
    GROUP_OP = '<',  
    MAX_DEPTH = 8,
    MAX_NUMBER = 32767
};

typedef struct {
    int status;            // $v0
    const char *error_at;  // $v1 khi có lỗi
} ParseResult;

// $s5 trỏ vào byte đang xét. $s7 đếm giá trị tạm trong mã sinh ra.
extern const char *read_pos;
extern int temp_depth;

// peek bỏ dấu cách và trả byte hiện tại.
extern unsigned char peek(void);

// gen_* nhận đối số qua $a0 trong ASM và cập nhật $s6, $s7.
extern void gen_const(int value);
extern void gen_var(int index);
extern void gen_op(int op);

ParseResult factor(void);
ParseResult sum(void);
ParseResult expr(void);

ParseResult factor(void)
{
    unsigned char ch = peek();

    if (ch >= '0' && ch <= '9') {
        const char *number_start = read_pos;
        int value = 0;

        do {
            value = value * 10 + (ch - '0');
            if (value > MAX_NUMBER) {
                return (ParseResult){E2_NUMBER_TOO_LARGE, number_start};
            }
            ++read_pos;
            ch = (unsigned char)*read_pos;  // Chữ số phải đứng liền nhau.
        } while (ch >= '0' && ch <= '9');

        if (temp_depth >= MAX_DEPTH) {
            return (ParseResult){E3_TEMP_LIMIT, number_start};
        }
        gen_const(value);

    } else if (ch >= 'a' && ch <= 'h') {
        if (temp_depth >= MAX_DEPTH) {
            return (ParseResult){E3_TEMP_LIMIT, read_pos};
        }
        ++read_pos;
        gen_var(ch - 'a');
        
    } else if (ch == '(') {
        ++read_pos;
        ParseResult inner = expr();
        if (inner.status != PARSE_OK) {
            return inner;
        }
        if (peek() != ')') {
            return (ParseResult){E1_SYNTAX, read_pos};
        }
        ++read_pos;
    } else {
        return (ParseResult){E1_SYNTAX, read_pos};
    }

    return (ParseResult){PARSE_OK, NULL};
}

ParseResult sum(void)
{
    ParseResult result = factor();
    if (result.status != PARSE_OK) {
        return result;
    }

    unsigned char op = peek();
    while (op == '+' || op == '-') {
        ++read_pos;

        // Trong ASM, cất op trên stack trước khi gọi factor.
        result = factor();
        if (result.status != PARSE_OK) {
            return result;
        }
        gen_op(op);
        op = peek();
    }

    return (ParseResult){PARSE_OK, NULL};
}

ParseResult expr(void)
{
    ParseResult result = sum();
    if (result.status != PARSE_OK) {
        return result;
    }

    while (peek() == GROUP_OP) {
        ++read_pos;
        result = sum();
        if (result.status != PARSE_OK) {
            return result;
        }
        gen_op(GROUP_OP);
    }
    return (ParseResult){PARSE_OK, NULL};
}
