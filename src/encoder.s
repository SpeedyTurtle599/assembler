// ARM64 Assembler - Code Generator/Encoder
// Apple Silicon (M3 Max) Compatible Machine Code Generation
// Optimized with ARM64 instruction encoding and bit manipulation

.text
.global _encoder_init
.global _encoder_generate
.align 4

// Token type constants (shared with lexer/parser)
.equ TOKEN_EOF,         0
.equ TOKEN_LABEL,       1
.equ TOKEN_INSTRUCTION, 2
.equ TOKEN_REGISTER,    3
.equ TOKEN_IMMEDIATE,   4
.equ TOKEN_STRING,      5
.equ TOKEN_COMMA,       6
.equ TOKEN_COLON,       7
.equ TOKEN_NEWLINE,     8
.equ TOKEN_COMMENT,     9
.equ TOKEN_DIRECTIVE,   10

// Token structure offsets (shared with lexer/parser)
.equ TOKEN_SIZE,        64
.equ TOKEN_TYPE_OFFSET, 0
.equ TOKEN_VALUE_OFFSET, 8
.equ TOKEN_LENGTH_OFFSET, 16
.equ TOKEN_LINE_OFFSET, 24

// Parse tree node types (shared with parser)
.equ NODE_INSTRUCTION,  1
.equ NODE_LABEL,        2
.equ NODE_DIRECTIVE,    3
.equ NODE_OPERAND,      4
.equ NODE_REGISTER,     5
.equ NODE_IMMEDIATE,    6
.equ NODE_MEMORY,       7

// Parse tree node structure (shared with parser)
.equ NODE_SIZE,         128
.equ NODE_TYPE_OFFSET,  0
.equ NODE_VALUE_OFFSET, 8
.equ NODE_CHILD_OFFSET, 16
.equ NODE_NEXT_OFFSET,  24
.equ NODE_DATA_OFFSET,  32

// ARM64 instruction encoding constants
.equ INST_SIZE,         4               // ARM64 instructions are 4 bytes
.equ MAX_CODE_SIZE,     131072          // Maximum generated code size

// ARM64 instruction format types
.equ FMT_R_TYPE,        1               // Register format (ADD, SUB, etc.)
.equ FMT_I_TYPE,        2               // Immediate format
.equ FMT_M_TYPE,        3               // Memory format (LDR, STR)
.equ FMT_B_TYPE,        4               // Branch format
.equ FMT_S_TYPE,        5               // Special format

// ARM64 register encoding
.equ REG_X0,            0
.equ REG_X1,            1
.equ REG_X30,           30              // Link register
.equ REG_XZR,           31              // Zero register
.equ REG_SP,            31              // Stack pointer (context dependent)

.data
.align 8
// Instruction encoding tables for fast lookup
opcode_table:
    .quad   .L_add_entry,  0x11000000    // ADD (immediate)
    .quad   .L_sub_entry,  0x51000000    // SUB (immediate)
    .quad   .L_mov_entry,  0x52800000    // MOV (wide immediate)
    .quad   .L_ldr_entry,  0xF9400000    // LDR (immediate)
    .quad   .L_str_entry,  0xF9000000    // STR (immediate)
    .quad   .L_ldp_entry,  0xA9400000    // LDP
    .quad   .L_stp_entry,  0xA9000000    // STP
    .quad   .L_b_entry,    0x14000000    // B (immediate)
    .quad   .L_bl_entry,   0x94000000    // BL (immediate)
    .quad   .L_ret_entry,  0xD65F0000    // RET
    .quad   .L_cmp_entry,  0x71000000    // CMP (immediate)
    .quad   .L_and_entry,  0x12000000    // AND (immediate)
    .quad   .L_orr_entry,  0x32000000    // ORR (immediate)
    .quad   .L_eor_entry,  0x52000000    // EOR (immediate)
    .quad   .L_adrp_entry, 0x90000000    // ADRP
    .quad   .L_madd_entry, 0x1B000000    // MADD
    .quad   .L_cbz_entry,  0x34000000    // CBZ
    .quad   .L_cbnz_entry, 0x35000000    // CBNZ
    .quad   0, 0                         // End marker

