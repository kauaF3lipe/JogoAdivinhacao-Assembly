#=====================================================================
# JOGO DE ADIVINHACAO - MIPS (simulador MARS 4.x)
#
# O computador sorteia um numero de 1 a 100. O jogador tem 7
# tentativas e recebe a dica "maior" ou "menor" a cada palpite.
# No final, o programa mostra o historico de palpites.
#
# A entrada NAO usa a syscall 5 (read_int), pois ela gera uma excecao
# de execucao se o usuario digitar letras ou um numero grande demais.
# Em vez disso, le-se uma string (syscall 8) e converte-se
# manualmente em ler_inteiro, que devolve -1 se a entrada for invalida.
# Espacos/tabs antes e depois do numero e zeros a esquerda sao aceitos.
#
# Conceitos usados:
#   - segmentos .data e .text, strings (.asciiz), vetor (.space)
#   - syscalls: print_int(1), print_string(4), read_string(8),
#               exit(10), random int range(42)
#   - desvios condicionais (beq, bne, blt, bge, bgt) e saltos (j)
#   - loops, vetor com lw/sw (base + offset, indice * 4 via sll)
#   - leitura de bytes (lb) e conversao ASCII -> inteiro
#   - funcoes: jal / jr $ra, argumentos em $a0-$a1, retorno em $v0
#   - pilha: salvar/restaurar $ra e registradores $s
#
# Mapa de registradores em jogar():
#   $s0 = numero secreto     $s1 = tentativas feitas
#   $s2 = ultimo palpite     $s3 = flag (1 = acertou)
#=====================================================================

        .eqv    MAX_TENT 7              # maximo de tentativas
        .eqv    LIMITE   100            # numero secreto vai de 1 a LIMITE
        .eqv    TAM_BUF  32             # tamanho do buffer de leitura
        .eqv    MAX_DIG  6              # maximo de digitos significativos (sem contar zeros a esquerda)

        .data
historico:      .space  28              # 7 palpites * 4 bytes
buffer:         .space  TAM_BUF         # texto digitado pelo usuario

msg_titulo:     .asciiz "=== JOGO DE ADIVINHACAO ===\n"
msg_regras:     .asciiz "\nPensei em um numero entre 1 e 100. Voce tem 7 tentativas.\n"
msg_tentativa:  .asciiz "Tentativa "
msg_palpite:    .asciiz ": digite seu palpite: "
msg_invalido:   .asciiz "Entrada invalida! Digite apenas um numero inteiro entre 1 e 100.\n"
msg_maior:      .asciiz "Dica: o numero secreto e MAIOR.\n"
msg_menor:      .asciiz "Dica: o numero secreto e MENOR.\n"
msg_ganhou:     .asciiz "Parabens! Voce acertou em "
msg_tentativas: .asciiz " tentativa(s).\n"
msg_perdeu:     .asciiz "Acabaram as tentativas! O numero era "
msg_hist:       .asciiz "Seus palpites: "
msg_espaco:     .asciiz " "
msg_nl:         .asciiz "\n"
msg_denovo:     .asciiz "\nJogar novamente? (1 = sim, 0 = nao): "
msg_tchau:      .asciiz "Ate a proxima!\n"

        .text
        .globl  main

#---------------------------------------------------------------------
# main: mostra o titulo e repete o jogo enquanto o usuario quiser
#---------------------------------------------------------------------
main:
        la      $a0, msg_titulo
        li      $v0, 4
        syscall

loop_principal:
        jal     jogar                   # joga uma partida

pergunta:
        la      $a0, msg_denovo
        li      $v0, 4
        syscall
        jal     ler_inteiro             # $v0 = resposta ou -1
        li      $t0, 1
        beq     $v0, $t0, loop_principal
        beq     $v0, $zero, sair
        j       pergunta                # resposta invalida: pergunta de novo

sair:
        la      $a0, msg_tchau
        li      $v0, 4
        syscall
        li      $v0, 10                 # exit
        syscall

