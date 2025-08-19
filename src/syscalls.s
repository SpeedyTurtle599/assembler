// ARM64 Assembler - System Call Interface
// Apple Silicon (M3 Max) Compatible System Call Wrappers
// Optimized with ARM64 ABI and macOS system call conventions

.text
.global _sys_exit
.global _sys_open
.global _sys_close
.global _sys_read
.global _sys_write
.global _sys_lseek
.global _sys_mmap
.global _sys_munmap
.align 4

// macOS system call numbers for ARM64
.equ SYS_EXIT,      1
.equ SYS_READ,      3
.equ SYS_WRITE,     4
.equ SYS_OPEN,      5
.equ SYS_CLOSE,     6
.equ SYS_LSEEK,     199
.equ SYS_MMAP,      197
.equ SYS_MUNMAP,    73

// File operation constants
.equ O_RDONLY,      0x0000
.equ O_WRONLY,      0x0001
.equ O_RDWR,        0x0002
.equ O_CREAT,       0x0200
.equ O_TRUNC,       0x0400
.equ O_APPEND,      0x0008

// Memory mapping constants
.equ PROT_NONE,     0x00
.equ PROT_READ,     0x01
.equ PROT_WRITE,    0x02
.equ PROT_EXEC,     0x04
.equ MAP_SHARED,    0x0001
.equ MAP_PRIVATE,   0x0002
.equ MAP_ANONYMOUS, 0x1000

// Standard file descriptors
.equ STDIN_FILENO,  0
.equ STDOUT_FILENO, 1
.equ STDERR_FILENO, 2

.text

// ============================================================================
// SYSTEM EXIT
// Terminate process with exit code
// Uses ARM64 optimized system call convention for macOS
// ============================================================================
_sys_exit:
// x0 = exit code
// macOS ARM64 system call convention:
// - System call number in x16
// - Arguments in x0-x5
// - Call svc #0x80 for macOS system calls
    
    mov     x16, #SYS_EXIT             // System call number
    svc     #0x80                      // Invoke system call
// Function never returns

// ============================================================================
// FILE OPEN
// Open file with specified flags and permissions
// Returns file descriptor or negative error code
// ============================================================================
_sys_open:
// x0 = filename (char *)
// x1 = flags (int)
// x2 = mode (int) - optional for some flags
    
// Function prologue - minimal for system call wrapper
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    mov     x16, #SYS_OPEN             // System call number
    svc     #0x80                      // Invoke system call
    
// Check for error (negative return value)
    tbnz    x0, #63, _open_error       // Check sign bit
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret
    
_open_error:
// Handle error case (could expand error handling here)
// For now, just return the error code
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// FILE CLOSE
// Close file descriptor
// Returns 0 on success, negative error code on failure
// ============================================================================
_sys_close:
// x0 = file descriptor
    
    mov     x16, #SYS_CLOSE            // System call number
    svc     #0x80                      // Invoke system call
    ret

// ============================================================================
// FILE READ
// Read data from file descriptor
// Returns number of bytes read, or negative error code
// ============================================================================
_sys_read:
// x0 = file descriptor
// x1 = buffer pointer
// x2 = count (number of bytes to read)
    
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    mov     x16, #SYS_READ             // System call number
    svc     #0x80                      // Invoke system call
    
// Check for error
    tbnz    x0, #63, _read_error
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret
    
_read_error:
// Handle read error
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// FILE WRITE
// Write data to file descriptor
// Returns number of bytes written, or negative error code
// ============================================================================
_sys_write:
// x0 = file descriptor
// x1 = buffer pointer
// x2 = count (number of bytes to write)
    
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    mov     x16, #SYS_WRITE            // System call number
    svc     #0x80                      // Invoke system call
    
// Check for error
    tbnz    x0, #63, _write_error
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret
    
_write_error:
// Handle write error
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// FILE SEEK
// Seek to position in file
// Returns new file position, or negative error code
// ============================================================================
_sys_lseek:
// x0 = file descriptor
// x1 = offset
// x2 = whence (SEEK_SET=0, SEEK_CUR=1, SEEK_END=2)
    
    mov     x16, #SYS_LSEEK            // System call number
    svc     #0x80                      // Invoke system call
    ret

