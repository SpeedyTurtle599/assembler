#!/bin/bash

# ARM64 Assembler Build Script
# Apple Silicon (M3 Max) Compatible Build System

set -e  # Exit on any error

echo "ARM64 Assembler Build System"
echo "============================"
echo "Building for Apple Silicon (M3 Max)..."
echo

# Check if we're on macOS ARM64
if [[ $(uname -s) != "Darwin" ]]; then
    echo "Error: This assembler is designed for macOS"
    exit 1
fi

if [[ $(uname -m) != "arm64" ]]; then
    echo "Error: This assembler requires ARM64 (Apple Silicon)"
    exit 1
fi

# Clean previous build
echo "Cleaning previous build..."
make clean 2>/dev/null || true

# Build the assembler
echo "Building ARM64 assembler..."
make

# Check if build succeeded
if [[ $? -eq 0 ]]; then
    echo
    echo "✅ Build successful!"
    echo "ARM64 assembler built: ./assembler"
    echo
    
    # Show file info
    echo "Binary information:"
    file ./assembler
    echo
    
    # Show size
    echo "Binary size:"
    ls -lh ./assembler
    echo
    
    # Test if it runs
    echo "Testing assembler..."
    if [[ -f "test_input.s" ]]; then
        echo "Assembling test input..."
        ./assembler test_input.s -o test_output.o
        
        if [[ $? -eq 0 ]]; then
            echo "✅ Test assembly successful!"
            echo "Output: test_output.o"
            
            if [[ -f "test_output.o" ]]; then
                echo "Output file information:"
                file test_output.o
                ls -lh test_output.o
                echo
                
                # Show hex dump of first few bytes
                echo "First 64 bytes of output (hex):"
                hexdump -C test_output.o | head -5
            fi
        else
            echo "❌ Test assembly failed"
        fi
    else
        echo "No test input found, skipping test"
    fi
    
else
    echo "❌ Build failed!"
    exit 1
fi

echo
echo "Build complete!"
echo
echo "Usage:"
echo "  ./assembler input.s [-o output.o]"
echo
echo "Example:"
echo "  ./assembler test_input.s -o program.o"
