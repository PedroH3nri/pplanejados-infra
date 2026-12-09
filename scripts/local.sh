#!/usr/bin/env bash
# Ambiente local do PPlanejados (só para desenvolvimento; senhas e segredo aqui não valem para servidor).
# Os repositórios pplanejados-back, -front-app e -front-site precisam estar clonados ao lado deste.
#
#   scripts/local.sh banco     sobe só o Postgres em 127.0.0.1:5432 (DEV_DB_PORTA troca a porta)
#   scripts/local.sh ensaio    gera as imagens locais e sobe tudo como em produção, em HTTP
#   scripts/local.sh gerente   cria o gerente de teste (gerente@exemplo.com.br)
#   scripts/local.sh exemplo   semeia dados fictícios (equipe, clientes e funil) pela API; pede GERENTE_SENHA
#   scripts/local.sh fumaca    confere se site, app e API respondem e se as regras do Nginx valem
#   scripts/local.sh parar     para tudo e mantém os dados
#   scripts/local.sh apagar    para tudo e apaga banco e arquivos locais
set -euo pipefail

cd "$(dirname "$0")/.."
COMPOSE=(docker compose -f docker-compose.dev.yml)
SITE=http://localhost:8081
APP=http://localhost:8082
EMAIL=gerente@exemplo.com.br

conferir_repos() {
  local repo
  for repo in pplanejados-back pplanejados-front-app pplanejados-front-site; do
    [[ -d "../$repo" ]] || { echo "Falta ../$repo: clone os repositórios lado a lado." >&2; exit 1; }
  done
}

banco() {
  "${COMPOSE[@]}" up -d --wait db
  echo "Postgres em 127.0.0.1:${DEV_DB_PORTA:-5432} (usuário, senha e banco: pplanejados)."
  echo "API: cd ../pplanejados-back && uv run alembic upgrade head && uv run uvicorn app.main:app --reload"
  echo "App: cd ../pplanejados-front-app && npm run dev   (o Vite manda /api para a API local)"
}

ensaio() {
  conferir_repos
  "${COMPOSE[@]}" --profile completo up -d --build --wait
  echo "Site: $SITE   App: $APP"
}

gerente() {
  local senha="${GERENTE_SENHA:-}"
  if [[ -z "$senha" ]]; then
    senha="local$(openssl rand -hex 6)"
  fi
  "${COMPOSE[@]}" --profile completo exec -T -e PPLANEJADOS_GERENTE_SENHA="$senha" api \
    /app/.venv/bin/python -m app.cli criar-gerente --email "$EMAIL" --nome "Gerente de Teste"
  echo "Entre em $APP com $EMAIL e a senha: $senha"
}

# Confere uma resposta HTTP; o primeiro argumento é o código esperado.
conferir() {
  local esperado="$1" descricao="$2"
  shift 2
  local codigo
  codigo=$(curl -s -o /dev/null -w '%{http_code}' "$@")
  if [[ "$codigo" == "$esperado" ]]; then
    echo "ok    $descricao ($codigo)"
  else
    echo "FALHA $descricao: esperado $esperado, veio $codigo" >&2
    FALHAS=$((FALHAS + 1))
  fi
}

fumaca() {
  FALHAS=0
  conferir 200 "API viva (/health)"                    "$APP/api/health"
  conferir 200 "app abre"                              "$APP/"
  conferir 200 "link direto para tela do app"          "$APP/negociacoes"
  conferir 200 "site abre"                             "$SITE/"
  conferir 200 "site lê o portfólio publicado"         "$SITE/api/publico/portfolio"
  conferir 200 "site lê as avaliações aprovadas"       "$SITE/api/publico/avaliacoes"
  conferir 405 "site recusa escrita na API pública"    -X POST "$SITE/api/publico/portfolio"
  conferir 401 "rota interna exige login"              "$APP/api/clientes"
  if [[ -n "${GERENTE_SENHA:-}" ]]; then
    conferir 200 "login do gerente" -X POST "$APP/api/auth/login" -H 'Content-Type: application/json' \
      --data "{\"email\":\"$EMAIL\",\"senha\":\"$GERENTE_SENHA\"}"
  fi
  if ((FALHAS)); then
    echo "$FALHAS verificação(ões) falharam." >&2
    exit 1
  fi
  echo "Tudo certo."
}

case "${1:-}" in
  banco) banco ;;
  ensaio) ensaio ;;
  gerente) gerente ;;
  exemplo) python3 scripts/exemplo.py ;;
  fumaca) fumaca ;;
  parar) "${COMPOSE[@]}" --profile completo down ;;
  apagar) "${COMPOSE[@]}" --profile completo down --volumes ;;
  *) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
