// ARM64 Assembler - Output Module
// Apple Silicon (M3 Max) Compatible Object File Generation
// Optimized with ARM64 file I/O and memory operations

.text
.global _output_write
.align 4

// Object file format constants
.equ ELF_MAGIC,         0x464C457F      // ELF magic number (little endian)
.equ ELF_CLASS64,       2               // 64-bit objects
.equ ELF_DATA2LSB,      1               // Little endian data
.equ ELF_VERSION,       1               // Current version
.equ ELF_OSABI_SYSV,    0               // System V ABI
.equ ELF_TYPE_REL,      1               // Relocatable file
.equ ELF_MACHINE_AARCH64, 183           // ARM64 machine type

// ELF header size
.equ ELF_HEADER_SIZE,   64
.equ SECTION_HEADER_SIZE, 64
.equ SYMBOL_ENTRY_SIZE, 24

// Section types
.equ SHT_NULL,          0
.equ SHT_PROGBITS,      1
.equ SHT_SYMTAB,        2
.equ SHT_STRTAB,        3
.equ SHT_RELA,          4

// Section flags
.equ SHF_WRITE,         0x1
.equ SHF_ALLOC,         0x2
.equ SHF_EXECINSTR,     0x4

.data
.align 8
output_filename:    .space 256          // Output filename buffer
elf_header:         .space ELF_HEADER_SIZE
section_headers:    .space 1024         // Space for section headers
string_table:       .space 2048         // String table for section names
symbol_table_out:   .space 4096         // Symbol table for output

// Section name strings
.align 8
sect_null_name:     .asciz ""
sect_text_name:     .asciz ".text"
sect_data_name:     .asciz ".data"
sect_bss_name:      .asciz ".bss"
sect_symtab_name:   .asciz ".symtab"
sect_strtab_name:   .asciz ".strtab"
sect_shstrtab_name: .asciz ".shstrtab"

.text

