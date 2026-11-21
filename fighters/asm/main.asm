; x86_64 Linux NASM fighter - Laser Rook (cardinal N/E/S/W, 90-degree turns via RDRAND)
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
    call .gen_rand
    and rax, 3
    mov r12, rax                ; cardinal heading: 0=N, 1=E, 2=S, 3=W

.next_line:
    xor rbx, rbx

.read_byte:
    mov rax, 0                  ; sys_read
    mov rdi, 0
    lea rsi, [line_buf + rbx]
    mov rdx, 1
    syscall

    cmp rax, 0
    jle .exit_ok

    movzx ecx, byte [line_buf + rbx]
    cmp cl, 10
    je .parse_line

    inc rbx
    cmp rbx, 254
    jl .read_byte

.parse_line:
    mov byte [line_buf + rbx], 0
    lea rsi, [line_buf]
    xor r8, r8
    mov dword [neighbors], 0x33333333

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
    jmp .skip_token

.tok0: mov [neighbors + 0], al
       jmp .skip_token
.tok1: mov [neighbors + 1], al
       jmp .skip_token
.tok2: mov [neighbors + 2], al
       jmp .skip_token
.tok3: mov [neighbors + 3], al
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
    ; Stay straight ~88% of the time unless hitting a wall
    movzx eax, byte [neighbors + r12]
    cmp al, '3'
    je .turn_90

    call .gen_rand
    xor rdx, rdx
    mov rcx, 100
    div rcx
    cmp rdx, 88
    jl .emit_dir

.turn_90:
    ; Pick 90-degree left (+3) or right (+1) via hardware RDRAND
    call .gen_rand
    test rax, 1
    jz .try_right
    mov r9, 3                   ; left first
    mov r10, 1                  ; right second
    jmp .check_turns
.try_right:
    mov r9, 1
    mov r10, 3

.check_turns:
    mov rax, r12
    add rax, r9
    and rax, 3
    cmp byte [neighbors + rax], '3'
    jne .set_dir

    mov rax, r12
    add rax, r10
    and rax, 3
    cmp byte [neighbors + rax], '3'
    jne .set_dir

    ; Only reverse if cornered on both 90-degree sides
    mov rax, r12
    add rax, 2
    and rax, 3

.set_dir:
    mov r12, rax

.emit_dir:
    lea rsi, [dir_chars]
    mov al, [rsi + r12]
    mov [out_buf], al

    mov rax, 1                  ; sys_write
    mov rdi, 1
    lea rsi, [out_buf]
    mov rdx, 2
    syscall

    jmp .next_line

.gen_rand:
    rdrand rax
    jc .rand_ok
    rdtsc
    shl rdx, 32
    or rax, rdx
.rand_ok:
    ret

.exit_ok:
    mov rax, 60
    xor rdi, rdi
    syscall
