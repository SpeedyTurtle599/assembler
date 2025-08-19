// ARM64 Assembler - Lexical Analyzer
// Apple Silicon (M3 Max) Compatible Tokenizer
// Optimized with ARM64 SIMD and string processing instructions

.text
.global _lexer_init
.global _lexer_tokenize
.align 4

// Token type constants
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

// Token structure size (64 bytes for cache alignment)
.equ TOKEN_SIZE,        64
.equ TOKEN_TYPE_OFFSET, 0
.equ TOKEN_VALUE_OFFSET, 8
.equ TOKEN_LENGTH_OFFSET, 16
.equ TOKEN_LINE_OFFSET, 24

.data
.align 8
// Character classification tables optimized for ARM64 cache lines
char_table:     .space 256              // Character type lookup table
keyword_table:  .space 4096             // Instruction keyword hash table

// Current lexer state
lexer_state:
    .quad   0                           // Current input position
    .quad   0                           // Current line number
    .quad   0                           // Current column
    .quad   0                           // Token buffer position

.text

// ============================================================================
// LEXER INITIALIZATION
// Initialize character classification tables and keyword hash table
// Uses ARM64 advanced addressing for efficient table setup
// ============================================================================
_lexer_init:
// Function prologue - Apple Silicon optimized
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
// Initialize character classification table
    bl      _init_char_table
    
// Initialize keyword hash table with ARM64 instructions
    bl      _init_keyword_table
    
// Reset lexer state
    adrp    x19, lexer_state@PAGE
    add     x19, x19, lexer_state@PAGEOFF
    
// Use ARM64 store pair for efficient state initialization
    stp     xzr, xzr, [x19]            // position = 0, line = 0
    stp     xzr, xzr, [x19, #16]       // column = 0, token_pos = 0
    
    mov     x0, #0                     // Success
    
// Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// CHARACTER TABLE INITIALIZATION
// Set up character classification for efficient tokenization
// Uses ARM64 byte operations and conditional stores
// ============================================================================
_init_char_table:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    adrp    x9, char_table@PAGE
    add     x9, x9, char_table@PAGEOFF
    
// Initialize all characters as unknown (0)
    mov     x0, x9
    mov     x1, #256
    bl      _utils_zero_memory
    
// Mark whitespace characters (space, tab, etc.)
    mov     w0, #1                     // CHAR_WHITESPACE
    strb    w0, [x9, #32]             // space
    strb    w0, [x9, #9]              // tab
    strb    w0, [x9, #13]             // carriage return
    
// Mark newline
    mov     w0, #2                     // CHAR_NEWLINE
    strb    w0, [x9, #10]             // newline
    
// Mark alphabetic characters for identifiers
    mov     w0, #3                     // CHAR_ALPHA
    mov     x1, #65                    // 'A'
    mov     x2, #26                    // count
1:  strb    w0, [x9, x1]
    add     x1, x1, #1
    subs    x2, x2, #1
    b.ne    1b
    
    mov     x1, #97                    // 'a'
    mov     x2, #26                    // count
1:  strb    w0, [x9, x1]
    add     x1, x1, #1
    subs    x2, x2, #1
    b.ne    1b
    
// Mark numeric characters
    mov     w0, #4                     // CHAR_DIGIT
    mov     x1, #48                    // '0'
    mov     x2, #10                    // count
1:  strb    w0, [x9, x1]
    add     x1, x1, #1
    subs    x2, x2, #1
    b.ne    1b
    
// Mark special characters
    mov     w0, #5                    // CHAR_SPECIAL
    strb    w0, [x9, #44]             // comma
    strb    w0, [x9, #58]             // colon
    strb    w0, [x9, #35]             // hash (comment)
    strb    w0, [x9, #46]             // dot (directive)
    strb    w0, [x9, #91]             // left bracket
    strb    w0, [x9, #93]             // right bracket
    strb    w0, [x9, #33]             // exclamation
    strb    w0, [x9, #64]             // at sign
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// KEYWORD TABLE INITIALIZATION
// Initialize hash table with ARM64 instruction mnemonics
// Uses optimized string hashing for fast keyword lookup
// ============================================================================
_init_keyword_table:
// Function prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    adrp    x19, keyword_table@PAGE
    add     x19, x19, keyword_table@PAGEOFF
    
// Zero the hash table
    mov     x0, x19
    mov     x1, #4096
    bl      _utils_zero_memory
    
// Add ARM64 instruction keywords using optimized hash insertion
    adrp    x20, _arm64_instructions@PAGE
    add     x20, x20, _arm64_instructions@PAGEOFF
    
_init_keyword_loop:
    ldr     x0, [x20]                 // Load instruction pointer
    cbz     x0, _init_keyword_done    // End of list
    
// Hash the keyword and insert into table
    bl      _hash_string              // Hash in x0
    and     x1, x0, #0x3ff            // Mask to table size (1024 entries * 4 bytes)
    lsl     x1, x1, #2               // Convert to byte offset
    
    ldr     x0, [x20]                // Reload instruction pointer
    str     x0, [x19, x1]            // Store in hash table
    
    add     x20, x20, #8              // Next instruction
    b       _init_keyword_loop
    
_init_keyword_done:
// Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// MAIN TOKENIZATION FUNCTION
// Process input text and generate token stream
// Uses ARM64 optimizations for character scanning and token generation
// ============================================================================
_lexer_tokenize:
// Function prologue - extended for tokenization state
    stp     x29, x30, [sp, #-64]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    stp     x23, x24, [sp, #48]
    mov     x29, sp
    
    mov     x19, x0                   // Input buffer
    mov     x20, x1                   // Token buffer
    mov     x21, #0                   // Token count
    mov     x22, x19                  // Current input position
    mov     x23, #1                   // Current line number
    
// Main tokenization loop
_tokenize_loop:
// Skip whitespace with ARM64 character classification
    bl      _skip_whitespace
    
// Check for end of input
    ldrb    w0, [x22]
    cbz     w0, _tokenize_done
    
// Determine token type and extract token
    bl      _get_next_token
    cbz     x0, _tokenize_error       // Check for tokenization error
    
// Store token in buffer
    mov     x0, x20                   // Token buffer
    mov     x1, x21                   // Token index
    mov     x2, TOKEN_SIZE
    madd    x0, x1, x2, x0           // Calculate token address
    
    bl      _store_current_token
    
    add     x21, x21, #1              // Increment token count
    b       _tokenize_loop
    
_tokenize_done:
    mov     x0, x21                   // Return token count
    b       _tokenize_exit
    
_tokenize_error:
    mov     x0, #0                    // Return 0 on error
    
_tokenize_exit:
// Function epilogue
    ldp     x23, x24, [sp, #48]
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #64
    ret

// ============================================================================
// WHITESPACE SKIPPING
// Skip whitespace characters efficiently using ARM64 character classification
// ============================================================================
_skip_whitespace:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    adrp    x9, char_table@PAGE
    add     x9, x9, char_table@PAGEOFF
    
_skip_ws_loop:
    ldrb    w0, [x22]                 // Load current character
    cbz     w0, _skip_ws_done         // End of input
    
    ldrb    w1, [x9, x0]             // Get character type
    cmp     w1, #1                    // CHAR_WHITESPACE
    b.ne    _skip_ws_done
    
    add     x22, x22, #1              // Advance position
    b       _skip_ws_loop
    
_skip_ws_done:
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// TOKEN EXTRACTION
// Extract the next token from input stream
// Uses ARM64 optimized string scanning and classification
// ============================================================================
_get_next_token:
// Function prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    ldrb    w19, [x22]               // Current character
    cbz     w19, _get_token_eof
    
// Character classification with ARM64 optimized dispatch
    adrp    x20, char_table@PAGE
    add     x20, x20, char_table@PAGEOFF
    ldrb    w0, [x20, x19]
    
// Dispatch based on character type
    cmp     w0, #2                    // CHAR_NEWLINE
    b.eq    _get_token_newline
    cmp     w0, #3                    // CHAR_ALPHA
    b.eq    _get_token_identifier
    cmp     w0, #4                    // CHAR_DIGIT
    b.eq    _get_token_number
    cmp     w0, #5                    // CHAR_SPECIAL
    b.eq    _get_token_special
    
// Unknown character - error
    mov     x0, #0
    b       _get_token_exit
    
_get_token_eof:
    mov     x0, #TOKEN_EOF
    b       _get_token_exit
    
_get_token_newline:
    add     x22, x22, #1              // Advance past newline
    add     x23, x23, #1              // Increment line number
    mov     x0, #TOKEN_NEWLINE
    b       _get_token_exit
    
_get_token_identifier:
    bl      _scan_identifier
    mov     x0, #TOKEN_LABEL          // Default to label
    b       _get_token_exit
    
_get_token_number:
    bl      _scan_number
    mov     x0, #TOKEN_IMMEDIATE
    b       _get_token_exit
    
_get_token_special:
    bl      _scan_special
// Return value set by _scan_special
    b       _get_token_exit
    
_get_token_exit:
// Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// IDENTIFIER SCANNING
// Scan alphanumeric identifiers with ARM64 optimized character testing
// ============================================================================
_scan_identifier:
// Function prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    mov     x19, x22                  // Start of identifier
    adrp    x20, char_table@PAGE
    add     x20, x20, char_table@PAGEOFF
    
_scan_id_loop:
    ldrb    w0, [x22]
    cbz     w0, _scan_id_done
    
    ldrb    w1, [x20, x0]
    cmp     w1, #3                    // CHAR_ALPHA
    b.eq    _scan_id_continue
    cmp     w1, #4                    // CHAR_DIGIT
    b.eq    _scan_id_continue
    cmp     w0, #95                   // underscore
    b.eq    _scan_id_continue
    
    b       _scan_id_done
    
_scan_id_continue:
    add     x22, x22, #1
    b       _scan_id_loop
    
_scan_id_done:
// Check if identifier is a keyword
    mov     x0, x19                   // Start position
    sub     x1, x22, x19              // Length
    bl      _lookup_keyword
    
// Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// NUMBER SCANNING
// Scan numeric literals with support for different bases
// Uses ARM64 optimized digit validation
// ============================================================================
_scan_number:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
// Check for hex prefix (0x)
    ldrb    w0, [x22]
    cmp     w0, #48                   // '0'
    b.ne    _scan_decimal
    
    ldrb    w0, [x22, #1]
    cmp     w0, #120                  // 'x'
    b.eq    _scan_hex
    cmp     w0, #88                   // 'X'
    b.eq    _scan_hex
    
_scan_decimal:
    bl      _scan_decimal_digits
    b       _scan_number_done
    
_scan_hex:
    add     x22, x22, #2              // Skip "0x"
    bl      _scan_hex_digits
    
_scan_number_done:
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// DECIMAL DIGIT SCANNING
// Optimized decimal digit scanning with ARM64 character classification
// ============================================================================
_scan_decimal_digits:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    adrp    x9, char_table@PAGE
    add     x9, x9, char_table@PAGEOFF
    
_scan_dec_loop:
    ldrb    w0, [x22]
    cbz     w0, _scan_dec_done
    
    ldrb    w1, [x9, x0]
    cmp     w1, #4                    // CHAR_DIGIT
    b.ne    _scan_dec_done
    
    add     x22, x22, #1
    b       _scan_dec_loop
    
_scan_dec_done:
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// HEXADECIMAL DIGIT SCANNING
// Optimized hex digit scanning with ARM64 character range testing
// ============================================================================
_scan_hex_digits:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
_scan_hex_loop:
    ldrb    w0, [x22]
    cbz     w0, _scan_hex_done
    
// Check if character is hex digit (0-9, A-F, a-f)
    bl      _is_hex_digit
    cbz     x0, _scan_hex_done
    
    add     x22, x22, #1
    b       _scan_hex_loop
    
_scan_hex_done:
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// HEX DIGIT VALIDATION
// Fast hex digit validation using ARM64 conditional operations
// ============================================================================
_is_hex_digit:
// Input: w0 = character to test
// Output: x0 = 1 if hex digit, 0 otherwise
    
// Check 0-9
    cmp     w0, #48                   // '0'
    b.lt    _not_hex
    cmp     w0, #57                   // '9'
    b.le    _is_hex
    
// Check A-F
    cmp     w0, #65                   // 'A'
    b.lt    _not_hex
    cmp     w0, #70                   // 'F'
    b.le    _is_hex
    
// Check a-f
    cmp     w0, #97                   // 'a'
    b.lt    _not_hex
    cmp     w0, #102                  // 'f'
    b.le    _is_hex
    
_not_hex:
    mov     x0, #0
    ret
    
_is_hex:
    mov     x0, #1
    ret

// ============================================================================
// SPECIAL CHARACTER SCANNING
// Handle punctuation and special symbols
// ============================================================================
_scan_special:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    ldrb    w0, [x22]
    add     x22, x22, #1              // Advance past character
    
    cmp     w0, #44                   // comma
    b.eq    _special_comma
    cmp     w0, #58                   // colon
    b.eq    _special_colon
    cmp     w0, #35                   // hash (comment)
    b.eq    _special_comment
    cmp     w0, #46                   // dot (directive)
    b.eq    _special_directive
    
// Unknown special character
    mov     x0, #0
    b       _scan_special_exit
    
_special_comma:
    mov     x0, #TOKEN_COMMA
    b       _scan_special_exit
    
_special_colon:
    mov     x0, #TOKEN_COLON
    b       _scan_special_exit
    
_special_comment:
    bl      _scan_comment
    mov     x0, #TOKEN_COMMENT
    b       _scan_special_exit
    
_special_directive:
    bl      _scan_directive
    mov     x0, #TOKEN_DIRECTIVE
    
_scan_special_exit:
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// COMMENT SCANNING
// Scan from // to end of line
// ============================================================================
_scan_comment:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
_scan_comment_loop:
    ldrb    w0, [x22]
    cbz     w0, _scan_comment_done    // End of input
    cmp     w0, #10                   // newline
    b.eq    _scan_comment_done
    
    add     x22, x22, #1
    b       _scan_comment_loop
    
_scan_comment_done:
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// DIRECTIVE SCANNING
// Scan assembler directives (.text, .data, etc.)
// ============================================================================
_scan_directive:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
// Scan identifier after dot
    bl      _scan_identifier
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// KEYWORD LOOKUP
// Hash-based keyword lookup for instruction mnemonics
// Uses ARM64 optimized string hashing and comparison
// ============================================================================
_lookup_keyword:
// Function prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    mov     x19, x0                   // String start
    mov     x20, x1                   // String length
    
// Hash the string
    bl      _hash_string_length
    
// Look up in keyword table
    adrp    x9, keyword_table@PAGE
    add     x9, x9, keyword_table@PAGEOFF
    and     x0, x0, #0x3ff            // Mask to table size
    lsl     x0, x0, #2               // Convert to byte offset
    ldr     x0, [x9, x0]             // Load keyword pointer
    
    cbz     x0, _lookup_not_found     // No keyword at this hash
    
// Compare strings
    mov     x1, x19                   // Our string
    mov     x2, x20                   // Our length
    bl      _compare_keyword
    
    cbnz    x0, _lookup_found
    
_lookup_not_found:
    mov     x0, #TOKEN_LABEL          // Default to label
    b       _lookup_exit
    
_lookup_found:
    mov     x0, #TOKEN_INSTRUCTION    // It's an instruction
    
_lookup_exit:
// Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// STRING HASHING
// Fast string hash function optimized for ARM64
// ============================================================================
_hash_string:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    mov     x1, #0                    // Calculate length first
_hash_len_loop:
    ldrb    w2, [x0, x1]
    cbz     w2, _hash_len_done
    add     x1, x1, #1
    b       _hash_len_loop
_hash_len_done:
    
    bl      _hash_string_length
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

_hash_string_length:
// x0 = string pointer, x1 = length
// Returns hash in x0
    mov     x2, #5381                 // DJB2 hash initial value
    mov     x3, #0                    // Index
    
_hash_loop:
    cmp     x3, x1
    b.ge    _hash_done
    
    ldrb    w4, [x0, x3]             // Load character
    lsl     x5, x2, #5               // hash << 5
    add     x2, x5, x2               // (hash << 5) + hash
    add     x2, x2, x4               // + character
    
    add     x3, x3, #1
    b       _hash_loop
    
_hash_done:
    mov     x0, x2
    ret

// ============================================================================
// TOKEN STORAGE
// Store current token in token buffer with proper alignment
// ============================================================================
_store_current_token:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
// x0 = token buffer address
// Store token type, value, length, and line number
    
// Placeholder implementation - store minimal token info
    str     xzr, [x0, #TOKEN_TYPE_OFFSET]     // Token type
    str     xzr, [x0, #TOKEN_VALUE_OFFSET]    // Token value
    str     xzr, [x0, #TOKEN_LENGTH_OFFSET]   // Token length
    str     x23, [x0, #TOKEN_LINE_OFFSET]     // Line number
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// KEYWORD COMPARISON
// Compare extracted identifier with known keyword
// ============================================================================
_compare_keyword:
// x0 = keyword pointer, x1 = string, x2 = length
// Returns 1 if match, 0 if no match
    
// Simple string comparison - could be optimized further
    mov     x3, #0                    // Index
    
_cmp_loop:
    cmp     x3, x2
    b.ge    _cmp_check_end
    
    ldrb    w4, [x0, x3]             // Keyword character
    ldrb    w5, [x1, x3]             // String character
    cmp     w4, w5
    b.ne    _cmp_no_match
    
    add     x3, x3, #1
    b       _cmp_loop
    
_cmp_check_end:
    ldrb    w4, [x0, x3]             // Check keyword null terminator
    cbz     w4, _cmp_match
    
_cmp_no_match:
    mov     x0, #0
    ret
    
_cmp_match:
    mov     x0, #1
    ret

// ============================================================================
// ARM64 INSTRUCTION TABLE
// Table of ARM64 instruction mnemonics for keyword lookup
// ============================================================================
.data
.align 8
_arm64_instructions:
    .quad   .L_add
    .quad   .L_sub
    .quad   .L_mul
    .quad   .L_div
    .quad   .L_mov
    .quad   .L_ldr
    .quad   .L_str
    .quad   .L_ldp
    .quad   .L_stp
    .quad   .L_b
    .quad   .L_bl
    .quad   .L_ret
    .quad   .L_cmp
    .quad   .L_and
    .quad   .L_orr
    .quad   .L_eor
    .quad   .L_lsl
    .quad   .L_lsr
    .quad   .L_asr
    .quad   .L_ror
    .quad   .L_madd
    .quad   .L_msub
    .quad   .L_smull
    .quad   .L_umull
    .quad   .L_adrp
    .quad   .L_cbz
    .quad   .L_cbnz
    .quad   .L_tbz
    .quad   .L_tbnz
    .quad   0                         // End of table

// Instruction strings
.L_add:     .asciz "add"
.L_sub:     .asciz "sub"
.L_mul:     .asciz "mul"
.L_div:     .asciz "div"
.L_mov:     .asciz "mov"
.L_ldr:     .asciz "ldr"
.L_str:     .asciz "str"
.L_ldp:     .asciz "ldp"
.L_stp:     .asciz "stp"
.L_b:       .asciz "b"
.L_bl:      .asciz "bl"
.L_ret:     .asciz "ret"
.L_cmp:     .asciz "cmp"
.L_and:     .asciz "and"
.L_orr:     .asciz "orr"
.L_eor:     .asciz "eor"
.L_lsl:     .asciz "lsl"
.L_lsr:     .asciz "lsr"
.L_asr:     .asciz "asr"
.L_ror:     .asciz "ror"
.L_madd:    .asciz "madd"
.L_msub:    .asciz "msub"
.L_smull:   .asciz "smull"
.L_umull:   .asciz "umull"
.L_adrp:    .asciz "adrp"
.L_cbz:     .asciz "cbz"
.L_cbnz:    .asciz "cbnz"
.L_tbz:     .asciz "tbz"
.L_tbnz:    .asciz "tbnz"

// End of lexer.s