// Register name lookup table
register_table:
    .quad   .L_x0,  0
    .quad   .L_x1,  1
    .quad   .L_x2,  2
    .quad   .L_x3,  3
    .quad   .L_x4,  4
    .quad   .L_x5,  5
    .quad   .L_x6,  6
    .quad   .L_x7,  7
    .quad   .L_x8,  8
    .quad   .L_x9,  9
    .quad   .L_x10, 10
    .quad   .L_x11, 11
    .quad   .L_x12, 12
    .quad   .L_x13, 13
    .quad   .L_x14, 14
    .quad   .L_x15, 15
    .quad   .L_x16, 16
    .quad   .L_x17, 17
    .quad   .L_x18, 18
    .quad   .L_x19, 19
    .quad   .L_x20, 20
    .quad   .L_x21, 21
    .quad   .L_x22, 22
    .quad   .L_x23, 23
    .quad   .L_x24, 24
    .quad   .L_x25, 25
    .quad   .L_x26, 26
    .quad   .L_x27, 27
    .quad   .L_x28, 28
    .quad   .L_x29, 29
    .quad   .L_x30, 30
    .quad   .L_xzr, 31
    .quad   .L_sp,  31
    .quad   0, 0

.bss
.align 8
encoder_state:  .space 64               // Encoder state
symbol_table:   .space 8192             // Symbol table for labels
reloc_table:    .space 4096             // Relocation table

.text

// ============================================================================
// ENCODER INITIALIZATION
// Initialize code generation subsystem
// Uses ARM64 optimized table setup and state initialization
// ============================================================================
_encoder_init:
// Function prologue - Apple Silicon optimized
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
// Initialize encoder state
    adrp    x19, encoder_state@PAGE
    add     x19, x19, encoder_state@PAGEOFF
    
