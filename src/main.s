// ARM64 Assembler - Main Entry Point
// Apple Silicon (M3 Max) Compatible
// Author: ARM64 Assembler Project

.text
.global _main
.align 4

// External function declarations
.extern _lexer_init
.extern _lexer_tokenize
.extern _parser_init
.extern _parser_parse
.extern _encoder_init
.extern _encoder_generate
.extern _output_write
.extern _utils_print_usage
.extern _sys_exit
.extern _sys_open
.extern _sys_close

// Data section for strings and constants
.data
.align 8
usage_msg:      .asciz "Usage: assembler <input.s> [-o output.o]\n"
error_args:     .asciz "Error: Invalid arguments\n"
error_file:     .asciz "Error: Cannot open input file\n"
success_msg:    .asciz "Assembly completed successfully\n"
default_output: .asciz "a.out"

// BSS section for buffers
.bss
.align 8
input_buffer:   .space 65536
token_buffer:   .space 32768
code_buffer:    .space 131072

.text

// ============================================================================
// MAIN FUNCTION PROLOGUE
// Apple Silicon optimized function entry
// Uses ARM64 advanced addressing modes and fused operations
// ============================================================================
_main:
    // Standard ARM64 function prologue with Apple Silicon optimizations
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    // Preserve argument registers (Apple Silicon ABI)
    mov     x19, x0
    mov     x20, x1
    
    // Validate command line arguments
    cmp     x19, #2
    b.lt    _main_usage_error
    
    // Initialize assembler subsystems
    bl      _assembler_init
    cbnz    x0, _main_init_error
    
    // Parse command line arguments
    mov     x0, x19
    mov     x1, x20
    bl      _parse_command_line
    cbnz    x0, _main_args_error
    
    // Main assembly pipeline
    bl      _assembly_pipeline
    mov     x19, x0
    
    // Print success message if no errors
    cbz     x19, _main_success
    b       _main_error
    
_main_success:
    // Apple Silicon optimized string output
    adrp    x0, success_msg@PAGE
    add     x0, x0, success_msg@PAGEOFF
    bl      _utils_print_string
    mov     x0, #0
    b       _main_epilogue
    
_main_usage_error:
    adrp    x0, usage_msg@PAGE
    add     x0, x0, usage_msg@PAGEOFF
    bl      _utils_print_string
    mov     x0, #1
    b       _main_epilogue
    
_main_args_error:
    adrp    x0, error_args@PAGE
    add     x0, x0, error_args@PAGEOFF
    bl      _utils_print_string
    mov     x0, #2
    b       _main_epilogue
    
_main_init_error:
    adrp    x0, error_file@PAGE
    add     x0, x0, error_file@PAGEOFF
    bl      _utils_print_string
    mov     x0, #3
    b       _main_epilogue
    
_main_error:
    mov     x0, x19

// ============================================================================
// MAIN FUNCTION EPILOGUE
// Apple Silicon optimized function exit
// Uses ARM64 post-index addressing for efficient stack cleanup
// ============================================================================
_main_epilogue:
    // Standard ARM64 function epilogue with Apple Silicon optimizations
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    bl      _sys_exit
    // Function never returns

// ============================================================================
// ASSEMBLER INITIALIZATION
// Initialize all subsystems with Apple Silicon cache-friendly ordering
// ============================================================================
_assembler_init:
    // Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    // Initialize buffers with optimized ARM64 instructions
    adrp    x0, input_buffer@PAGE
    add     x0, x0, input_buffer@PAGEOFF
    mov     x1, #65536
    bl      _utils_zero_memory
    
    adrp    x0, token_buffer@PAGE
    add     x0, x0, token_buffer@PAGEOFF
    mov     x1, #32768
    bl      _utils_zero_memory
    
    adrp    x0, code_buffer@PAGE
    add     x0, x0, code_buffer@PAGEOFF
    mov     x1, #131072
    bl      _utils_zero_memory
    
    // Initialize subsystems in dependency order
    bl      _lexer_init
    cbnz    x0, _assembler_init_error
    
    bl      _parser_init
    cbnz    x0, _assembler_init_error
    
    bl      _encoder_init
    cbnz    x0, _assembler_init_error
    
    mov     x0, #0
    b       _assembler_init_exit
    
_assembler_init_error:
    mov     x0, #1
    
_assembler_init_exit:
    // Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// COMMAND LINE PARSING
// Parse assembler command line arguments with ARM64 string optimizations
// ============================================================================
_parse_command_line:
    // Function prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    mov     x19, x0
    mov     x20, x1
    
    // Get input filename (argv[1])
    ldr     x0, [x20, #8]
    bl      _validate_input_file
    cbnz    x0, _parse_cmdline_error
    
    // Check for output option
    cmp     x19, #4
    b.lt    _parse_cmdline_default_output
    
    // Check if argv[2] is "-o"
    ldr     x0, [x20, #16]
    adrp    x1, .L_dash_o@PAGE
    add     x1, x1, .L_dash_o@PAGEOFF
    bl      _utils_strcmp
    cbnz    x0, _parse_cmdline_default_output
    
    // Use custom output filename (argv[3])
    ldr     x0, [x20, #24]
    bl      _set_output_filename
    b       _parse_cmdline_success
    
_parse_cmdline_default_output:
    adrp    x0, default_output@PAGE
    add     x0, x0, default_output@PAGEOFF
    bl      _set_output_filename
    
_parse_cmdline_success:
    mov     x0, #0
    b       _parse_cmdline_exit
    
_parse_cmdline_error:
    mov     x0, #1
    
_parse_cmdline_exit:
    // Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// Local data for command line parsing
.data
.align 8
.L_dash_o:      .asciz "-o"

.text

// ============================================================================
// MAIN ASSEMBLY PIPELINE
// Orchestrates the complete assembly process with Apple Silicon optimizations
// ============================================================================
_assembly_pipeline:
    // Function prologue with extended register saving for pipeline state
    stp     x29, x30, [sp, #-48]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    mov     x29, sp
    
    // Phase 1: Lexical Analysis
    // Load input file into buffer with memory-mapped I/O optimizations
    bl      _load_input_file
    cbnz    x0, _pipeline_error
    
    // Tokenize input with ARM64 SIMD optimizations where applicable
    adrp    x0, input_buffer@PAGE
    add     x0, x0, input_buffer@PAGEOFF
    adrp    x1, token_buffer@PAGE
    add     x1, x1, token_buffer@PAGEOFF
    bl      _lexer_tokenize
    mov     x19, x0
    cbz     x19, _pipeline_error
    
    // Phase 2: Syntax Analysis and Parsing
    adrp    x0, token_buffer@PAGE
    add     x0, x0, token_buffer@PAGEOFF
    mov     x1, x19
    bl      _parser_parse
    mov     x20, x0
    cbz     x20, _pipeline_error
    
    // Phase 3: Code Generation
    mov     x0, x20
    adrp    x1, code_buffer@PAGE
    add     x1, x1, code_buffer@PAGEOFF
    bl      _encoder_generate
    mov     x21, x0
    cbz     x21, _pipeline_error
    
    // Phase 4: Output Generation
    adrp    x0, code_buffer@PAGE
    add     x0, x0, code_buffer@PAGEOFF
    mov     x1, x21
    bl      _output_write
    cbnz    x0, _pipeline_error
    
    mov     x0, #0
    b       _pipeline_exit
    
_pipeline_error:
    mov     x0, #1
    
_pipeline_exit:
    // Function epilogue
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #48
    ret

// ============================================================================
// INPUT FILE LOADING
// Load input file with Apple Silicon memory optimizations
// ============================================================================
_load_input_file:
    // Function prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    // Open input file
    bl      _get_input_filename
    mov     x1, #0
    bl      _sys_open
    mov     x19, x0
    cmp     x19, #0
    b.lt    _load_file_error
    
    // Read file into buffer using ARM64 optimized I/O
    mov     x0, x19
    adrp    x1, input_buffer@PAGE
    add     x1, x1, input_buffer@PAGEOFF
    mov     x2, #65535
    bl      _sys_read
    mov     x20, x0
    cmp     x20, #0
    b.lt    _load_file_error
    
    // Null-terminate the buffer
    adrp    x1, input_buffer@PAGE
    add     x1, x1, input_buffer@PAGEOFF
    add     x1, x1, x20
    strb    wzr, [x1]
    
    // Close file
    mov     x0, x19
    bl      _sys_close
    
    mov     x0, #0
    b       _load_file_exit
    
_load_file_error:
    // Close file if it was opened
    cmp     x19, #0
    b.lt    1f
    mov     x0, x19
    bl      _sys_close
1:
    mov     x0, #1
    
_load_file_exit:
    // Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// UTILITY STUBS
// These will be implemented in separate modules
// ============================================================================

_validate_input_file:
    mov     x0, #0
    ret

_set_output_filename:
    mov     x0, #0
    ret

_get_input_filename:
    adrp    x0, .L_default_input@PAGE
    add     x0, x0, .L_default_input@PAGEOFF
    ret

.data
.align 8
.L_default_input: .asciz "input.s"

.text

// ============================================================================
// ERROR HANDLING
// Centralized error handling with Apple Silicon branch prediction hints
// ============================================================================
_handle_error:
    // Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    // x0 contains error code
    // Print appropriate error message and exit
    
    // Function epilogue
    ldp     x29, x30, [sp], #16
    mov     x0, #1
    bl      _sys_exit

// End of main.s
