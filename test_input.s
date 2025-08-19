// Sample ARM64 Assembly Program
// Test input for the ARM64 assembler
// Demonstrates various ARM64 instructions and addressing modes

.text
.global _start

// ============================================================================
// PROGRAM ENTRY POINT
// Simple program that demonstrates ARM64 instruction set
// ============================================================================
_start:
// Function prologue with ARM64 optimizations
    stp     x29, x30, [sp, #-32]!      // Save frame pointer and link register
    stp     x19, x20, [sp, #16]        // Save callee-saved registers
    mov     x29, sp                    // Set up frame pointer
    
// Load immediate values
    mov     x19, #42                   // Load immediate into x19
    mov     x20, #0x1000               // Load hex immediate
    
// Arithmetic operations
    add     x0, x19, x20               // Add registers
    sub     x1, x20, x19               // Subtract registers
    mul     x2, x19, x20               // Multiply registers
    
// Logical operations
    and     x3, x19, x20               // Bitwise AND
    orr     x4, x19, x20               // Bitwise OR
    eor     x5, x19, x20               // Bitwise XOR
    
// Shift operations
    lsl     x6, x19, #2                // Logical shift left
    lsr     x7, x20, #4                // Logical shift right
    asr     x8, x19, #1                // Arithmetic shift right
    
// Memory operations
    adrp    x9, data_section@PAGE      // Load page address
    add     x9, x9, data_section@PAGEOFF
    
    ldr     x10, [x9]                  // Load from memory
    str     x19, [x9, #8]              // Store to memory with offset
    
// Load/store pairs
    ldp     x11, x12, [x9]             // Load pair
    stp     x19, x20, [x9, #16]        // Store pair with offset
    
// Conditional operations
    cmp     x19, x20                   // Compare registers
    csel    x13, x19, x20, gt          // Conditional select (greater than)
    
// Branch operations
    bl      subroutine                 // Branch with link
    b       end_program                // Unconditional branch
    
// ============================================================================
// SUBROUTINE EXAMPLE
// Demonstrates function calls and register usage
// ============================================================================
subroutine:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
// Fused multiply-add (ARM64 optimization)
    madd    x0, x19, x20, x0           // x0 = (x19 * x20) + x0
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret
    
// ============================================================================
// PROGRAM TERMINATION
// Clean exit with ARM64 epilogue
// ============================================================================
end_program:
// Set exit code
    mov     x0, #0                     // Success exit code
    
// Function epilogue
    ldp     x19, x20, [sp, #16]        // Restore callee-saved registers
    ldp     x29, x30, [sp], #32        // Restore frame and link, adjust stack
    
// System exit
    mov     x16, #1                    // SYS_EXIT system call number
    svc     #0x80                      // Invoke system call

// ============================================================================
// DATA SECTION
// Sample data for memory operations
// ============================================================================
.data
.align 8
data_section:
    .quad   0x123456789ABCDEF0         // 64-bit data
    .quad   0xFEDCBA9876543210         // Another 64-bit value
    .quad   0                          // Zero initialized
    .quad   0                          // Space for store operations

message:
    .asciz  "Hello, ARM64 World!"       // Null-terminated string

// ============================================================================
// BSS SECTION
// Uninitialized data
// ============================================================================
.bss
.align 8
buffer:         .space 1024             // 1KB buffer
temp_storage:   .space 64               // Temporary storage

// End of test program