// ============================================================================
// MEMORY MAPPING
// Map memory region with specified protection and flags
// Uses ARM64 optimized memory management for large buffers
// ============================================================================
_sys_mmap:
// x0 = addr (hint address, usually NULL)
// x1 = length
// x2 = prot (protection flags)
// x3 = flags (mapping flags)
// x4 = fd (file descriptor, -1 for anonymous)
// x5 = offset (file offset)
    
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
    mov     x16, #SYS_MMAP             // System call number
    svc     #0x80                      // Invoke system call
    
// Check for error (MAP_FAILED = (void *)-1)
    cmn     x0, #1
    b.eq    _mmap_error
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret
    
_mmap_error:
// Handle mmap error
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// MEMORY UNMAPPING
// Unmap previously mapped memory region
// ============================================================================
_sys_munmap:
// x0 = addr (address to unmap)
// x1 = length (size to unmap)
    
    mov     x16, #SYS_MUNMAP           // System call number
    svc     #0x80                      // Invoke system call
    ret

// ============================================================================
// CONVENIENCE FUNCTIONS
// Higher-level file and memory operations using system calls
// ============================================================================

// ============================================================================
// OPEN FILE FOR READING
// Open file in read-only mode
// ============================================================================
_sys_open_read:
// x0 = filename
    mov     x1, #O_RDONLY              // Read-only flags
    mov     x2, #0                     // No mode needed for read-only
    b       _sys_open

// ============================================================================
// OPEN FILE FOR WRITING
// Open file for writing, create if doesn't exist, truncate if exists
// ============================================================================
_sys_open_write:
// x0 = filename
    mov     x1, #(O_WRONLY | O_CREAT | O_TRUNC)  // Write flags
    mov     x2, #0644                  // File permissions (rw-r--r--)
    b       _sys_open

// ============================================================================
// CREATE NEW FILE
// Create new file with specified permissions
// ============================================================================
_sys_create_file:
// x0 = filename
// x1 = permissions
    mov     x2, x1                     // Move permissions to x2
    mov     x1, #(O_WRONLY | O_CREAT | O_TRUNC)
    b       _sys_open

