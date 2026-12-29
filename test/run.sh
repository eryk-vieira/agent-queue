#!/bin/bash
# Testa a fila com um pnpm de mentira, numa pasta temporária.
root=$(readlink -f "$(dirname "$0")/..")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin" "$tmp/real"
ln -s "$root/bin/agent-queue" "$tmp/bin/pnpm"
cat > "$tmp/real/pnpm" <<'P'
#!/bin/bash
echo "início $*" >> "$LOG"
sh -c "sleep ${D:-0}.77; true"
echo "fim $*" >> "$LOG"
exit "${X:-0}"
P
chmod +x "$tmp/real/pnpm"
export PATH="$tmp/bin:$tmp/real:$PATH" XDG_RUNTIME_DIR=$tmp LOG=$tmp/log
unset CI CHECK_QUEUE CHECK_QUEUE_HELD CHECK_QUEUE_WAIT CHECK_QUEUE_TYPECHECK_LIMIT
failed=0
check() { # nome, esperado, obtido
  if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FALHA $1: esperava '$2', veio '$3'"; failed=1; fi
}
log() { tr '\n' '|' < "$LOG"; : > "$LOG"; }

pnpm typecheck </dev/null & sleep .2; pnpm lint </dev/null 2>"$tmp/err"; wait
check "duas checagens não se sobrepõem" "início typecheck|fim typecheck|início lint|fim lint|" "$(log)"
check "quem espera é avisado" 1 "$(grep -c 'esperando a vez' "$tmp/err")"

D=1 pnpm build </dev/null & sleep .2; pnpm install </dev/null; wait
check "comando leve passa direto" "início build|início install|fim install|fim build|" "$(log)"

X=3 pnpm lint </dev/null; check "devolve o código de saída" 3 $?
X=2 pnpm typecheck </dev/null; check "devolve o código do typecheck" 2 $?

D=2 pnpm build </dev/null & sleep .2; CHECK_QUEUE_WAIT=1 pnpm lint </dev/null 2>/dev/null
check "desiste depois do limite de espera" 75 $?; wait

D=31 CHECK_QUEUE_TYPECHECK_LIMIT=1 pnpm typecheck </dev/null 2>/dev/null
check "encerra typecheck preso" 124 $?
check "não deixa processo órfão" 0 "$(pgrep -fc '^sleep 31.77')"

D=32 pnpm typecheck </dev/null 2>/dev/null & p=$!; sleep .4; kill $p; wait $p
check "morto por fora, leva o filho junto" 0 "$(pgrep -fc '^sleep 32.77')"
if flock -n "$tmp/check-queue.lock" true; then r=livre; else r=ocupada; fi
check "fila livre no fim" livre $r
exit $failed