// Zero encoder state with ARM64 store pairs
    stp     xzr, xzr, [x19]
    stp     xzr, xzr, [x19, #16]
    stp     xzr, xzr, [x19, #32]
    stp     xzr, xzr, [x19, #48]
    
// Initialize symbol table
    adrp    x20, symbol_table@PAGE
    add     x20, x20, symbol_table@PAGEOFF
    mov     x0, x20
    mov     x1, #8192
    bl      _utils_zero_memory
    
// Initialize relocation table
    adrp    x20, reloc_table@PAGE
    add     x20, x20, reloc_table@PAGEOFF
    mov     x0, x20
    mov     x1, #4096
    bl      _utils_zero_memory
    
    mov     x0, #0                     // Success
    
// Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// MAIN CODE GENERATION FUNCTION
// Generate machine code from parse tree
// Uses ARM64 optimized tree traversal and instruction encoding
// ============================================================================
_encoder_generate:
// Function prologue - extended for code generation context
    stp     x29, x30, [sp, #-64]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    stp     x23, x24, [sp, #48]
    mov     x29, sp
    
    mov     x19, x0                    // Parse tree
    mov     x20, x1                    // Output buffer
    mov     x21, #0                    // Current output position
    mov     x22, #0                    // Generated instruction count
    
// First pass: collect labels and calculate addresses
    mov     x0, x19                    // Parse tree
    mov     x1, #0                     // Pass number (0 = first pass)
    bl      _traverse_tree_first_pass
    
// Second pass: generate code with label resolution
    mov     x0, x19                    // Parse tree
    mov     x1, x20                    // Output buffer
    mov     x2, #1                     // Pass number (1 = second pass)
    bl      _traverse_tree_second_pass
    mov     x23, x0                    // Generated code size
    
    mov     x0, x23                    // Return generated code size
    
// Function epilogue
    ldp     x23, x24, [sp, #48]
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #64
    ret

// ============================================================================
// FIRST PASS TREE TRAVERSAL
// Collect labels and calculate instruction addresses
// Uses ARM64 optimized linked list traversal
// ============================================================================
_traverse_tree_first_pass:
// Function prologue
    stp     x29, x30, [sp, #-48]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    mov     x29, sp
    
    mov     x19, x0                    // Current node
    mov     x20, x1                    // Pass number
    mov     x21, #0                    // Current address
    
_first_pass_loop:
    cbz     x19, _first_pass_done      // End of list
    
// Check node type
    ldr     w0, [x19, #NODE_TYPE_OFFSET]
    
    cmp     w0, #NODE_LABEL
    b.eq    _first_pass_label
    cmp     w0, #NODE_INSTRUCTION
    b.eq    _first_pass_instruction
    cmp     w0, #NODE_DIRECTIVE
    b.eq    _first_pass_directive
    
    b       _first_pass_next
    
_first_pass_label:
// Add label to symbol table
    ldr     x0, [x19, #NODE_VALUE_OFFSET]  // Label token
    ldr     x1, [x0, #TOKEN_VALUE_OFFSET]  // Label string
    mov     x2, x21                         // Current address
    bl      _add_symbol
    b       _first_pass_next
    
_first_pass_instruction:
// Count instruction size (4 bytes for ARM64)
    add     x21, x21, #INST_SIZE
    b       _first_pass_next
    
_first_pass_directive:
// Handle directives that affect address calculation
    bl      _process_directive_first_pass
    b       _first_pass_next
    
_first_pass_next:
    ldr     x19, [x19, #NODE_NEXT_OFFSET]  // Next node
    b       _first_pass_loop
    
_first_pass_done:
    mov     x0, x21                    // Return total size
    
// Function epilogue
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #48
    ret

// ============================================================================
// SECOND PASS TREE TRAVERSAL
// Generate actual machine code with label resolution
// Uses ARM64 optimized instruction encoding
// ============================================================================
_traverse_tree_second_pass:
// Function prologue
    stp     x29, x30, [sp, #-64]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    stp     x23, x24, [sp, #48]
    mov     x29, sp
    
    mov     x19, x0                    // Current node
    mov     x20, x1                    // Output buffer
    mov     x21, x2                    // Pass number
    mov     x22, #0                    // Current address
    mov     x23, x20                   // Current output position
    
_second_pass_loop:
    cbz     x19, _second_pass_done     // End of list
    
// Check node type
    ldr     w0, [x19, #NODE_TYPE_OFFSET]
    
    cmp     w0, #NODE_INSTRUCTION
    b.eq    _second_pass_instruction
    cmp     w0, #NODE_DIRECTIVE
    b.eq    _second_pass_directive
    
    b       _second_pass_next
    
_second_pass_instruction:
// Generate machine code for instruction
    mov     x0, x19                    // Instruction node
    mov     x1, x23                    // Output position
    mov     x2, x22                    // Current address
    bl      _encode_instruction
    
    cbz     x0, _second_pass_error     // Check for encoding error
    add     x23, x23, #INST_SIZE      // Advance output position
    add     x22, x22, #INST_SIZE      // Advance address
    b       _second_pass_next
    
_second_pass_directive:
// Process directives that generate data
    bl      _process_directive_second_pass
    b       _second_pass_next
    
_second_pass_next:
    ldr     x19, [x19, #NODE_NEXT_OFFSET]  // Next node
    b       _second_pass_loop
    
_second_pass_done:
    sub     x0, x23, x20               // Return generated size
    b       _second_pass_exit
    
_second_pass_error:
    mov     x0, #0                     // Return 0 on error
    
_second_pass_exit:
// Function epilogue
    ldp     x23, x24, [sp, #48]
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #64
    ret

// ============================================================================
// INSTRUCTION ENCODING
// Encode ARM64 instructions to machine code
// Uses optimized bit manipulation and lookup tables
// ============================================================================
_encode_instruction:
// Function prologue
    stp     x29, x30, [sp, #-64]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    stp     x23, x24, [sp, #48]
    mov     x29, sp
    
    mov     x19, x0                    // Instruction node
    mov     x20, x1                    // Output position
    mov     x21, x2                    // Current address
    
// Get instruction token
    ldr     x22, [x19, #NODE_VALUE_OFFSET]   // Instruction token
    ldr     x23, [x22, #TOKEN_VALUE_OFFSET]  // Instruction string
    
// Look up instruction in opcode table
    mov     x0, x23
    bl      _lookup_opcode
    mov     x24, x0                    // Base opcode
    cbz     x24, _encode_error
    
// Get operands
    ldr     x0, [x19, #NODE_CHILD_OFFSET]    // First operand
    
// Encode based on instruction type
    mov     x1, x23                    // Instruction string
    bl      _get_instruction_type
    
    cmp     x0, #FMT_R_TYPE
    b.eq    _encode_r_type
    cmp     x0, #FMT_I_TYPE
    b.eq    _encode_i_type
    cmp     x0, #FMT_M_TYPE
    b.eq    _encode_m_type
    cmp     x0, #FMT_B_TYPE
    b.eq    _encode_b_type
    
    b       _encode_error
    
_encode_r_type:
// Encode register-register instruction (ADD, SUB, etc.)
    bl      _encode_r_format
    b       _encode_write_instruction
    
_encode_i_type:
// Encode immediate instruction
    bl      _encode_i_format
    b       _encode_write_instruction
    
_encode_m_type:
// Encode memory instruction (LDR, STR)
    bl      _encode_m_format
    b       _encode_write_instruction
    
_encode_b_type:
// Encode branch instruction
    bl      _encode_b_format
    b       _encode_write_instruction
    
_encode_write_instruction:
// Write encoded instruction to output
    str     w24, [x20]                // Store 32-bit instruction
    mov     x0, #1                     // Success
    b       _encode_exit
    
_encode_error:
    mov     x0, #0                     // Error
    
_encode_exit:
// Function epilogue
    ldp     x23, x24, [sp, #48]
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #64
    ret

// ============================================================================
// R-TYPE INSTRUCTION ENCODING
// Encode register-register format instructions
// Uses ARM64 bit field operations for efficient encoding
// ============================================================================
_encode_r_format:
// Function prologue
    stp     x29, x30, [sp, #-48]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    mov     x29, sp
    
// x0 = first operand node
// x24 = base opcode
    
    mov     x19, x0                    // First operand (Rd)
    cbz     x19, _encode_r_error
    
// Get destination register
    bl      _get_register_encoding
    mov     x20, x0                    // Rd encoding
    
// Get source register 1 (Rn)
    ldr     x19, [x19, #NODE_NEXT_OFFSET]
    cbz     x19, _encode_r_error
    mov     x0, x19
    bl      _get_register_encoding
    mov     x21, x0                    // Rn encoding
    
// Get source register 2 (Rm)
    ldr     x19, [x19, #NODE_NEXT_OFFSET]
    cbz     x19, _encode_r_two_op      // Two operand instruction
    mov     x0, x19
    bl      _get_register_encoding
    mov     x22, x0                    // Rm encoding
    
// Encode three-operand instruction: op Rd, Rn, Rm
// ARM64 encoding: [31:21][20:16][15:10][9:5][4:0]
//                 opcode  Rm     imm6   Rn   Rd
    orr     w24, w24, w22, lsl #16     // Rm field [20:16]
    orr     w24, w24, w21, lsl #5      // Rn field [9:5]
    orr     w24, w24, w20              // Rd field [4:0]
    b       _encode_r_done
    
_encode_r_two_op:
// Two operand instruction: op Rd, Rn
    orr     w24, w24, w21, lsl #5      // Rn field [9:5]
    orr     w24, w24, w20              // Rd field [4:0]
    b       _encode_r_done
    
_encode_r_error:
    mov     x0, #0
    b       _encode_r_exit
    
_encode_r_done:
    mov     x0, #1                     // Success
    
_encode_r_exit:
// Function epilogue
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #48
    ret

// ============================================================================
// I-TYPE INSTRUCTION ENCODING
// Encode immediate format instructions
// Uses ARM64 immediate encoding with bit manipulation
// ============================================================================
_encode_i_format:
// Function prologue
    stp     x29, x30, [sp, #-48]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    mov     x29, sp
    
    mov     x19, x0                    // First operand (Rd)
    cbz     x19, _encode_i_error
    
// Get destination register
    bl      _get_register_encoding
    mov     x20, x0                    // Rd encoding
    
// Get source register (Rn)
    ldr     x19, [x19, #NODE_NEXT_OFFSET]
    cbz     x19, _encode_i_error
    mov     x0, x19
    bl      _get_register_encoding
    mov     x21, x0                    // Rn encoding
    
// Get immediate value
    ldr     x19, [x19, #NODE_NEXT_OFFSET]
    cbz     x19, _encode_i_error
    ldr     x0, [x19, #NODE_DATA_OFFSET]
    bl      _encode_immediate_12bit
    mov     x22, x0                    // Immediate encoding
    
// Encode instruction: op Rd, Rn, #imm
// ARM64 encoding: [31:22][21:10][9:5][4:0]
//                 opcode  imm12  Rn   Rd
    orr     w24, w24, w22, lsl #10     // Immediate field [21:10]
    orr     w24, w24, w21, lsl #5      // Rn field [9:5]
    orr     w24, w24, w20              // Rd field [4:0]
    
    mov     x0, #1                     // Success
    b       _encode_i_exit
    
_encode_i_error:
    mov     x0, #0
    
_encode_i_exit:
// Function epilogue
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #48
    ret

// ============================================================================
// M-TYPE INSTRUCTION ENCODING
// Encode memory access instructions (LDR, STR)
// Uses ARM64 addressing mode encoding
// ============================================================================
_encode_m_format:
// Function prologue
    stp     x29, x30, [sp, #-48]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    mov     x29, sp
    
    mov     x19, x0                    // First operand (Rt)
    cbz     x19, _encode_m_error
    
// Get target register
    bl      _get_register_encoding
    mov     x20, x0                    // Rt encoding
    
// Get memory operand
    ldr     x19, [x19, #NODE_NEXT_OFFSET]
    cbz     x19, _encode_m_error
    
// Check if it's a memory node
    ldr     w0, [x19, #NODE_TYPE_OFFSET]
    cmp     w0, #NODE_MEMORY
    b.ne    _encode_m_error
    
// Get base register from memory operand
    ldr     x0, [x19, #NODE_CHILD_OFFSET]
    bl      _get_register_encoding
    mov     x21, x0                    // Rn (base) encoding
    
// Check for offset
    ldr     x19, [x0, #NODE_NEXT_OFFSET]  // Check for offset operand
    cbz     x19, _encode_m_no_offset
    
// Encode with offset
    ldr     x0, [x19, #NODE_DATA_OFFSET]
    bl      _encode_memory_offset
    mov     x22, x0                    // Offset encoding
    
// Encode: op Rt, [Rn, #offset]
    orr     w24, w24, w22, lsl #10     // Offset field
    orr     w24, w24, w21, lsl #5      // Rn field [9:5]
    orr     w24, w24, w20              // Rt field [4:0]
    b       _encode_m_done
    
_encode_m_no_offset:
// Encode: op Rt, [Rn]
    orr     w24, w24, w21, lsl #5      // Rn field [9:5]
    orr     w24, w24, w20              // Rt field [4:0]
    
_encode_m_done:
    mov     x0, #1                     // Success
    b       _encode_m_exit
    
_encode_m_error:
    mov     x0, #0
    
_encode_m_exit:
// Function epilogue
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #48
    ret

// ============================================================================
// B-TYPE INSTRUCTION ENCODING
// Encode branch instructions with label resolution
// Uses ARM64 relative addressing calculation
// ============================================================================
_encode_b_format:
// Function prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    mov     x19, x0                    // Branch operand
    cbz     x19, _encode_b_error
    
// Get label from operand
    ldr     x0, [x19, #NODE_VALUE_OFFSET]     // Token
    ldr     x0, [x0, #TOKEN_VALUE_OFFSET]     // Label string
    
// Look up label address
    bl      _lookup_symbol
    mov     x20, x0                    // Target address
    
// Calculate relative offset
    sub     x0, x20, x21               // target - current
    asr     x0, x0, #2                 // Convert to instruction offset
    
// Encode branch offset (26 bits for unconditional branch)
    and     w0, w0, #0x3FFFFFF         // Mask to 26 bits
    orr     w24, w24, w0               // Insert offset
    
    mov     x0, #1                     // Success
    b       _encode_b_exit
    
_encode_b_error:
    mov     x0, #0
    
_encode_b_exit:
// Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// UTILITY FUNCTIONS
// Register encoding, immediate encoding, and lookup functions
// ============================================================================

// Get register encoding from register operand
_get_register_encoding:
// x0 = register operand node
    ldr     x1, [x0, #NODE_VALUE_OFFSET]      // Token
    ldr     x0, [x1, #TOKEN_VALUE_OFFSET]     // Register string
    
// Look up in register table
    adrp    x9, register_table@PAGE
    add     x9, x9, register_table@PAGEOFF
    
_reg_lookup_loop:
    ldr     x1, [x9]                   // Register name pointer
    cbz     x1, _reg_lookup_error      // End of table
    
// Compare strings
    bl      _utils_strcmp
    cbz     x0, _reg_lookup_found
    
    add     x9, x9, #16               // Next entry (name + encoding)
    b       _reg_lookup_loop
    
_reg_lookup_found:
    ldr     x0, [x9, #8]              // Return encoding
    ret
    
_reg_lookup_error:
    mov     x0, #0                     // Invalid register
    ret

// Encode 12-bit immediate value
_encode_immediate_12bit:
// x0 = immediate value
// Check if value fits in 12 bits
    and     x1, x0, #0xFFF
    cmp     x0, x1
    b.ne    _imm12_error
    
    mov     x0, x1                     // Return 12-bit value
    ret
    
_imm12_error:
    mov     x0, #0                     // Invalid immediate
    ret

// Encode memory offset
_encode_memory_offset:
// x0 = offset value
// For simplicity, encode as scaled immediate
// ARM64 uses scaled immediates for different data sizes
    asr     x0, x0, #3                 // Assume 8-byte scaling for 64-bit access
    and     x0, x0, #0xFFF             // 12-bit field
    ret

// Look up instruction opcode
_lookup_opcode:
// x0 = instruction string
    adrp    x9, opcode_table@PAGE
    add     x9, x9, opcode_table@PAGEOFF
    
_opcode_lookup_loop:
    ldr     x1, [x9]                   // Instruction name pointer
    cbz     x1, _opcode_lookup_error   // End of table
    
// Compare strings
    mov     x2, x0                     // Save input string
    mov     x0, x1                     // Table string
    mov     x1, x2                     // Input string
    bl      _utils_strcmp
    cbz     x0, _opcode_lookup_found
    
    add     x9, x9, #16               // Next entry
    mov     x0, x2                     // Restore input string
    b       _opcode_lookup_loop
    
_opcode_lookup_found:
    ldr     x0, [x9, #8]              // Return opcode
    ret
    
_opcode_lookup_error:
    mov     x0, #0                     // Invalid instruction
    ret

// Get instruction type for encoding dispatch
_get_instruction_type:
// x0 = instruction string
// Simple instruction type classification
// This would be more sophisticated in a complete implementation
    
// Check for branch instructions
    ldrb    w1, [x0]
    cmp     w1, #'b'
    b.eq    _check_branch
    
// Check for memory instructions
    cmp     w1, #'l'                   // ldr, ldp
    b.eq    _type_memory
    cmp     w1, #'s'                   // str, stp
    b.eq    _type_memory
    
// Default to register type
    mov     x0, #FMT_R_TYPE
    ret
    
_check_branch:
    ldrb    w1, [x0, #1]
    cmp     w1, #'l'                   // bl
    b.eq    _type_branch
    ldrb    w1, [x0, #1]
    cbz     w1, _type_branch           // b
    
    mov     x0, #FMT_R_TYPE            // Not a branch
    ret
    
_type_memory:
    mov     x0, #FMT_M_TYPE
    ret
    
_type_branch:
    mov     x0, #FMT_B_TYPE
    ret

// ============================================================================
// SYMBOL TABLE MANAGEMENT
// Add and lookup symbols for label resolution
// ============================================================================

// Add symbol to symbol table
_add_symbol:
// x0 = symbol name, x1 = address
// Simple linear symbol table for now
// Would use hash table in production implementation
    
    adrp    x9, symbol_table@PAGE
    add     x9, x9, symbol_table@PAGEOFF
    
// Find empty slot
_add_symbol_loop:
    ldr     x2, [x9]                   // Check if slot is empty
    cbz     x2, _add_symbol_store
    
    add     x9, x9, #16               // Next slot (name + address)
    b       _add_symbol_loop
    
_add_symbol_store:
    str     x0, [x9]                   // Store name
    str     x1, [x9, #8]              // Store address
    ret

// Look up symbol in symbol table
_lookup_symbol:
// x0 = symbol name
// Returns address in x0, or 0 if not found
    
    adrp    x9, symbol_table@PAGE
    add     x9, x9, symbol_table@PAGEOFF
    
_lookup_symbol_loop:
    ldr     x1, [x9]                   // Symbol name
    cbz     x1, _lookup_symbol_error   // End of table
    
// Compare names
    bl      _utils_strcmp
    cbz     x0, _lookup_symbol_found
    
    add     x9, x9, #16               // Next entry
    b       _lookup_symbol_loop
    
_lookup_symbol_found:
    ldr     x0, [x9, #8]              // Return address
    ret
    
_lookup_symbol_error:
    mov     x0, #0                     // Not found
    ret

// ============================================================================
// PLACEHOLDER IMPLEMENTATIONS
// ============================================================================

_process_directive_first_pass:
    ret                                // Placeholder

_process_directive_second_pass:
    ret                                // Placeholder

// ============================================================================
// INSTRUCTION AND REGISTER NAME DATA
// ============================================================================
.data
.align 8

// Instruction name strings
.L_add_entry:   .asciz "add"
.L_sub_entry:   .asciz "sub"
.L_mov_entry:   .asciz "mov"
.L_ldr_entry:   .asciz "ldr"
.L_str_entry:   .asciz "str"
.L_ldp_entry:   .asciz "ldp"
.L_stp_entry:   .asciz "stp"
.L_b_entry:     .asciz "b"
.L_bl_entry:    .asciz "bl"
.L_ret_entry:   .asciz "ret"
.L_cmp_entry:   .asciz "cmp"
.L_and_entry:   .asciz "and"
.L_orr_entry:   .asciz "orr"
.L_eor_entry:   .asciz "eor"
.L_adrp_entry:  .asciz "adrp"
.L_madd_entry:  .asciz "madd"
.L_cbz_entry:   .asciz "cbz"
.L_cbnz_entry:  .asciz "cbnz"

// Register name strings
.L_x0:  .asciz "x0"
.L_x1:  .asciz "x1"
.L_x2:  .asciz "x2"
.L_x3:  .asciz "x3"
.L_x4:  .asciz "x4"
.L_x5:  .asciz "x5"
.L_x6:  .asciz "x6"
.L_x7:  .asciz "x7"
.L_x8:  .asciz "x8"
.L_x9:  .asciz "x9"
.L_x10: .asciz "x10"
.L_x11: .asciz "x11"
.L_x12: .asciz "x12"
.L_x13: .asciz "x13"
.L_x14: .asciz "x14"
.L_x15: .asciz "x15"
.L_x16: .asciz "x16"
.L_x17: .asciz "x17"
.L_x18: .asciz "x18"
.L_x19: .asciz "x19"
.L_x20: .asciz "x20"
.L_x21: .asciz "x21"
.L_x22: .asciz "x22"
.L_x23: .asciz "x23"
.L_x24: .asciz "x24"
.L_x25: .asciz "x25"
.L_x26: .asciz "x26"
.L_x27: .asciz "x27"
.L_x28: .asciz "x28"
.L_x29: .asciz "x29"
.L_x30: .asciz "x30"
.L_xzr: .asciz "xzr"
.L_sp:  .asciz "sp"

// End of encoder.s