// ============================================================================
// ALLOCATE MEMORY
// Allocate anonymous memory region
// Uses mmap for large allocations (more efficient than sbrk for big blocks)
// ============================================================================
_sys_alloc_memory:
// x0 = size
// Function prologue
    stp     x29, x30, [sp, #-32]!
    stp     x19, x20, [sp, #16]
    mov     x29, sp
    
    mov     x19, x0                    // Save size
    
// Use mmap for allocation
    mov     x0, #0                     // Let kernel choose address
    mov     x1, x19                    // Size
    mov     x2, #(PROT_READ | PROT_WRITE)  // Read/write protection
    mov     x3, #(MAP_PRIVATE | MAP_ANONYMOUS)  // Private anonymous mapping
    mov     x4, #-1                    // No file descriptor
    mov     x5, #0                     // No offset
    
    bl      _sys_mmap
    mov     x20, x0                    // Save result
    
// Check for allocation failure
    cmn     x20, #1
    b.eq    _alloc_memory_error
    
    mov     x0, x20                    // Return allocated address
    b       _alloc_memory_exit
    
_alloc_memory_error:
    mov     x0, #0                     // Return NULL on error
    
_alloc_memory_exit:
// Function epilogue
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #32
    ret

// ============================================================================
// FREE MEMORY
// Free previously allocated memory region
// ============================================================================
_sys_free_memory:
// x0 = address
// x1 = size
    b       _sys_munmap                // Direct call to munmap

// ============================================================================
// READ ENTIRE FILE
// Read complete file into allocated buffer
// Uses ARM64 optimized file I/O
// ============================================================================
_sys_read_file:
// x0 = filename
// Returns: x0 = buffer pointer (or NULL), x1 = file size
    
// Function prologue
    stp     x29, x30, [sp, #-64]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    stp     x23, x24, [sp, #48]
    mov     x29, sp
    
    mov     x19, x0                    // Save filename
    
// Open file for reading
    bl      _sys_open_read
    mov     x20, x0                    // Save file descriptor
    cmp     x20, #0
    b.lt    _read_file_error
    
// Get file size using lseek
    mov     x0, x20                    // File descriptor
    mov     x1, #0                     // Offset 0
    mov     x2, #2                     // SEEK_END
    bl      _sys_lseek
    mov     x21, x0                    // Save file size
    cmp     x21, #0
    b.lt    _read_file_close_error
    
// Seek back to beginning
    mov     x0, x20                    // File descriptor
    mov     x1, #0                     // Offset 0
    mov     x2, #0                     // SEEK_SET
    bl      _sys_lseek
    cmp     x0, #0
    b.lt    _read_file_close_error
    
// Allocate buffer for file content
    add     x0, x21, #1                // File size + 1 for null terminator
    bl      _sys_alloc_memory
    mov     x22, x0                    // Save buffer pointer
    cbz     x22, _read_file_close_error
    
// Read file content
    mov     x0, x20                    // File descriptor
    mov     x1, x22                    // Buffer
    mov     x2, x21                    // File size
    bl      _sys_read
    cmp     x0, x21                    // Check if read full file
    b.ne    _read_file_free_error
    
// Null-terminate the buffer
    strb    wzr, [x22, x21]
    
// Close file
    mov     x0, x20
    bl      _sys_close
    
// Return buffer and size
    mov     x0, x22                    // Buffer pointer
    mov     x1, x21                    // File size
    b       _read_file_exit
    
_read_file_free_error:
// Free allocated buffer on error
    mov     x0, x22                    // Buffer
    add     x1, x21, #1                // Size
    bl      _sys_free_memory
    
_read_file_close_error:
// Close file on error
    mov     x0, x20
    bl      _sys_close
    
_read_file_error:
    mov     x0, #0                     // Return NULL
    mov     x1, #0                     // Size 0
    
_read_file_exit:
// Function epilogue
    ldp     x23, x24, [sp, #48]
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #64
    ret

// ============================================================================
// WRITE BUFFER TO FILE
// Write buffer content to file
// ============================================================================
_sys_write_file:
// x0 = filename
// x1 = buffer
// x2 = size
    
// Function prologue
    stp     x29, x30, [sp, #-48]!
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    mov     x29, sp
    
    mov     x19, x0                    // Save filename
    mov     x20, x1                    // Save buffer
    mov     x21, x2                    // Save size
    
// Open file for writing
    bl      _sys_open_write
    mov     x22, x0                    // Save file descriptor
    cmp     x22, #0
    b.lt    _write_file_error
    
// Write buffer to file
    mov     x0, x22                    // File descriptor
    mov     x1, x20                    // Buffer
    mov     x2, x21                    // Size
    bl      _sys_write
    cmp     x0, x21                    // Check if wrote full buffer
    b.ne    _write_file_close_error
    
// Close file
    mov     x0, x22
    bl      _sys_close
    
    mov     x0, #0                     // Success
    b       _write_file_exit
    
_write_file_close_error:
// Close file on error
    mov     x0, x22
    bl      _sys_close
    
_write_file_error:
    mov     x0, #-1                    // Error
    
_write_file_exit:
// Function epilogue
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp], #48
    ret

// ============================================================================
// ERROR HANDLING UTILITIES
// Convert system call errors to readable messages
// ============================================================================

// Get error message for errno
_sys_get_error_message:
// x0 = error number (negative)
// Returns pointer to error string
    
// Simple error message mapping
// In a full implementation, this would map errno values to strings
    neg     x0, x0                     // Make positive
    
    cmp     x0, #2                     // ENOENT
    b.eq    _error_no_such_file
    cmp     x0, #13                    // EACCES
    b.eq    _error_permission_denied
    cmp     x0, #28                    // ENOSPC
    b.eq    _error_no_space
    
// Default error message
    adrp    x0, .L_error_unknown@PAGE
    add     x0, x0, .L_error_unknown@PAGEOFF
    ret
    
_error_no_such_file:
    adrp    x0, .L_error_noent@PAGE
    add     x0, x0, .L_error_noent@PAGEOFF
    ret
    
_error_permission_denied:
    adrp    x0, .L_error_access@PAGE
    add     x0, x0, .L_error_access@PAGEOFF
    ret
    
_error_no_space:
    adrp    x0, .L_error_nospace@PAGE
    add     x0, x0, .L_error_nospace@PAGEOFF
    ret

// ============================================================================
// SIGNAL HANDLING (Placeholder)
// System signal handling for graceful shutdown
// ============================================================================
_sys_setup_signals:
// Function prologue
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    
// Placeholder for signal setup
// Would set up handlers for SIGINT, SIGTERM, etc.
    
// Function epilogue
    ldp     x29, x30, [sp], #16
    ret

// ============================================================================
// DATA SECTION
// Error messages and constants
// ============================================================================
.data
.align 8
.L_error_unknown:   .asciz "Unknown error"
.L_error_noent:     .asciz "No such file or directory"
.L_error_access:    .asciz "Permission denied"
.L_error_nospace:   .asciz "No space left on device"

// End of syscalls.s
