# agent-queue

Fila de checagens pesadas para uma máquina em que vários agentes de código
trabalham ao mesmo tempo. Typecheck, testes, lint e build rodam **um por vez**,
somando todos os agentes e todos os projetos. O resto passa direto.

Nasceu de um travamento: alguns agentes rodaram typecheck e testes juntos,
encheram a memória e o swap, e uma checagem de segundos passou de nove minutos.

## Como funciona

1. Links chamados `pnpm` e `npx` vêm antes dos verdadeiros no PATH, então o
   agente entra na fila sem precisar saber que ela existe.
2. Se o comando é pesado, o script pega uma trava única com `flock`; se está
   ocupada, avisa quem está na frente e espera.
3. O comando verdadeiro roda e devolve o próprio código de saída. O Linux solta
   a trava quando o último processo dele termina, mesmo que tenha sido morto.

São pesados: `typecheck`, `tsc`, `build`, `lint`, `eslint`, `format`,
`format:check`, `prettier`, `knip`, `test`, `test:run`, `test:coverage` e
`vitest` (menos no modo watch, num terminal).

## Instalar

Precisa de Linux, Bash, `flock` (util-linux) e `timeout` (coreutils).

```bash
./install.sh            # links em ~/.local/bin
rm ~/.local/bin/{pnpm,npx}   # desligar
```

## Ajustes

| Variável | Padrão | Efeito |
|---|---|---|
| `CHECK_QUEUE=off` | | pula a fila uma vez |
| `CHECK_QUEUE_WAIT` | `1800` | segundos de espera antes de desistir (sai com 75) |
| `CHECK_QUEUE_TYPECHECK_LIMIT` | `300` | segundos até encerrar um typecheck (sai com 124) |

## Testes

```bash
./test/run.sh
```

## Limitações

- Não garante ordem de chegada.
- Quem chama a ferramenta por outro caminho, como `node .../tsc`, escapa.
- A espera conta no tempo limite que o agente deu ao comando.
- Só conhece `pnpm` e `npx`, e a lista de comandos pesados é fixa.

## Ideias

- Vagas por peso: rodar juntas as checagens que cabem na memória livre.
- Lista de comandos e limites num arquivo de configuração.
- Outras ferramentas: `npm`, `yarn`, `cargo`, `go`, `pytest`.
- Ordem de chegada e prioridade.
- Um comando de estado: quem roda, quem espera, há quanto tempo.
- Histórico de duração e pico de memória por comando.
