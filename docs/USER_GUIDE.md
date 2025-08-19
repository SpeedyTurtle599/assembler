# ARM64 Assembler User Guide

## Quick Start

### Installation
```bash
git clone <repository>
cd assembler
./build.sh
```

### Basic Usage
```bash
./assembler input.s -o output.o
```

## Command Line Options

```
assembler <input.s> [options]

Options:
  -o <file>     Output file name (default: a.out)
  -h, --help    Show help message
  -v            Verbose output
```

## Assembly Language Syntax

### Comments
```assembly
# This is a line comment
mov x0, #42    # End of line comment
```

### Labels
```assembly
start_label:
    mov x0, #1
    b   start_label
```

### Directives
```assembly
.text                   # Code section
.data                   # Data section  
.bss                    # Uninitialized data
.global _start          # Global symbol
.align 8                # Alignment directive
```

### Instructions

#### Data Movement
```assembly
mov     x0, #42         # Move immediate
mov     x1, x0          # Move register
```

#### Arithmetic
```assembly
add     x0, x1, x2      # Add registers
sub     x0, x1, #10     # Subtract immediate
mul     x0, x1, x2      # Multiply
madd    x0, x1, x2, x3  # Multiply-add: x0 = (x1*x2) + x3
```

#### Logical Operations
```assembly
and     x0, x1, x2      # Bitwise AND
orr     x0, x1, x2      # Bitwise OR
eor     x0, x1, x2      # Bitwise XOR
lsl     x0, x1, #2      # Logical shift left
```

#### Memory Access
```assembly
ldr     x0, [x1]        # Load from memory
str     x0, [x1, #8]    # Store with offset
ldp     x0, x1, [x2]    # Load pair
stp     x0, x1, [x2]    # Store pair
```

#### Branches
```assembly
b       label           # Unconditional branch
bl      function        # Branch with link
ret                     # Return
cbz     x0, label       # Branch if zero
cmp     x0, x1          # Compare
b.eq    label           # Branch if equal
```

### Registers

#### General Purpose Registers
- `x0-x30`: 64-bit general purpose registers
- `w0-w30`: 32-bit views of general purpose registers
- `xzr/wzr`: Zero register
- `sp`: Stack pointer
- `x29`: Frame pointer
- `x30`: Link register

#### Special Registers
- `pc`: Program counter
- System registers (accessed via mrs/msr)

### Addressing Modes

#### Immediate
```assembly
mov     x0, #42         # Immediate value
add     x0, x1, #100    # Immediate operand
```

#### Register
```assembly
add     x0, x1, x2      # Register operand
```

#### Memory
```assembly
ldr     x0, [x1]        # Base register
ldr     x0, [x1, #8]    # Base + offset
ldr     x0, [x1, x2]    # Base + index
ldr     x0, [x1], #8    # Post-indexed
ldr     x0, [x1, #8]!   # Pre-indexed
```

## Sample Programs

### Hello World
```assembly
.text
.global _start

_start:
    # Write system call
    mov     x0, #1              # stdout
    adrp    x1, hello@PAGE
    add     x1, x1, hello@PAGEOFF
    mov     x2, #13             # string length
    mov     x16, #4             # sys_write
    svc     #0x80

    # Exit system call
    mov     x0, #0              # exit code
    mov     x16, #1             # sys_exit
    svc     #0x80

.data
hello:  .asciz "Hello World!\n"
```

### Function Example
```assembly
.text
.global _start

_start:
    mov     x0, #5
    bl      factorial
    
    # Exit with result
    mov     x16, #1
    svc     #0x80

factorial:
    # Prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    mov     x19, x0             # Save n
    cmp     x19, #1
    b.le    .L_base
    
    sub     x0, x19, #1
    bl      factorial
    mul     x0, x0, x19
    b       .L_return
    
.L_base:
    mov     x0, #1
    
.L_return:
    # Epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret
```

### Data Structures
```assembly
.data
.align 8
array:      .quad 1, 2, 3, 4, 5
string:     .asciz "Hello"
number:     .quad 42

.bss
.align 8
buffer:     .space 1024
```

## Error Messages

### Lexical Errors
- `Invalid character: '?'`
- `Unterminated string literal`
- `Invalid number format`

### Syntax Errors
- `Expected register name`
- `Invalid instruction format`
- `Missing operand`
- `Unexpected token`

### Semantic Errors
- `Undefined label: 'missing_label'`
- `Invalid immediate value range`
- `Register not allowed in this context`

## Tips and Best Practices

### Performance
1. Use load/store pairs when possible
2. Align data structures to cache boundaries
3. Minimize register pressure in hot loops
4. Use fused instructions (madd, msub)

### Code Style
1. Use consistent indentation
2. Comment complex operations
3. Use meaningful label names
4. Group related functions

### Debugging
1. Use verbose mode (-v) for detailed output
2. Check assembler warnings
3. Verify object file with objdump
4. Test with simple programs first

## Troubleshooting

### Build Issues
```bash
# Clean and rebuild
make clean
make

# Check system requirements
uname -m        # Should show arm64
uname -s        # Should show Darwin
```

### Assembly Issues
```bash
# Use verbose mode
./assembler -v input.s

# Check syntax carefully
# Verify register names
# Check immediate value ranges
```

### Runtime Issues
```bash
# Check object file
file output.o
objdump -h output.o

# Verify linking
ld output.o -o program
```

## Advanced Features

### Optimization Hints
```assembly
# Cache prefetch
prfm    pldl1keep, [x0]

# Memory barriers
dmb     sy              # Data memory barrier
dsb     sy              # Data synchronization barrier
isb                     # Instruction synchronization barrier
```

### System Programming
```assembly
# System register access
mrs     x0, MIDR_EL1    # Read system register
msr     SCTLR_EL1, x0   # Write system register

# Exception handling
svc     #0              # Supervisor call
brk     #0              # Breakpoint
```

### Position Independent Code
```assembly
# Use ADRP/ADD for addresses
adrp    x0, symbol@PAGE
add     x0, x0, symbol@PAGEOFF

# Avoid absolute addresses
# Use relative branches
```

## Appendix

### ARM64 Instruction Quick Reference

| Category | Instructions |
|----------|-------------|
| Arithmetic | add, sub, mul, div, madd, msub |
| Logical | and, orr, eor, bic, lsl, lsr, asr |
| Memory | ldr, str, ldp, stp, ldrb, strb |
| Branch | b, bl, br, blr, ret, cbz, cbnz |
| Compare | cmp, cmn, tst |
| Conditional | csel, cset, cinc, cneg |

### System Call Numbers (macOS)
- 1: exit
- 3: read  
- 4: write
- 5: open
- 6: close

### Register Usage Convention
- x0-x7: Argument/result registers
- x8: Indirect result register
- x9-x15: Temporary registers
- x16-x17: Intra-procedure-call registers
- x18: Platform register
- x19-x28: Callee-saved registers
- x29: Frame pointer
- x30: Link register

---

For more detailed technical information, see TECHNICAL_DOCS.md
