start:
    ; Get number of parameters
    mov ax, 4c00h
    int 21h
    cmp al, 1
    jne end


    ; Save original INT 21h vector
    xor ax, ax
    mov es, ax
    mov bx, 4*21h
    mov di, word [es:bx]
    mov si, word [es:bx+2]

    ; Hook INT 21h
    cli
    lea dx, int21h_handler
    mov [es:bx], dx
    mov [es:bx+2], cs
    sti

    ; Open the log file
    mov ah, 3ch
    mov al, 0
    mov dx, offset log_file_name
    int 21h


    ; Make the program TSR
    mov ah, 31h
    mov al, 0
    mov dx, end_of_program
    sub dx, start
    add dx, 15 ; round up to paragraph
    shr dx, 4 ; paragraph count
    int 21h

int21h_handler:
    pushf
    ; Save registers
    pusha

    call log_registers

    ; Call the original INT 21h
    mov ax, 21h
    push cs
    pop ds
    call far [si:di]

    ; Display registers after calling the original INT 21h
    call log_registers

    ; Restore registers and return
    popa
    popf
    iret

convert_nibble_to_hex:
    ; Convert a nibble in al to ASCII. The result is stored in
    ; the buffer pointed to by dx. The buffer must be at least
    ; 2 bytes long.
    cmp al, 10
    jb convert_nibble_to_hex_1
    add al, 'A' - 10
convert_nibble_to_hex_1:
    add al, '0'
    mov [dx], al
    ret


convert_byte_to_hex:
    ; Convert a byte in al to ASCII. The result is stored in the
    ; buffer pointed to by dx. The buffer must be at least
    ; 3 bytes long.
    mov ah, al
    shr ah, 4
    call convert_nibble_to_hex
    inc dx
    and al, 0fh
    call convert_nibble_to_hex
    ret

log_registers:
    pusha
    push dx
    lea dx, buffer
    call convert_byte_to_hex
    mov [dx], ' '
    inc dx
    pop ax
    mov ax, bx
    call convert_byte_to_hex
    mov [dx], ' '
    inc dx
    mov ax, cx
    call convert_byte_to_hex
    mov [dx], ' '
    inc dx
    pop ax ; This is the original value of dx which we pushed twice
           ; We need to pop it twice because we need to use it
           ; to display the register
    call convert_byte_to_hex
    mov [dx], ' '
    inc dx
    ; End of string
    mov [dx], 0dh
    inc dx
    mov [dx], 0ah
    inc dx
    mov [dx], '$'
    inc dx
    mov [dx], 0
    mov ah, 40h
    mov bx, ax
    mov cx, 0
    mov dx, offset buffer
    int 21h
    popa
    ret

end:
    ; Display a message and terminate the program
    mov ah, 09h
    mov dx, offset msg
    int 21h


SECTION .data

no_param db "Please specify a log file name", 0dh, 0ah, "$"
bad_file db "Cannot open log file", 0dh, 0ah, "$"
msg db "Press any key to exit", 0dh, 0ah, "$"
buffer d 256 dup (0)
end_of_program:
