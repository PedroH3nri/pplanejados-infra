#!/usr/bin/env bash
# Gera a chave mestra (32 bytes em base64) que cifra a chave da IA cadastrada nos Ajustes.
# Roda uma vez na VPS, na pasta deste repositório. Nunca sobrescreve: trocar a chave mestra
# torna ilegível a chave da IA já salva no banco (o gerente precisaria cadastrar de novo).
set -euo pipefail

cd "$(dirname "$0")/.."
ARQUIVO=secrets/cifra_chave.txt

if [[ -s "$ARQUIVO" ]] || sudo test -s "$ARQUIVO" 2>/dev/null; then
  echo "$ARQUIVO já existe; nada mudou." >&2
  exit 0
fi

mkdir -p secrets
umask 077
openssl rand 32 | base64 | tr '+/' '-_' | sudo tee "$ARQUIVO" > /dev/null
sudo chown 10001 "$ARQUIVO"   # 10001 = usuário da API no contêiner
sudo chmod 400 "$ARQUIVO"
echo "Chave mestra criada em $ARQUIVO. Guarde uma cópia fora da VPS (gerenciador de senhas)."
echo "Depois: docker compose up -d api"
