#!/bin/bash
# Liga a fila: cria os links `pnpm` e `npx` numa pasta que venha antes dos
# verdadeiros no PATH. Uso: ./install.sh [pasta]   (padrão: ~/.local/bin)
set -euo pipefail
script=$(readlink -f "$(dirname "$0")/bin/agent-queue")
dir=${1:-$HOME/.local/bin}
mkdir -p "$dir"
for name in pnpm npx; do
  if [ -e "$dir/$name" ] && [ "$(readlink -f "$dir/$name")" != "$script" ]; then
    echo "$dir/$name já existe e não é a fila; não mexi. Remova-o antes, se quiser." >&2
    exit 1
  fi
done
for name in pnpm npx; do ln -sfn "$script" "$dir/$name"; done
hash -r
for name in pnpm npx; do
  if [ "$(command -v "$name")" != "$dir/$name" ]; then
    echo "Atenção: $dir precisa vir antes no PATH; hoje $name é $(command -v "$name")" >&2
  fi
done
echo "Fila ligada em $dir. Para desligar: rm $dir/pnpm $dir/npx"