#---------------------------------------------------------------------
# jogar: executa uma partida completa
# Chama outras funcoes (jal), por isso salva $ra e os $s na pilha.
#---------------------------------------------------------------------
jogar:
        addi    $sp, $sp, -20           # prologo: abre espaco na pilha
        sw      $ra, 16($sp)
        sw      $s3, 12($sp)
        sw      $s2, 8($sp)
        sw      $s1, 4($sp)
        sw      $s0, 0($sp)

        la      $a0, msg_regras
        li      $v0, 4
        syscall

        li      $a0, 0                  # id do gerador aleatorio
        li      $a1, LIMITE             # sorteia em [0, LIMITE)
        li      $v0, 42
        syscall
        addi    $s0, $a0, 1             # segredo em [1, LIMITE]

        li      $s1, 0                  # tentativas = 0
        li      $s3, 0                  # acertou = 0

loop_tentativa:
        li      $t0, MAX_TENT
        bge     $s1, $t0, fim_jogo      # acabaram as tentativas

        addi    $a0, $s1, 1             # argumento: numero da tentativa
        jal     ler_palpite             # $v0 = palpite valido
        move    $s2, $v0

        la      $t0, historico          # historico[tentativas] = palpite
        sll     $t1, $s1, 2             # indice * 4 (bytes)
        add     $t0, $t0, $t1
        sw      $s2, 0($t0)
        addi    $s1, $s1, 1             # tentativas++

        beq     $s2, $s0, acertou
        blt     $s2, $s0, dica_maior

        la      $a0, msg_menor          # palpite > segredo
        li      $v0, 4
        syscall
        j       loop_tentativa

dica_maior:
        la      $a0, msg_maior          # palpite < segredo
        li      $v0, 4
        syscall
        j       loop_tentativa

acertou:
        li      $s3, 1

fim_jogo:
        beq     $s3, $zero, perdeu

        la      $a0, msg_ganhou
        li      $v0, 4
        syscall
        move    $a0, $s1
        li      $v0, 1
        syscall
        la      $a0, msg_tentativas
        li      $v0, 4
        syscall
        j       mostra_historico

perdeu:
        la      $a0, msg_perdeu
        li      $v0, 4
        syscall
        move    $a0, $s0
        li      $v0, 1
        syscall
        la      $a0, msg_nl
        li      $v0, 4
        syscall

mostra_historico:
        la      $a0, historico          # argumento 1: base do vetor
        move    $a1, $s1                # argumento 2: quantidade
        jal     imprime_historico

        lw      $s0, 0($sp)             # epilogo: restaura e libera pilha
        lw      $s1, 4($sp)
        lw      $s2, 8($sp)
        lw      $s3, 12($sp)
        lw      $ra, 16($sp)
        addi    $sp, $sp, 20
        jr      $ra

#---------------------------------------------------------------------
# ler_palpite: le um palpite e repete ate ser valido (1..LIMITE)
# Entrada: $a0 = numero da tentativa (so para exibir)
# Saida:   $v0 = palpite valido
# Chama ler_inteiro (jal), por isso salva $ra e $s0 na pilha.
#---------------------------------------------------------------------
ler_palpite:
        addi    $sp, $sp, -8
        sw      $ra, 4($sp)
        sw      $s0, 0($sp)
        move    $s0, $a0                # guarda o numero da tentativa

repete:
        la      $a0, msg_tentativa
        li      $v0, 4
        syscall
        move    $a0, $s0
        li      $v0, 1
        syscall
        la      $a0, msg_palpite
        li      $v0, 4
        syscall

        jal     ler_inteiro             # $v0 = valor ou -1

        slti    $t0, $v0, 1             # valor < 1 (inclui o -1)?
        bne     $t0, $zero, invalido
        li      $t1, LIMITE
        slt     $t0, $t1, $v0           # LIMITE < valor ?
        bne     $t0, $zero, invalido

        lw      $s0, 0($sp)             # valido: restaura e retorna
        lw      $ra, 4($sp)
        addi    $sp, $sp, 8
        jr      $ra

invalido:
        la      $a0, msg_invalido
        li      $v0, 4
        syscall
        j       repete

