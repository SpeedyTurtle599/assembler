cmake_minimum_required(VERSION 3.20)
project(assembler ASM)

# Enable assembly language
enable_language(ASM)

# Set the assembler for Apple Silicon
set(CMAKE_ASM_COMPILER "as")
set(CMAKE_ASM_FLAGS "-arch arm64 -mmacosx-version-min=11.0")

# Find all assembly source files in src directory
file(GLOB_RECURSE ASM_SOURCES "src/*.s" "src/*.S")

# Create the assembler executable
add_executable(assembler ${ASM_SOURCES})

# Set target properties - use C linker instead of ASM
set_target_properties(assembler PROPERTIES
    LINKER_LANGUAGE C
)

# Set linker flags for Apple Silicon
target_link_options(assembler PRIVATE -arch arm64 -mmacosx-version-min=11.0)