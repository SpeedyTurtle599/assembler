// ARM64 Assembler - Utility Functions
// Apple Silicon (M3 Max) Compatible Helper Functions
// Optimized with ARM64 string operations and memory management

.text
.global _utils_print_usage
.global _utils_print_string
.global _utils_zero_memory
.global _utils_strcmp
.global _utils_strcpy
.global _utils_strlen
.global _utils_memcpy
.global _utils_memset
.align 4

// String operation constants optimized for ARM64 cache lines
.equ CACHE_LINE_SIZE,   64
.equ WORD_SIZE,         8
.equ SIMD_WIDTH,        16              // ARM64 SIMD register width

.text

// ============================================================================
// PRINT USAGE MESSAGE
// Display assembler usage information
// Uses ARM64 optimized system call interface
// ============================================================================
_utils_print_usage:
// Function prologue - Apple Silicon optimized
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    adrp    x0, .L_usage_text@PAGE
    add     x0, x0, .L_usage_text@PAGEOFF
    bl      _utils_print_string
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// PRINT STRING TO STDOUT
// Print null-terminated string with ARM64 optimized I/O
// ============================================================================
_utils_print_string:
// Function prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    mov     x19, x0                    // Save string pointer
    
// Calculate string length
    bl      _utils_strlen
    mov     x20, x0                    // String length
    
// Write to stdout
    mov     x0, #1                     // STDOUT_FILENO
    mov     x1, x19                    // String pointer
    mov     x2, x20                    // String length
    bl      _sys_write
    
// Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// ZERO MEMORY
// Fast memory zeroing using ARM64 optimizations
// Uses store pairs and SIMD when beneficial
// ============================================================================
_utils_zero_memory:
// x0 = memory pointer, x1 = size
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    cbz     x1, _zero_done             // Nothing to zero
    
// Check if size is large enough for optimized path
    cmp     x1, #64
    b.lt    _zero_byte_loop
    
// Check alignment
    tst     x0, #7
    b.ne    _zero_align
    
_zero_word_loop:
// Use ARM64 store pairs for efficient zeroing
    cmp     x1, #16
    b.lt    _zero_remaining
    
    stp     xzr, xzr, [x0]            // Zero 16 bytes
    add     x0, x0, #16
    sub     x1, x1, #16
    b       _zero_word_loop
    
_zero_remaining:
// Handle remaining bytes
    cbz     x1, _zero_done
    cmp     x1, #8
    b.lt    _zero_byte_loop
    
    str     xzr, [x0]                 // Zero 8 bytes
    add     x0, x0, #8
    sub     x1, x1, #8
    b       _zero_remaining
    
_zero_align:
// Align to 8-byte boundary first
    tst     x0, #1
    b.eq    1f
    strb    wzr, [x0]
    add     x0, x0, #1
    sub     x1, x1, #1
1:  tst     x0, #2
    b.eq    1f
    strh    wzr, [x0]
    add     x0, x0, #2
    sub     x1, x1, #2
1:  tst     x0, #4
    b.eq    _zero_word_loop
    str     wzr, [x0]
    add     x0, x0, #4
    sub     x1, x1, #4
    b       _zero_word_loop
    
_zero_byte_loop:
// Byte-by-byte zeroing for small sizes or cleanup
    cbz     x1, _zero_done
    strb    wzr, [x0]
    add     x0, x0, #1
    sub     x1, x1, #1
    b       _zero_byte_loop
    
_zero_done:
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// STRING COMPARISON
// Compare two null-terminated strings
// Uses ARM64 optimized character comparison with early exit
// ============================================================================
_utils_strcmp:
// x0 = string1, x1 = string2
// Returns: 0 if equal, <0 if s1 < s2, >0 if s1 > s2
    
// Check for same pointer (optimization)
    cmp     x0, x1
    b.eq    _strcmp_equal
    
_strcmp_loop:
    ldrb    w2, [x0], #1              // Load and post-increment
    ldrb    w3, [x1], #1              // Load and post-increment
    
    cmp     w2, w3
    b.ne    _strcmp_different
    
    cbz     w2, _strcmp_equal         // Both strings ended
    b       _strcmp_loop
    
_strcmp_different:
    sub     x0, x2, x3                // Return difference
    ret
    
_strcmp_equal:
    mov     x0, #0                     // Strings are equal
    ret

