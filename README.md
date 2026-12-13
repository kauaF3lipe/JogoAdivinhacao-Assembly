# 🎯 Jogo de Adivinhação em Assembly MIPS

![Arquitetura](https://img.shields.io/badge/Arquitetura-MIPS-blue?style=flat-square)
![Simulador](https://img.shields.io/badge/Simulador-MARS%204.x-green?style=flat-square)
![Linguagem](https://img.shields.io/badge/Linguagem-Assembly-orange?style=flat-square)

Um jogo clássico de adivinhação desenvolvido em **Assembly MIPS** para o simulador **MARS 4.x**. O computador sorteia um número secreto entre `1` e `100`, e o jogador tem até **7 tentativas** para acertar, recebendo dicas (*maior* ou *menor*) a cada palpite e visualizando o histórico completo ao final da partida.

---

## ✨ Funcionalidades

- **Sorteio aleatório**: geração do número secreto no intervalo `[1, 100]` utilizando a `syscall 42` (*random int range*).
- **Dicas interativas**: informa se o número secreto é **MAIOR** ou **MENOR** que o palpite digitado.
- **Histórico de palpites**: armazena cada tentativa em um vetor em memória (`.space 28`) e exibe todos os palpites ao término da partida.
- **Loop de partidas**: permite jogar novamente (`1 = sim`, `0 = nao`) sem reiniciar o simulador.
- **Validação robusta de entrada**:
  - Não utiliza a `syscall 5` (`read_int`), evitando exceções de execução quando o usuário digita letras, linhas vazias ou números muito grandes.
  - Lê a entrada como texto (`syscall 8`) em um buffer de 32 bytes e faz a conversão manual **ASCII → inteiro** na função `ler_inteiro`.
  - Aceita espaços/tabs antes e depois do número e zeros à esquerda (ex.: `"  007 "`).
  - Rejeita entradas inválidas como letras, sinais, dígitos separados por espaço (`"5 0"`), excesso de dígitos significativos (`MAX_DIG = 6`) e linhas maiores que o buffer.

---

## 🧠 Conceitos de Arquitetura MIPS Aplicados

- Segmentos `.data` e `.text`, strings terminadas em nulo (`.asciiz`) e alocação de vetores (`.space`).
- Chamadas de sistema (`syscall`): `1` (*print_int*), `4` (*print_string*), `8` (*read_string*), `10` (*exit*) e `42` (*random int range*).
- Desvios condicionais (`beq`, `bne`, `blt`, `bge`, `bgt`) e saltos incondicionais (`j`).
- Manipulação de vetores na memória com `lw`/`sw` usando endereço base + deslocamento (`índice * 4` via `sll`).
- Leitura byte a byte (`lb`) e máquina de estados para parsing de string.
- Convenção de chamada de funções (`jal` / `jr $ra`), passagem de argumentos em `$a0–$a1` e retorno em `$v0`.
- Gerenciamento de pilha (`$sp`) para preservar `$ra` e registradores `$s0–$s3` em funções não-folha.

---

## 🗂️ Estrutura do Código

| Símbolo / Função | Tipo | Descrição |
| :--- | :--- | :--- |
| `main` | Principal | Exibe o título e controla o loop de novas partidas (`jogar`). |
| `jogar` | Não-folha | Sorteia o número secreto, controla as 7 tentativas, exibe dicas e chama `imprime_historico`. |
| `ler_palpite` | Não-folha | Solicita o palpite e repete até receber um inteiro válido no intervalo `1..100`. |
| `ler_inteiro` | Folha | Lê uma linha via `syscall 8` e converte para inteiro (`>= 0`), retornando `-1` se inválida. |
| `imprime_historico` | Folha | Percorre o vetor `historico` e imprime os palpites realizados na partida. |

### Mapa de registradores em `jogar`

- `$s0`: número secreto
- `$s1`: quantidade de tentativas feitas
- `$s2`: último palpite válido
- `$s3`: flag de vitória (`1` = acertou, `0` = não acertou)

### Constantes configuráveis (`.eqv`)

| Constante | Valor padrão | Descrição |
| :--- | :---: | :--- |
| `MAX_TENT` | `7` | Quantidade máxima de tentativas por partida |
| `LIMITE` | `100` | Limite superior do número secreto (`1..LIMITE`) |
| `TAM_BUF` | `32` | Tamanho do buffer de leitura de texto |
| `MAX_DIG` | `6` | Máximo de dígitos significativos aceitos |

---

## 🚀 Como Executar

1. Baixe e abra o simulador **MARS (MIPS Assembler and Runtime Simulator)** versão **4.x** (necessário Java instalado).
2. No menu do MARS, clique em **File → Open...** e selecione o arquivo [`jogo_adivinhacao.asm`](./jogo_adivinhacao.asm).
3. Monte o programa pressionando **`F3`** (ou **Run → Assemble**).
4. Execute pressionando **`F5`** (ou **Run → Go**).
5. Interaja com o jogo na aba **Run I/O** na parte inferior do simulador.

---

## 💻 Exemplo de Execução

```text
=== JOGO DE ADIVINHACAO ===

Pensei em um numero entre 1 e 100. Voce tem 7 tentativas.
Tentativa 1: digite seu palpite: 50
Dica: o numero secreto e MAIOR.
Tentativa 2: digite seu palpite: abc
Entrada invalida! Digite apenas um numero inteiro entre 1 e 100.
Tentativa 2: digite seu palpite: 75
Dica: o numero secreto e MENOR.
Tentativa 3: digite seu palpite: 63
Parabens! Voce acertou em 3 tentativa(s).
Seus palpites: 50 75 63 

Jogar novamente? (1 = sim, 0 = nao): 0
Ate a proxima!
```
teste de contribuição