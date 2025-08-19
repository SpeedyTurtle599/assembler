# ARM64 Assembler for Apple Silicon

A high-performance ARM64 assembler written entirely in ARM64 assembly language, optimized for Apple Silicon processors. Designed to assemble programs from the Hello Silicon project.

## Features

- Native ARM64 assembly implementation
- Apple Silicon optimizations (M3 Max compatible)
- Support for ARM64 instruction set
- Optimized prologues and epilogues
- Uses fused and integrated ARM64 instructions
- Memory-mapped I/O for performance

## Architecture

- `main.s` - Main assembler entry point and coordinator
- `lexer.s` - Tokenization and lexical analysis
- `parser.s` - Instruction parsing and validation
- `encoder.s` - Machine code generation
- `output.s` - Object file generation
- `utils.s` - Utility functions and string operations
- `syscalls.s` - System call wrappers

## Building

```bash
make
```

## Usage

```bash
./assembler input.s -o output.o
```

## Apple Silicon Optimizations

- Uses ARM64 advanced SIMD instructions
- Leverages fused multiply-add operations
- Optimized for M3 Max cache hierarchy
- Branch prediction friendly code structure
