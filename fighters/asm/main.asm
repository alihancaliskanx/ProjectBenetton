; x86_64 Linux NASM fighter - Beam Sweeper (pure syscalls, no libc)
default rel

section .data
    dir_chars db "NESW"
    out_buf   db "E", 10

section .bss
    line_buf  resb 256
    neighbors resb 4

section .text
    global _start

_start:
    mov r12, 1                  ; initial heading: 1 = East

.next_line:
    xor rbx, rbx                ; rbx = line length

.read_byte:
    mov rax, 0                  ; sys_read
    mov rdi, 0                  ; stdin
    lea rsi, [line_buf + rbx]
    mov rdx, 1
    syscall

    cmp rax, 0
    jle .exit_ok                ; EOF or error -> exit cleanly

    movzx ecx, byte [line_buf + rbx]
    cmp cl, 10                  ; '\n'
    je .parse_line

    inc rbx
    cmp rbx, 254
    jl .read_byte

.parse_line:
    mov byte [line_buf + rbx], 0
    lea rsi, [line_buf]
    xor r8, r8                  ; token index (0..10)
    xor r13, r13                ; seed accumulator

    ; default neighbors to '3' (wall)
    mov dword [neighbors], 0x33333333

.scan_tokens:
    ; skip leading spaces
    movzx eax, byte [rsi]
    test al, al
    jz .decide
    cmp al, ' '
    jne .at_token
    inc rsi
    jmp .scan_tokens

.at_token:
    cmp r8, 6
    je .tok_n
    cmp r8, 7
    je .tok_e
    cmp r8, 8
    je .tok_s
    cmp r8, 9
    je .tok_w
    cmp r8, 10
    je .tok_seed
    jmp .skip_token

.tok_n:
    mov [neighbors + 0], al
    jmp .skip_token
.tok_e:
    mov [neighbors + 1], al
    jmp .skip_token
.tok_s:
    mov [neighbors + 2], al
    jmp .skip_token
.tok_w:
    mov [neighbors + 3], al
    jmp .skip_token

.tok_seed:
    movzx eax, byte [rsi]
    cmp al, '0'
    jb .decide
    cmp al, '9'
    ja .decide
    sub al, '0'
    imul r13, r13, 10
    add r13, rax
    inc rsi
    jmp .tok_seed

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
    ; Keep straight beam if cell ahead is not a wall and (seed % 9) != 0
    movzx eax, byte [neighbors + r12]
    cmp al, '3'
    je .turn_search

    mov rax, r13
    xor rdx, rdx
    mov rcx, 9
    div rcx
    test rdx, rdx
    jnz .emit_dir

.turn_search:
    ; Try clockwise then counter-clockwise then reverse, preferring non-wall
    mov rcx, 0
.try_pass_open:
    cmp rcx, 4
    jge .try_pass_any
    mov rax, r12
    add rax, rcx
    add rax, 1
    and rax, 3
    movzx edx, byte [neighbors + rax]
    cmp dl, '0'
    je .pick_rax
    cmp dl, '2'
    je .pick_rax
    inc rcx
    jmp .try_pass_open

.try_pass_any:
    mov rcx, 0
.try_any_loop:
    cmp rcx, 4
    jge .emit_dir
    mov rax, r12
    add rax, rcx
    add rax, 1
    and rax, 3
    movzx edx, byte [neighbors + rax]
    cmp dl, '3'
    jne .pick_rax
    inc rcx
    jmp .try_any_loop

.pick_rax:
    mov r12, rax

.emit_dir:
    lea rsi, [dir_chars]
    mov al, [rsi + r12]
    mov [out_buf], al

    mov rax, 1                  ; sys_write
    mov rdi, 1                  ; stdout
    lea rsi, [out_buf]
    mov rdx, 2
    syscall

    jmp .next_line

.exit_ok:
    mov rax, 60                 ; sys_exit
    xor rdi, rdi
    syscall