// ============================================================================
// OUTPUT WRITE FUNCTION
// Write generated machine code to object file
// Uses ARM64 optimized file I/O and ELF generation
// ============================================================================
_output_write:
// Function prologue - Apple Silicon optimized
    stp     x29, x30, [sp, #-64]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    stp     x23, x24, [sp, #48]
    mov     x29, sp
    
    mov     x19, x0                    // Code buffer
    mov     x20, x1                    // Code size
    
// Create ELF header
    bl      _create_elf_header
    cbnz    x0, _output_error
    
// Create section headers
    mov     x0, x20                    // Code size
    bl      _create_section_headers
    cbnz    x0, _output_error
    
// Create string table
    bl      _create_string_table
    cbnz    x0, _output_error
    
// Create symbol table
    bl      _create_symbol_table
    cbnz    x0, _output_error
    
// Open output file
    bl      _get_output_filename
    mov     x1, #0x241                 // O_WRONLY | O_CREAT | O_TRUNC
    mov     x2, #0644                // File permissions
    bl      _sys_open
    mov     x21, x0                    // Save file descriptor
    cmp     x21, #0
    b.lt    _output_error
    
// Write ELF header
    mov     x0, x21                    // File descriptor
    adrp    x1, elf_header@PAGE
    add     x1, x1, elf_header@PAGEOFF
    mov     x2, #ELF_HEADER_SIZE
    bl      _sys_write
    cmp     x0, #ELF_HEADER_SIZE
    b.ne    _output_file_error
    
// Write code section
    mov     x0, x21                    // File descriptor
    mov     x1, x19                    // Code buffer
    mov     x2, x20                    // Code size
    bl      _sys_write
    cmp     x0, x20
    b.ne    _output_file_error
    
// Write section headers
    mov     x0, x21                    // File descriptor
    adrp    x1, section_headers@PAGE
    add     x1, x1, section_headers@PAGEOFF
    mov     x2, #1024                  // Section headers size
    bl      _sys_write
    
// Write string table
    mov     x0, x21                    // File descriptor
    adrp    x1, string_table@PAGE
    add     x1, x1, string_table@PAGEOFF
    mov     x2, #2048                  // String table size
    bl      _sys_write
    
// Close file
    mov     x0, x21
    bl      _sys_close
    
    mov     x0, #0                     // Success
    b       _output_exit
    
_output_file_error:
// Close file if open
    cmp     x21, #0
    b.lt    _output_error
    mov     x0, x21
    bl      _sys_close
    
_output_error:
    mov     x0, #1                     // Error
    
_output_exit:
// Function epilogue
    ldp     x23, x24, [sp, #48]
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #64
    ret

// ============================================================================
// ELF HEADER CREATION
// Create ELF64 header for ARM64 object file
// Uses ARM64 optimized structure initialization
// ============================================================================
_create_elf_header:
// Function prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    adrp    x19, elf_header@PAGE
    add     x19, x19, elf_header@PAGEOFF
    
// Zero the header first
    mov     x0, x19
    mov     x1, #ELF_HEADER_SIZE
    bl      _utils_zero_memory
    
// ELF identification (e_ident)
    movz    w0, #0x457F
    movk    w0, #0x464C, lsl #16
    str     w0, [x19]                  // Magic number
    mov     w0, #ELF_CLASS64
    strb    w0, [x19, #4]              // 64-bit
    mov     w0, #ELF_DATA2LSB
    strb    w0, [x19, #5]              // Little endian
    mov     w0, #ELF_VERSION
    strb    w0, [x19, #6]              // Version
    mov     w0, #ELF_OSABI_SYSV
    strb    w0, [x19, #7]              // OS/ABI
    
// ELF header fields
    mov     w0, #ELF_TYPE_REL
    strh    w0, [x19, #16]             // e_type: relocatable
    mov     w0, #ELF_MACHINE_AARCH64
    strh    w0, [x19, #18]             // e_machine: ARM64
    mov     w0, #ELF_VERSION
    str     w0, [x19, #20]             // e_version
    
// Entry point (0 for relocatable)
    str     xzr, [x19, #24]            // e_entry
    
// Program header offset (0 for relocatable)
    str     xzr, [x19, #32]            // e_phoff
    
// Section header offset (after ELF header + code)
    mov     x0, #ELF_HEADER_SIZE
    add     x0, x0, x20                // + code size (passed from caller)
    str     x0, [x19, #40]             // e_shoff
    
// Flags (0 for ARM64)
    str     wzr, [x19, #48]            // e_flags
    
// Header sizes
    mov     w0, #ELF_HEADER_SIZE
    strh    w0, [x19, #52]             // e_ehsize
    strh    wzr, [x19, #54]            // e_phentsize (no program headers)
    strh    wzr, [x19, #56]            // e_phnum (no program headers)
    mov     w0, #SECTION_HEADER_SIZE
    strh    w0, [x19, #58]             // e_shentsize
    mov     w0, #7                     // Number of sections
    strh    w0, [x19, #60]             // e_shnum
    mov     w0, #6                     // String table section index
    strh    w0, [x19, #62]             // e_shstrndx
    
    mov     x0, #0                     // Success
    
// Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// SECTION HEADERS CREATION
// Create section headers for ELF object file
// Uses ARM64 optimized structure filling
// ============================================================================
_create_section_headers:
// Function prologue
    stp     x29, x30, [sp, #-48]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    mov     x29, sp
    
    mov     x20, x0                    // Code size
    adrp    x19, section_headers@PAGE
    add     x19, x19, section_headers@PAGEOFF
    
// Zero section headers
    mov     x0, x19
    mov     x1, #1024
    bl      _utils_zero_memory
    
    mov     x21, #0                    // Current section index
    mov     x22, x19                   // Current section header pointer
    
// Section 0: NULL section (required)
    bl      _create_null_section
    add     x21, x21, #1
    add     x22, x22, #SECTION_HEADER_SIZE
    
// Section 1: .text section
    mov     x0, x22
    mov     x1, x20                    // Code size
    bl      _create_text_section
    add     x21, x21, #1
    add     x22, x22, #SECTION_HEADER_SIZE
    
// Section 2: .data section
    mov     x0, x22
    bl      _create_data_section
    add     x21, x21, #1
    add     x22, x22, #SECTION_HEADER_SIZE
    
// Section 3: .bss section
    mov     x0, x22
    bl      _create_bss_section
    add     x21, x21, #1
    add     x22, x22, #SECTION_HEADER_SIZE
    
// Section 4: .symtab section
    mov     x0, x22
    bl      _create_symtab_section
    add     x21, x21, #1
    add     x22, x22, #SECTION_HEADER_SIZE
    
// Section 5: .strtab section
    mov     x0, x22
    bl      _create_strtab_section
    add     x21, x21, #1
    add     x22, x22, #SECTION_HEADER_SIZE
    
// Section 6: .shstrtab section (section header string table)
    mov     x0, x22
    bl      _create_shstrtab_section
    
    mov     x0, #0                     // Success
    
// Function epilogue
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #48
    ret

// ============================================================================
// INDIVIDUAL SECTION CREATION FUNCTIONS
// Create specific section headers with ARM64 optimizations
// ============================================================================

// Create NULL section (section 0)
_create_null_section:
// x22 = section header pointer
// NULL section is already zeroed
    ret

// Create .text section
_create_text_section:
// x0 = section header pointer, x1 = code size
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    mov     x9, x0                     // Section header
    mov     x10, x1                    // Code size
    
// sh_name (offset in string table)
    mov     w0, #1                     // ".text" offset
    str     w0, [x9]
    
// sh_type
    mov     w0, #SHT_PROGBITS
    str     w0, [x9, #4]
    
// sh_flags
    mov     x0, #(SHF_ALLOC | SHF_EXECINSTR)
    str     x0, [x9, #8]
    
// sh_addr (0 for relocatable)
    str     xzr, [x9, #16]
    
// sh_offset (after ELF header)
    mov     x0, #ELF_HEADER_SIZE
    str     x0, [x9, #24]
    
// sh_size
    str     x10, [x9, #32]             // Code size
    
// sh_link, sh_info (0 for .text)
    str     wzr, [x9, #40]
    str     wzr, [x9, #44]
    
// sh_addralign
    mov     x0, #4                     // 4-byte alignment for instructions
    str     x0, [x9, #48]
    
// sh_entsize (0 for .text)
    str     xzr, [x9, #56]
    
    ldp     x29, x30, [sp], #16
    ret

// Create .data section
_create_data_section:
// x0 = section header pointer
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    mov     x9, x0                     // Section header
    
// sh_name
    mov     w0, #7                     // ".data" offset
    str     w0, [x9]
    
// sh_type
    mov     w0, #SHT_PROGBITS
    str     w0, [x9, #4]
    
// sh_flags
    mov     x0, #(SHF_WRITE | SHF_ALLOC)
    str     x0, [x9, #8]
    
// Other fields zeroed (no data section content in this simple assembler)
    
    ldp     x29, x30, [sp], #16
    ret

// Create .bss section
_create_bss_section:
// x0 = section header pointer
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    mov     x9, x0                     // Section header
    
// sh_name
    mov     w0, #13                    // ".bss" offset
    str     w0, [x9]
    
// sh_type
    mov     w0, #SHT_PROGBITS
    str     w0, [x9, #4]
    
// sh_flags
    mov     x0, #(SHF_WRITE | SHF_ALLOC)
    str     x0, [x9, #8]
    
    ldp     x29, x30, [sp], #16
    ret

// Create .symtab section
_create_symtab_section:
// x0 = section header pointer
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    mov     x9, x0                     // Section header
    
// sh_name
    mov     w0, #18                    // ".symtab" offset
    str     w0, [x9]
    
// sh_type
    mov     w0, #SHT_SYMTAB
    str     w0, [x9, #4]
    
// sh_link (string table section index)
    mov     w0, #5                     // .strtab section
    str     w0, [x9, #40]
    
// sh_entsize
    mov     x0, #SYMBOL_ENTRY_SIZE
    str     x0, [x9, #56]
    
    ldp     x29, x30, [sp], #16
    ret

// Create .strtab section
_create_strtab_section:
// x0 = section header pointer
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    mov     x9, x0                     // Section header
    
// sh_name
    mov     w0, #26                    // ".strtab" offset
    str     w0, [x9]
    
// sh_type
    mov     w0, #SHT_STRTAB
    str     w0, [x9, #4]
    
    ldp     x29, x30, [sp], #16
    ret

// Create .shstrtab section
_create_shstrtab_section:
// x0 = section header pointer
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    mov     x9, x0                     // Section header
    
// sh_name
    mov     w0, #34                    // ".shstrtab" offset
    str     w0, [x9]
    
// sh_type
    mov     w0, #SHT_STRTAB
    str     w0, [x9, #4]
    
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// STRING TABLE CREATION
// Create section header string table
// Uses ARM64 optimized string copying
// ============================================================================
_create_string_table:
// Function prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    adrp    x19, string_table@PAGE
    add     x19, x19, string_table@PAGEOFF
    
// Zero string table
    mov     x0, x19
    mov     x1, #2048
    bl      _utils_zero_memory
    
    mov     x20, x19                   // Current position
    
// Add null string (offset 0)
    add     x20, x20, #1
    
// Add ".text" (offset 1)
    adrp    x0, sect_text_name@PAGE
    add     x0, x0, sect_text_name@PAGEOFF
    mov     x1, x20
    bl      _utils_strcpy
    add     x20, x20, #6               // Length of ".text" + 1
    
// Add ".data" (offset 7)
    adrp    x0, sect_data_name@PAGE
    add     x0, x0, sect_data_name@PAGEOFF
    mov     x1, x20
    bl      _utils_strcpy
    add     x20, x20, #6               // Length of ".data" + 1
    
// Add ".bss" (offset 13)
    adrp    x0, sect_bss_name@PAGE
    add     x0, x0, sect_bss_name@PAGEOFF
    mov     x1, x20
    bl      _utils_strcpy
    add     x20, x20, #5               // Length of ".bss" + 1
    
// Add ".symtab" (offset 18)
    adrp    x0, sect_symtab_name@PAGE
    add     x0, x0, sect_symtab_name@PAGEOFF
    mov     x1, x20
    bl      _utils_strcpy
    add     x20, x20, #8               // Length of ".symtab" + 1
    
// Add ".strtab" (offset 26)
    adrp    x0, sect_strtab_name@PAGE
    add     x0, x0, sect_strtab_name@PAGEOFF
    mov     x1, x20
    bl      _utils_strcpy
    add     x20, x20, #8               // Length of ".strtab" + 1
    
// Add ".shstrtab" (offset 34)
    adrp    x0, sect_shstrtab_name@PAGE
    add     x0, x0, sect_shstrtab_name@PAGEOFF
    mov     x1, x20
    bl      _utils_strcpy
    
    mov     x0, #0                     // Success
    
// Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// SYMBOL TABLE CREATION
// Create symbol table from assembled symbols
// ============================================================================
_create_symbol_table:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
// For now, create minimal symbol table
// Full implementation would export symbols from encoder
    adrp    x0, symbol_table_out@PAGE
    add     x0, x0, symbol_table_out@PAGEOFF
    mov     x1, #4096
    bl      _utils_zero_memory
    
    mov     x0, #0                     // Success
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// UTILITY FUNCTIONS
// File management and string operations
// ============================================================================

// Get output filename
_get_output_filename:
    adrp    x0, output_filename@PAGE
    add     x0, x0, output_filename@PAGEOFF
    
// Check if filename is set, otherwise use default
    ldrb    w1, [x0]
    cbnz    w1, 1f
    
// Use default filename
    adrp    x1, .L_default_output@PAGE
    add     x1, x1, .L_default_output@PAGEOFF
    bl      _utils_strcpy
    
1:  ret

// Set output filename (called from main)
_set_output_filename:
// x0 = filename string
    adrp    x1, output_filename@PAGE
    add     x1, x1, output_filename@PAGEOFF
    bl      _utils_strcpy
    ret

.data
.align 8
.L_default_output:  .asciz "a.out"

// End of output.s
