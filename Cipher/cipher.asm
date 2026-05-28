section .data
    ; --- The Menu & UI Prompts ---
    menu_msg db "SELECT MODE (1 = ENCRYPT, 2 = DECRYPT): "
    menu_len equ $ - menu_msg

    prompt db "ENTER TEXT TO ENCRYPT: "
    prompt_len equ $ - prompt
    
    result_msg db "OUTPUT: "
    result_len equ $ - result_msg
    
    ; --- Your Unique Encryption Key ---
    secret_shift equ 5       

section .bss
    mode resb 2              ; Reserve 2 bytes for the menu choice ('1' or '2' + Enter key)
    user_text resb 256       ; Reserve 256 bytes for the target text

section .text
    global _start

_start:
    ; 1. Print the Menu Prompt
    mov rax, 1               ; sys_write
    mov rdi, 1               ; screen
    mov rsi, menu_msg
    mov rdx, menu_len
    syscall

    ; 2. Grab the Mode Choice ('1' or '2')
    mov rax, 0               ; sys_read
    mov rdi, 0               ; keyboard
    mov rsi, mode
    mov rdx, 2               ; Read 2 bytes (the number + the Enter key)
    syscall

    ; Save the mode choice into the R15B register (8-bit portion of R15)
    mov r15b, byte [mode]    

    ; 3. Print the Text Prompt
    mov rax, 1
    mov rdi, 1
    mov rsi, prompt
    mov rdx, prompt_len
    syscall

    ; 4. Grab the Target Text
    mov rax, 0
    mov rdi, 0
    mov rsi, user_text
    mov rdx, 256
    syscall
    
    ; Save the exact length of the typed text into R12
    mov r12, rax              

    ; 5. Setup the pointer
    mov rbx, user_text       ; Point RBX at the start of the text

process_text:
    mov cl, byte [rbx]       ; Grab ONE byte

    ; -- Stop Conditions --
    cmp cl, 10               ; Newline (Enter key)
    je done_processing
    cmp cl, 0                ; Null terminator
    je done_processing
    
    ; ====== PRINTABLE ASCII BOUNDS CHECK ======
    ; Printable characters range from 32 (Space) to 126 (Tilde ~)
    cmp cl, 32
    jl store_byte            ; If < 32 (control characters), skip math
    cmp cl, 126
    jg store_byte            ; If > 126 (extended characters), skip math

    ; ====== ROUTE BASED ON MODE ======
    cmp r15b, '2'            ; Did the user type '2'?
    je do_decrypt            ; If yes, jump to decryption math
                             ; Otherwise, fall through to encryption

do_encrypt:
    add cl, secret_shift     ; Shift forward
    cmp cl, 126              ; Did it go past the last printable character (~)?
    jle store_byte           ; If not, skip wrap-around
    sub cl, 95               ; Subtract 95 (total printable chars) to wrap around
    jmp store_byte

do_decrypt:
    sub cl, secret_shift     ; Shift backward
    cmp cl, 32               ; Did it drop below the first printable character (Space)?
    jge store_byte           ; If not, skip wrap-around
    add cl, 95               ; Add 95 to wrap back up to the top

store_byte:
    mov byte [rbx], cl       ; Overwrite the memory with modified byte
    inc rbx                  ; Move pointer to next character
    jmp process_text         ; Loop again

done_processing:
    ; 6. Print the result label
    mov rax, 1               
    mov rdi, 1               
    mov rsi, result_msg      
    mov rdx, result_len      
    syscall

    ; 7. Print the final modified text
    mov rax, 1               
    mov rdi, 1               
    mov rsi, user_text       
    mov rdx, r12             ; Use R12 (exact length)
    syscall

    ; 8. Exit cleanly
    mov rax, 60              ; sys_exit
    mov rdi, 0               
    syscall