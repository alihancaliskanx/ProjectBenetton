; x86_64 Linux NASM fighter - Hardware RDRAND full-map roamer (pure syscalls)
default rel

section .data
    ; Fixed 4-byte stride strings for 8 directions
    dir_table:
        db "N", 10, 0, 0
        db "E", 10, 0, 0
        db "S", 10, 0, 0
        db "W", 10, 0, 0
        db "NE", 10, 0
        db "SE", 10, 0
        db "SW", 10, 0
        db "NW", 10, 0
    dir_lens db 2, 2, 2, 2, 3, 3, 3, 3

section .bss
    line_buf  resb 256
    neighbors resb 8

section .text
    global _start

_start:
    call .gen_rand
    and rax, 7
    mov r12, rax                ; initial random heading (0..7)

.next_line:
    xor rbx, rbx

.read_byte:
    mov rax, 0                  ; sys_read
    mov rdi, 0                  ; stdin
    lea rsi, [line_buf + rbx]
    mov rdx, 1
    syscall

    cmp rax, 0
    jle .exit_ok

    movzx ecx, byte [line_buf + rbx]
    cmp cl, 10                  ; '\n'
    je .parse_line

    inc rbx
    cmp rbx, 254
    jl .read_byte

.parse_line:
    mov byte [line_buf + rbx], 0
    lea rsi, [line_buf]
    xor r8, r8                  ; token index

    mov dword [neighbors], 0x33333333
    mov dword [neighbors + 4], 0x33333333

.scan_tokens:
    movzx eax, byte [rsi]
    test al, al
    jz .decide
    cmp al, ' '
    jne .at_token
    inc rsi
    jmp .scan_tokens

.at_token:
    cmp r8, 6
    je .tok0
    cmp r8, 7
    je .tok1
    cmp r8, 8
    je .tok2
    cmp r8, 9
    je .tok3
    cmp r8, 12
    je .tok4
    cmp r8, 13
    je .tok5
    cmp r8, 14
    je .tok6
    cmp r8, 15
    je .tok7
    jmp .skip_token

.tok0: mov [neighbors + 0], al
       jmp .skip_token
.tok1: mov [neighbors + 1], al
       jmp .skip_token
.tok2: mov [neighbors + 2], al
       jmp .skip_token
.tok3: mov [neighbors + 3], al
       jmp .skip_token
.tok4: mov [neighbors + 4], al
       jmp .skip_token
.tok5: mov [neighbors + 5], al
       jmp .skip_token
.tok6: mov [neighbors + 6], al
       jmp .skip_token
.tok7: mov [neighbors + 7], al
       jmp .skip_token

.skip_token:
    movzx eax, byte [rsi]
    test al, al
    jz .decide
    cmp al, ' '
    je .end_token
    inc rsi
    jmp .skip_token

.end_token:
    inc r8
    inc rsi
    jmp .scan_tokens

.decide:
    ; Keep straight ray ~70% of the time if not blocked by a wall
    movzx eax, byte [neighbors + r12]
    cmp al, '3'
    je .pick_random

    call .gen_rand
    xor rdx, rdx
    mov rcx, 10
    div rcx
    cmp rdx, 7
    jl .emit_dir

.pick_random:
    ; Hardware-random starting offset into 8 directions, prefer open/enemy first
    call .gen_rand
    and rax, 7
    mov r9, rax

    xor rcx, rcx
.search_open:
    cmp rcx, 8
    jge .search_any
    mov rax, r9
    add rax, rcx
    and rax, 7
    movzx edx, byte [neighbors + rax]
    cmp dl, '2'
    je .set_heading
    cmp dl, '0'
    je .set_heading
    inc rcx
    jmp .search_open

.search_any:
    xor rcx, rcx
.search_any_loop:
    cmp rcx, 8
    jge .emit_dir
    mov rax, r9
    add rax, rcx
    and rax, 7
    movzx edx, byte [neighbors + rax]
    cmp dl, '3'
    jne .set_heading
    inc rcx
    jmp .search_any_loop

.set_heading:
    mov r12, rax

.emit_dir:
    lea rsi, [dir_table]
    mov rax, r12
    shl rax, 2
    add rsi, rax
    lea rbx, [dir_lens]
    movzx rdx, byte [rbx + r12]

    mov rax, 1                  ; sys_write
    mov rdi, 1                  ; stdout
    syscall

    jmp .next_line

.gen_rand:
    rdrand rax
    jc .rand_done
    rdtsc
    shl rdx, 32
    or rax, rdx
.rand_done:
    ret

.exit_ok:
    mov rax, 60                 ; sys_exit
    xor rdi, rdi
    syscall