// ============================================================================
// STRING COPY
// Copy null-terminated string with ARM64 optimizations
// Uses load/store pairs for better throughput
// ============================================================================
_utils_strcpy:
// x0 = source, x1 = destination
// Returns destination pointer
    mov     x2, x1                     // Save original destination
    
// Check alignment for optimization
    orr     x3, x0, x1
    tst     x3, #7
    b.ne    _strcpy_byte_copy
    
_strcpy_word_copy:
// Try to copy 8 bytes at a time
    ldr     x3, [x0], #8              // Load 8 bytes
    
// Check if any byte is zero (end of string)
// Use ARM64 bit manipulation to detect zero bytes
    mov     x4, #0x0101010101010101
    sub     x5, x3, x4
    bic     x5, x5, x3
    and     x5, x5, #0x8080808080808080
    cbnz    x5, _strcpy_has_zero
    
    str     x3, [x1], #8              // Store 8 bytes
    b       _strcpy_word_copy
    
_strcpy_has_zero:
// Found zero byte, copy remaining bytes individually
    sub     x0, x0, #8                // Back up source
    sub     x1, x1, #8                // Back up destination
    
_strcpy_byte_copy:
    ldrb    w3, [x0], #1              // Load byte
    strb    w3, [x1], #1              // Store byte
    cbnz    w3, _strcpy_byte_copy     // Continue if not zero
    
    mov     x0, x2                     // Return original destination
    ret

// ============================================================================
// STRING LENGTH
// Calculate string length with ARM64 optimizations
// Uses parallel zero-byte detection for better performance
// ============================================================================
_utils_strlen:
// x0 = string pointer
// Returns length in x0
    mov     x1, x0                     // Save original pointer
    
// Align to 8-byte boundary for optimization
    ands    x2, x0, #7
    b.eq    _strlen_aligned
    
_strlen_align_loop:
    ldrb    w3, [x0], #1
    cbz     w3, _strlen_done
    ands    x2, x0, #7
    b.ne    _strlen_align_loop
    
_strlen_aligned:
// Process 8 bytes at a time using parallel zero detection
_strlen_word_loop:
    ldr     x2, [x0], #8              // Load 8 bytes
    
// Detect zero bytes using ARM64 bit manipulation
    mov     x3, #0x0101010101010101
    sub     x4, x2, x3
    bic     x4, x4, x2
    and     x4, x4, #0x8080808080808080
    cbnz    x4, _strlen_found_zero
    
    b       _strlen_word_loop
    
_strlen_found_zero:
// Back up and find exact zero position
    sub     x0, x0, #8
    
_strlen_byte_loop:
    ldrb    w2, [x0], #1
    cbnz    w2, _strlen_byte_loop
    
    sub     x0, x0, #1                // Back up to zero byte
    
_strlen_done:
    sub     x0, x0, x1                // Calculate length
    ret

// ============================================================================
// MEMORY COPY
// Fast memory copy using ARM64 optimizations
// Uses load/store pairs and SIMD when beneficial
// ============================================================================
_utils_memcpy:
// x0 = destination, x1 = source, x2 = size
// Returns destination pointer
    mov     x3, x0                     // Save original destination
    
    cbz     x2, _memcpy_done          // Nothing to copy
    
// Check for overlapping regions
    cmp     x0, x1
    b.eq    _memcpy_done              // Same pointer
    b.hi    _memcpy_check_overlap
    b       _memcpy_forward
    
_memcpy_check_overlap:
    add     x4, x1, x2                // source + size
    cmp     x0, x4
    b.lt    _memcpy_backward          // Overlap, copy backward
    
_memcpy_forward:
// Check alignment for optimization
    orr     x4, x0, x1
    tst     x4, #7
    b.ne    _memcpy_byte_forward
    
// Check if size is large enough for word copy
    cmp     x2, #16
    b.lt    _memcpy_byte_forward
    
_memcpy_word_forward:
// Copy 16 bytes at a time using load/store pairs
    cmp     x2, #16
    b.lt    _memcpy_remaining_forward
    
    ldp     x4, x5, [x1], #16         // Load 16 bytes
    stp     x4, x5, [x0], #16         // Store 16 bytes
    sub     x2, x2, #16
    b       _memcpy_word_forward
    
