section .data
    hello db 'Hello, World!', 10  ; The text to print, plus a newline character (10)
    hello_len equ $ - hello       ; Automatically calculate the length of the string

section .text
    global _start                 ; Tell the linker where the program begins

_start:
    ; ------------------------------------
    ; 1. Print the text to the screen
    ; ------------------------------------
    mov rax, 1                    ; Load sys_write syscall number (1) into RAX
    mov rdi, 1                    ; Load File Descriptor 1 (Standard Output) into RDI
    mov rsi, hello                ; Load the pointer to our text into RSI
    mov rdx, hello_len            ; Load the length of our text into RDX
    syscall                       ; Trigger the OS to execute the write

    ; ------------------------------------
    ; 2. Exit the program cleanly
    ; ------------------------------------
    mov rax, 60                   ; Load sys_exit syscall number (60) into RAX
    mov rdi, 0                    ; Load the exit code (0 means success) into RDI
    syscall                       ; Trigger the OS to terminate the program