#---------------------------------------------------------------------
# ler_inteiro: le uma linha como texto e converte para inteiro
# Saida: $v0 = valor (>= 0) ou -1 se a entrada for invalida.
# Aceita: espacos/tabs antes e depois e zeros a esquerda ("  007 ").
# Rejeita: linha vazia ou so com espacos, letras, sinais, digitos
#   separados por espaco ("5 0"), mais de MAX_DIG digitos significativos
#   e linha maior que o buffer (sem \n, ficaria cortada em silencio).
# Funcao folha: usa apenas $a, $v e $t, sem pilha.
#
# Estado da leitura ($t6):  0 = espacos iniciais, 1 = lendo digitos,
#                           2 = espacos finais
# Registradores: $t0 ponteiro | $t1 valor | $t2 digitos significativos
#                $t5 viu algum digito? | $t6 estado
#---------------------------------------------------------------------
ler_inteiro:
        la      $a0, buffer
        li      $a1, TAM_BUF
        li      $v0, 8                  # read_string
        syscall

        la      $t0, buffer             # ponteiro para o caractere atual
        li      $t1, 0                  # valor acumulado
        li      $t2, 0                  # digitos significativos
        li      $t5, 0                  # viu algum digito = nao
        li      $t6, 0                  # estado = espacos iniciais

loop_conv:
        lb      $t3, 0($t0)             # le um byte (caractere ASCII)
        beq     $t3, $zero, conv_invalida   # \0 antes do \n: linha cortada
        li      $t4, 10
        beq     $t3, $t4, fim_conv      # fim da linha (\n)
        li      $t4, 13
        beq     $t3, $t4, fim_conv      # fim da linha (\r)

        li      $t4, 32
        beq     $t3, $t4, e_espaco      # espaco
        li      $t4, 9
        beq     $t3, $t4, e_espaco      # tabulacao

        li      $t4, 2
        beq     $t6, $t4, conv_invalida # caractere apos espaco final

        slti    $t4, $t3, 48            # caractere < '0' ?
        bne     $t4, $zero, conv_invalida
        li      $t4, 57
        slt     $t4, $t4, $t3           # '9' < caractere ?
        bne     $t4, $zero, conv_invalida

        li      $t6, 1                  # estado = lendo digitos
        li      $t5, 1                  # viu um digito
        addi    $t3, $t3, -48           # ASCII -> digito

        bne     $t1, $zero, acumula     # valor != 0: digito significativo
        beq     $t3, $zero, proximo     # zero a esquerda: ignora

acumula:
        li      $t4, 10
        mul     $t1, $t1, $t4           # valor = valor * 10
        add     $t1, $t1, $t3           #       + digito
        addi    $t2, $t2, 1             # digitos significativos++
        li      $t4, MAX_DIG
        bgt     $t2, $t4, conv_invalida # muitos digitos (evita overflow)
        j       proximo

e_espaco:
        bne     $t6, 1, proximo         # espaco inicial/final: ignora
        li      $t6, 2                  # fim dos digitos: estado = final

proximo:
        addi    $t0, $t0, 1             # proximo caractere
        j       loop_conv

fim_conv:
        beq     $t5, $zero, conv_invalida   # nenhum digito digitado
        move    $v0, $t1
        jr      $ra

conv_invalida:
        li      $v0, -1
        jr      $ra

#---------------------------------------------------------------------
# imprime_historico: imprime os palpites guardados no vetor
# Entrada: $a0 = endereco base do vetor, $a1 = quantidade de itens
#---------------------------------------------------------------------
imprime_historico:
        move    $t0, $a0                # base
        move    $t1, $a1                # quantidade

        la      $a0, msg_hist
        li      $v0, 4
        syscall

        li      $t2, 0                  # i = 0
loop_hist:
        bge     $t2, $t1, fim_hist
        sll     $t3, $t2, 2             # i * 4
        add     $t3, $t0, $t3           # endereco de historico[i]
        lw      $a0, 0($t3)
        li      $v0, 1
        syscall
        la      $a0, msg_espaco
        li      $v0, 4
        syscall
        addi    $t2, $t2, 1             # i++
        j       loop_hist

fim_hist:
        la      $a0, msg_nl
        li      $v0, 4
        syscall
        jr      $ra