_memcpy_remaining_forward:
// Handle remaining bytes
    cbz     x2, _memcpy_done
    cmp     x2, #8
    b.lt    _memcpy_byte_forward
    
    ldr     x4, [x1], #8              // Load 8 bytes
    str     x4, [x0], #8              // Store 8 bytes
    sub     x2, x2, #8
    b       _memcpy_remaining_forward
    
_memcpy_byte_forward:
// Byte-by-byte copy
    cbz     x2, _memcpy_done
    ldrb    w4, [x1], #1
    strb    w4, [x0], #1
    sub     x2, x2, #1
    b       _memcpy_byte_forward
    
_memcpy_backward:
// Copy backward to handle overlap
    add     x0, x0, x2                // Point to end of destination
    add     x1, x1, x2                // Point to end of source
    
_memcpy_byte_backward:
    cbz     x2, _memcpy_done
    ldrb    w4, [x1, #-1]!            // Load and pre-decrement
    strb    w4, [x0, #-1]!            // Store and pre-decrement
    sub     x2, x2, #1
    b       _memcpy_byte_backward
    
_memcpy_done:
    mov     x0, x3                     // Return original destination
    ret

// ============================================================================
// MEMORY SET
// Set memory to specific value using ARM64 optimizations
// ============================================================================
_utils_memset:
// x0 = memory pointer, x1 = value (byte), x2 = size
// Returns memory pointer
    mov     x3, x0                     // Save original pointer
    
    cbz     x2, _memset_done          // Nothing to set
    
// Expand byte value to 64-bit pattern
    and     x1, x1, #0xFF             // Ensure byte value
    orr     x1, x1, x1, lsl #8        // 16-bit pattern
    orr     x1, x1, x1, lsl #16       // 32-bit pattern
    orr     x1, x1, x1, lsl #32       // 64-bit pattern
    
// Check alignment
    tst     x0, #7
    b.ne    _memset_align
    
// Check if size is large enough for word operations
    cmp     x2, #16
    b.lt    _memset_byte_loop
    
_memset_word_loop:
// Set 16 bytes at a time
    cmp     x2, #16
    b.lt    _memset_remaining
    
    stp     x1, x1, [x0], #16         // Store 16 bytes
    sub     x2, x2, #16
    b       _memset_word_loop
    
_memset_remaining:
// Handle remaining bytes
    cbz     x2, _memset_done
    cmp     x2, #8
    b.lt    _memset_byte_loop
    
    str     x1, [x0], #8              // Store 8 bytes
    sub     x2, x2, #8
    b       _memset_remaining
    
_memset_align:
// Align to 8-byte boundary
    tst     x0, #1
    b.eq    1f
    strb    w1, [x0], #1
    sub     x2, x2, #1
1:  tst     x0, #2
    b.eq    1f
    strh    w1, [x0], #2
    sub     x2, x2, #2
1:  tst     x0, #4
    b.eq    _memset_word_loop
    str     w1, [x0], #4
    sub     x2, x2, #4
    b       _memset_word_loop
    
_memset_byte_loop:
// Byte-by-byte setting
    cbz     x2, _memset_done
    strb    w1, [x0], #1
    sub     x2, x2, #1
    b       _memset_byte_loop
    
_memset_done:
    mov     x0, x3                     // Return original pointer
    ret

// ============================================================================
// NUMBER TO STRING CONVERSION
// Convert integer to decimal string representation
// Uses ARM64 division and remainder operations
// ============================================================================
_utils_itoa:
// x0 = number, x1 = buffer, x2 = base (usually 10)
// Returns buffer pointer
    mov     x3, x1                     // Save buffer start
    mov     x4, #0                     // Digit count
    
// Handle zero special case
    cbnz    x0, _itoa_not_zero
    mov     w5, #'0'
    strb    w5, [x1], #1
    strb    wzr, [x1]                 // Null terminate
    mov     x0, x3
    ret
    
_itoa_not_zero:
// Handle negative numbers (for base 10)
    cmp     x2, #10
    b.ne    _itoa_positive
    tst     x0, #(1UL << 63)          // Check sign bit
    b.eq    _itoa_positive
    
    mov     w5, #'-'
    strb    w5, [x1], #1              // Store minus sign
    neg     x0, x0                     // Make positive
    
_itoa_positive:
// Convert digits (stored in reverse order)
    mov     x5, x1                     // Start of digits
    
_itoa_digit_loop:
    udiv    x6, x0, x2                // x0 / base
    msub    x7, x6, x2, x0            // x0 % base (remainder)
    
    cmp     x7, #10
    b.lt    _itoa_decimal_digit
    add     x7, x7, #('A' - 10)       // Hex digit A-F
    b       _itoa_store_digit
    
_itoa_decimal_digit:
    add     x7, x7, #'0'              // Decimal digit 0-9
    
_itoa_store_digit:
    strb    w7, [x1], #1              // Store digit
    add     x4, x4, #1                // Increment count
    mov     x0, x6                     // Continue with quotient
    cbnz    x0, _itoa_digit_loop
    
// Null terminate
    strb    wzr, [x1]
    
// Reverse the digits
    sub     x1, x1, #1                // Point to last digit
    
_itoa_reverse_loop:
    cmp     x5, x1
    b.ge    _itoa_done
    
    ldrb    w6, [x5]                  // Load from start
    ldrb    w7, [x1]                  // Load from end
    strb    w7, [x5]                  // Store at start
    strb    w6, [x1]                  // Store at end
    
    add     x5, x5, #1                // Move start forward
    sub     x1, x1, #1                // Move end backward
    b       _itoa_reverse_loop
    
_itoa_done:
    mov     x0, x3                     // Return buffer start
    ret

// ============================================================================
// HEX DUMP UTILITY
// Debug utility to dump memory in hex format
// Uses ARM64 optimized formatting
// ============================================================================
_utils_hexdump:
// x0 = memory pointer, x1 = size
// Function prologue
    stp     x29, x30, [sp, #-64]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    str     x23, [sp, #48]
    mov     x29, sp
    
    mov     x19, x0                    // Memory pointer
    mov     x20, x1                    // Size
    mov     x21, #0                    // Current offset
    
_hexdump_line_loop:
    cmp     x21, x20
    b.ge    _hexdump_done
    
// Print offset
    mov     x0, x21
    adrp    x1, .L_hex_buffer@PAGE
    add     x1, x1, .L_hex_buffer@PAGEOFF
    mov     x2, #16                    // Hex base
    bl      _utils_itoa
    
    adrp    x0, .L_hex_buffer@PAGE
    add     x0, x0, .L_hex_buffer@PAGEOFF
    bl      _utils_print_string
    
// Print ": "
    adrp    x0, .L_colon_space@PAGE
    add     x0, x0, .L_colon_space@PAGEOFF
    bl      _utils_print_string
    
// Print up to 16 bytes in hex
    mov     x22, #0                    // Bytes in this line
    
_hexdump_byte_loop:
    cmp     x22, #16
    b.ge    _hexdump_newline
    add     x23, x21, x22
    cmp     x23, x20
    b.ge    _hexdump_newline
    
    ldrb    w0, [x19, x23]            // Load byte
    adrp    x1, .L_hex_buffer@PAGE
    add     x1, x1, .L_hex_buffer@PAGEOFF
    mov     x2, #16
    bl      _utils_itoa
    
    adrp    x0, .L_hex_buffer@PAGE
    add     x0, x0, .L_hex_buffer@PAGEOFF
    bl      _utils_print_string
    
    adrp    x0, .L_space@PAGE
    add     x0, x0, .L_space@PAGEOFF
    bl      _utils_print_string
    
    add     x22, x22, #1
    b       _hexdump_byte_loop
    
_hexdump_newline:
    adrp    x0, .L_newline@PAGE
    add     x0, x0, .L_newline@PAGEOFF
    bl      _utils_print_string
    
    add     x21, x21, #16             // Next line
    b       _hexdump_line_loop
    
_hexdump_done:
// Function epilogue
    ldr     x23, [sp, #48]
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #64
    ret

// ============================================================================
// DATA SECTION
// Static strings and buffers for utility functions
// ============================================================================
.data
.align 8
.L_usage_text:
    .asciz "ARM64 Assembler v1.0\n"
    .asciz "Usage: assembler <input.s> [-o output.o]\n"
    .asciz "  input.s    - ARM64 assembly source file\n"
    .asciz "  -o output  - Output object file (default: a.out)\n\n"
    .asciz "Options:\n"
    .asciz "  -h, --help - Show this help message\n"
    .asciz "  -v         - Verbose output\n\n"

.L_colon_space:     .asciz ": "
.L_space:           .asciz " "
.L_newline:         .asciz "\n"

.bss
.align 8
.L_hex_buffer:      .space 32           // Buffer for hex conversion

// End of utils.s
