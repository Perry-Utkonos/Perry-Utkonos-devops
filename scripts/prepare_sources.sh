#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
frontend_ref="${FRONTEND_REF:-feat/perry-api-integration}"
backend_ref="${BACKEND_REF:-feat/frontend-contracts}"

fetch_source() {
    local name="$1" repo="$2" ref="$3" path="$root/$1"
    if [[ ! -e "$path" ]]; then
        git clone --filter=blob:none --no-checkout "$repo" "$path"
        git -C "$path" fetch --depth 1 origin "$ref"
        git -C "$path" checkout --detach FETCH_HEAD
        echo "$name: $(git -C "$path" rev-parse --short HEAD) ($ref)"
        return
    fi
    if [[ ! -d "$path/.git" ]]; then
        echo "$path существует, но не является Git-клоном; остановка" >&2
        exit 1
    fi
    if [[ -n "$(git -C "$path" status --porcelain)" ]]; then
        echo "$path содержит локальные изменения; остановка" >&2
        exit 1
    fi
    git -C "$path" fetch --depth 1 origin "$ref"
    git -C "$path" checkout --detach FETCH_HEAD
    echo "$name: $(git -C "$path" rev-parse --short HEAD) ($ref)"
}

fetch_source frontend https://github.com/Perry-Utkonos/Perry-Utkonos-frontend.git "$frontend_ref"
fetch_source backend https://github.com/Perry-Utkonos/Perry-Utkonos-backend.git "$backend_ref"
echo "Исходники готовы для docker compose up --build"
