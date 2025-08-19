# ARM64 Assembler Makefile for Apple Silicon

AS = as
LD = cc
ARCH = -arch arm64
TARGET = assembler

SOURCES = main.s lexer.s parser.s encoder.s output.s utils.s syscalls.s
OBJECTS = $(SOURCES:.s=.o)

# Apple Silicon specific flags
ASFLAGS = $(ARCH) -mmacosx-version-min=11.0
LDFLAGS = $(ARCH) -mmacosx-version-min=11.0

all: $(TARGET)

$(TARGET): $(OBJECTS)
	$(LD) $(LDFLAGS) -o $@ $^

%.o: %.s
	$(AS) $(ASFLAGS) -o $@ $<

clean:
	rm -f $(OBJECTS) $(TARGET)

debug: ASFLAGS += -g
debug: $(TARGET)

.PHONY: all clean debug

# Individual dependencies
main.o: main.s
lexer.o: lexer.s
parser.o: parser.s
encoder.o: encoder.s
output.o: output.s
utils.o: utils.s
syscalls.o: syscalls.s
