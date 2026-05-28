section .data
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

    dep_msg db "Enter deposit amount: $"     ; Removed (1-9) limit!
    dep_len equ $ - dep_msg

    with_msg db "Enter withdrawal amount: $" ; Removed (1-9) limit!
    with_len equ $ - with_msg
    
    nofunds_msg db "Error: Insufficient funds!", 10
    nofunds_len equ $ - nofunds_msg

    nl db 10 

    balance dq 5          ; Starting balance (64-bit integer)

section .bss
    input_buf resb 32     ; Increased buffer size to handle massive numbers!
    saved_pin resb 5     
    char_buf resb 1      

section .text
    global _start

_start:
    ; 1. SETUP PHASE
    mov rax, 1           
    mov rdi, 1           
    lea rsi, [setup_msg] 
    mov rdx, setup_len   
    syscall

    mov rax, 0           
    mov rdi, 0           
    lea rsi, [saved_pin] 
    mov rdx, 5           
    syscall

    ; 2. AUTHENTICATION LOOP
    mov r12, 3           

.auth_loop:
    mov rax, 1           
    mov rdi, 1           
    lea rsi, [pin_msg]  
    mov rdx, pin_len    
    syscall

    mov rax, 0           
    mov rdi, 0           
    lea rsi, [input_buf]
    mov rdx, 5           
    syscall

    mov eax, dword [input_buf]    
    cmp eax, dword [saved_pin]    
    je .menu_loop                 

    dec r12              
    jz .denied           

    mov rax, 1
    mov rdi, 1
    lea rsi, [try_again]
    mov rdx, try_len
    syscall
    
    jmp .auth_loop       

.menu_loop:
    ; 3. MAIN MENU LOOP
    mov rax, 1
    mov rdi, 1
    lea rsi, [menu_msg]
    mov rdx, menu_len
    syscall

    mov rax, 0
    mov rdi, 0
    lea rsi, [input_buf]
    mov rdx, 32          ; Must read more bytes here to clear enter keys!
    syscall

    mov al, byte [input_buf]
    cmp al, '1'
    je .show_bal
    cmp al, '2'
    je .deposit
    cmp al, '3'
    je .withdraw
    cmp al, '4'
    je .exit
    
    jmp .menu_loop       

.show_bal:
    mov rax, 1
    mov rdi, 1
    lea rsi, [bal_msg]
    mov rdx, bal_len
    syscall

    mov rax, qword [balance]  
    call print_number         

    mov rax, 1
    mov rdi, 1
    lea rsi, [nl]
    mov rdx, 1
    syscall
    
    jmp .menu_loop       

.deposit:
    mov rax, 1
    mov rdi, 1
    lea rsi, [dep_msg]
    mov rdx, dep_len
    syscall

    mov rax, 0
    mov rdi, 0
    lea rsi, [input_buf]
    mov rdx, 32         ; Read up to 32 bytes (huge deposits!)
    syscall

    ; --- NEW: CALL string_to_int ---
    lea rsi, [input_buf]      ; Point RSI to what the user just typed
    call string_to_int        ; Parse it! RAX will return with the huge integer
    
    add qword [balance], rax  ; Add it to balance!
    jmp .show_bal       

.withdraw:
    mov rax, 1
    mov rdi, 1
    lea rsi, [with_msg]
    mov rdx, with_len
    syscall

    mov rax, 0
    mov rdi, 0
    lea rsi, [input_buf]
    mov rdx, 32          
    syscall

    ; --- NEW: CALL string_to_int ---
    lea rsi, [input_buf]
    call string_to_int        ; Parse it! RAX returns with the withdrawal amount

    cmp qword [balance], rax  ; Overdraft protection
    jl .insufficient          

    sub qword [balance], rax  
    jmp .show_bal       

.insufficient:
    mov rax, 1
    mov rdi, 1
    lea rsi, [nofunds_msg]
    mov rdx, nofunds_len
    syscall
    jmp .menu_loop      

.denied:
    mov rax, 1
    mov rdi, 1
    lea rsi, [auth_fail]
    mov rdx, fail_len
    syscall

.exit:
    mov rax, 60          
    xor rdi, rdi         
    syscall

; ----------------------------------------------------
; SUBROUTINE: string_to_int (atoi)
; Expects: RSI points to the input string
; Returns: RAX contains the parsed integer
; ----------------------------------------------------
string_to_int:
    xor rax, rax        ; Clear Accumulator to 0
    xor rcx, rcx        ; Clear digit storage
    mov r8, 10          ; We will multiply by 10

.parse_loop:
    mov cl, byte [rsi]  ; Grab a character
    cmp cl, 10          ; Is it the newline (Enter key)?
    je .done            ; If yes, we are done!
    
    cmp cl, '0'         ; Ignore garbage characters
    jl .done
    cmp cl, '9'
    jg .done

    sub cl, '0'         ; Convert ASCII ('5') to integer (5)
    mul r8              ; Multiply Accumulator by 10
    add rax, rcx        ; Add the new digit
    inc rsi             ; Move pointer to the next character
    jmp .parse_loop

.done:
    ret

; ----------------------------------------------------
; SUBROUTINE: print_number (itoa)
; Expects: RAX contains the integer to print
; ----------------------------------------------------
print_number:
    mov r8, 10          
    xor rcx, rcx        

.divide_loop:
    xor rdx, rdx        
    div r8              
    push rdx            
    inc rcx             
    test rax, rax       
    jnz .divide_loop    

.print_loop:
    pop rax             
    add al, '0'         
    mov byte [char_buf], al 

    push rcx            
    mov rax, 1          
    mov rdi, 1          
    lea rsi, [char_buf] 
    mov rdx, 1          
    syscall
    pop rcx             

    dec rcx             
    jnz .print_loop     
    ret

