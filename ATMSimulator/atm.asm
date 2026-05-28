section .data
    ; --- Prompts & Messages ---
    setup_msg db "Set your new 4-digit PIN: "
    setup_len equ $ - setup_msg

    pin_msg db "Enter 4-digit PIN: "
    pin_len equ $ - pin_msg
    
    try_again db "Incorrect PIN. Try again.", 10
    try_len equ $ - try_again

    auth_fail db "Access Denied. Account locked.", 10
    fail_len equ $ - auth_fail

    menu_msg db "1:Bal 2:Deposit 3:Withdraw 4:Exit > "
    menu_len equ $ - menu_msg

    bal_msg db "Current Balance: $"
    bal_len equ $ - bal_msg

    dep_msg db "Enter deposit amount (1-9): $"
    dep_len equ $ - dep_msg

    with_msg db "Enter withdrawal amount (1-9): $"
    with_len equ $ - with_msg
    
    nofunds_msg db "Error: Insufficient funds!", 10
    nofunds_len equ $ - nofunds_msg

    nl db 10 ; Newline character

    ; --- Application State ---
    balance db '5'  ; Starting balance of $5

section .bss
    input_buf resb 16 
    saved_pin resb 5     ; Buffer to store the user's custom PIN

section .text
    global _start

_start:
    ; -----------------------------------------
    ; 1. SETUP PHASE: Let the user set the PIN
    ; -----------------------------------------
    mov rax, 1           ; sys_write
    mov rdi, 1           ; stdout
    lea rsi, [setup_msg] 
    mov rdx, setup_len   
    syscall

    mov rax, 0           ; sys_read
    mov rdi, 0           ; stdin
    lea rsi, [saved_pin] ; Store input in saved_pin
    mov rdx, 5           ; 4 digits + newline
    syscall

    ; -----------------------------------------
    ; 2. INITIALIZE PIN ATTEMPTS
    ; -----------------------------------------
    mov r12, 3           ; Set our attempt counter to 3

.auth_loop:
    ; PROMPT FOR PIN
    mov rax, 1           ; sys_write
    mov rdi, 1           ; stdout
    lea rsi, [pin_msg]  
    mov rdx, pin_len    
    syscall

    ; READ PIN FROM USER
    mov rax, 0           ; sys_read
    mov rdi, 0           ; stdin
    lea rsi, [input_buf]
    mov rdx, 5           ; 4 digits + newline
    syscall

    ; VERIFY PIN
    mov eax, dword [input_buf]    ; Load entered PIN
    cmp eax, dword [saved_pin]    ; Compare against saved PIN
    je .menu_loop                 ; If Correct, jump to menu

    ; INCORRECT PIN LOGIC
    dec r12              ; Subtract 1 from attempt counter
    jz .denied           ; If 0 attempts left, jump to denied

    ; Print "Try Again"
    mov rax, 1
    mov rdi, 1
    lea rsi, [try_again]
    mov rdx, try_len
    syscall
    
    jmp .auth_loop       ; Ask for PIN again

.menu_loop:
    ; PRINT MAIN MENU
    mov rax, 1
    mov rdi, 1
    lea rsi, [menu_msg]
    mov rdx, menu_len
    syscall

    ; READ MENU CHOICE
    mov rax, 0
    mov rdi, 0
    lea rsi, [input_buf]
    mov rdx, 2           ; 1 character + newline
    syscall

    ; PROCESS CHOICE
    mov al, byte [input_buf]
    cmp al, '1'
    je .show_bal
    cmp al, '2'
    je .deposit
    cmp al, '3'
    je .withdraw
    cmp al, '4'
    je .exit
    
    jmp .menu_loop       ; Invalid choice, reprint menu

.show_bal:
    ; Print "Current Balance: $"
    mov rax, 1
    mov rdi, 1
    lea rsi, [bal_msg]
    mov rdx, bal_len
    syscall

    ; Print the actual balance character
    mov rax, 1
    mov rdi, 1
    lea rsi, [balance]
    mov rdx, 1
    syscall

    ; Print a newline 
    mov rax, 1
    mov rdi, 1
    lea rsi, [nl]
    mov rdx, 1
    syscall
    
    jmp .menu_loop       

.deposit:
    ; Print Deposit Prompt
    mov rax, 1
    mov rdi, 1
    lea rsi, [dep_msg]
    mov rdx, dep_len
    syscall

    ; Read Deposit Amount
    mov rax, 0
    mov rdi, 0
    lea rsi, [input_buf]
    mov rdx, 2          
    syscall

    ; Perform ASCII Math
    mov al, byte [balance]
    add al, byte [input_buf]
    sub al, '0'         

    ; Cap at $9
    cmp al, '9'
    jle .save_dep       
    mov al, '9'         

.save_dep:
    mov byte [balance], al
    jmp .show_bal       

.withdraw:
    ; Print Withdraw Prompt
    mov rax, 1
    mov rdi, 1
    lea rsi, [with_msg]
    mov rdx, with_len
    syscall

    ; Read Withdraw Amount
    mov rax, 0
    mov rdi, 0
    lea rsi, [input_buf]
    mov rdx, 2          
    syscall

    ; Perform ASCII Math
    mov al, byte [balance]
    sub al, byte [input_buf]
    add al, '0'         

    ; Overdraft Protection
    cmp al, '0'
    jl .insufficient    

    ; Save and Show
    mov byte [balance], al
    jmp .show_bal       

.insufficient:
    ; Print "Insufficient Funds"
    mov rax, 1
    mov rdi, 1
    lea rsi, [nofunds_msg]
    mov rdx, nofunds_len
    syscall
    jmp .menu_loop      

.denied:
    ; Print "Access Denied." 
    mov rax, 1
    mov rdi, 1
    lea rsi, [auth_fail]
    mov rdx, fail_len
    syscall
    ; Fall through to exit

.exit:
    ; Cleanly terminate the program
    mov rax, 60          ; sys_exit
    xor rdi, rdi         ; return code 0
    syscall
