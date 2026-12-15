#!/usr/bin/env bash
# Copia o setup do Claude Code (.claude/ e o template de CLAUDE.md) para um projeto.
# Uso: ./install.sh <pasta-do-projeto> [--force]
set -euo pipefail

target="${1:-}"
force="${2:-}"
source_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -z "$target" || ! -d "$target" ]]; then
  echo "Uso: $0 <pasta-do-projeto> [--force]" >&2
  exit 1
fi
target="$(cd "$target" && pwd)"

copied=0; skipped=0
while IFS= read -r -d '' file; do
  rel="${file#"$source_dir"/}"
  dest="$target/$rel"
  if [[ -e "$dest" && "$force" != "--force" ]]; then
    echo "  ignorado (ja existe): $rel"; skipped=$((skipped+1)); continue
  fi
  mkdir -p "$(dirname "$dest")"
  cp "$file" "$dest"
  echo "  copiado: $rel"; copied=$((copied+1))
done < <(find "$source_dir/.claude" -type f ! -name 'settings.local.json' -print0)

if [[ -e "$target/CLAUDE.md" ]]; then
  echo "  CLAUDE.md ja existe; nao foi alterado. Compare com templates/CLAUDE.md."
else
  cp "$source_dir/templates/CLAUDE.md" "$target/CLAUDE.md"
  echo "  copiado: CLAUDE.md (template - preencha!)"; copied=$((copied+1))
fi

echo
echo "Concluido: $copied copiado(s), $skipped ignorado(s). Use --force para sobrescrever."
