#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 3 ]]; then
    echo "Usage: $0 REPOSITORY BRANCH_1 BRANCH_2" >&2
    exit 1
fi
repo=$1
first=$2
second=$3
git check-ref-format --branch "$first" >/dev/null
git check-ref-format --branch "$second" >/dev/null
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
git init --bare -q "$work"
git -C "$work" fetch --quiet --no-tags -- "$repo" \
    "+refs/heads/$first:refs/heads/first" \
    "+refs/heads/$second:refs/heads/second"
git -C "$work" diff --no-renames --name-status refs/heads/first refs/heads/second > "$work/changes"
report="diff_report_${first//\//_}_vs_${second//\//_}.txt"
{
    printf 'Отчет о различиях между ветками\n\n================================\n'
    printf 'Репозиторий:    %s\nВетка 1:        %s\nВетка 2:        %s\nДата генерации: %s\n' "$repo" "$first" "$second" "$(date '+%F %T')"
    printf '================================\n\nСПИСОК ИЗМЕНЕННЫХ ФАЙЛОВ:\n'
    cat "$work/changes"
    printf '\nСТАТИСТИКА:\n'
    awk -F '\t' '{count[$1]++} END {printf "Всего измененных файлов: %d\nДобавлено (A):    %d\nУдалено (D):      %d\nИзменено (M):     %d\n", NR, count["A"], count["D"], count["M"]; if (NR-count["A"]-count["D"]-count["M"] > 0) printf "Прочие:           %d\n", NR-count["A"]-count["D"]-count["M"]}' "$work/changes"
} > "$report"
printf 'Report: %s\n' "$report"
