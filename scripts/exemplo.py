"""Semeia dados fictícios no ambiente local pela própria API (equipe, clientes, endereços e funil).

Uso: GERENTE_SENHA=... python3 scripts/exemplo.py   (só Python padrão, sem dependências)
Recusa rodar fora de localhost e não repete se já houver clientes. Nomes e telefones são inventados.
"""

import http.client
import json
import os
import sys
import urllib.parse

API = os.environ.get("EXEMPLO_API", "http://localhost:8082/api")
EMAIL = os.environ.get("GERENTE_EMAIL", "gerente@exemplo.com.br")
SENHA_EQUIPE = "exemplo123local"

EQUIPE = [
    ("Vendedora Exemplo", "vendedor", "vendas", "vendas@exemplo.com.br"),
    ("Marceneiro Exemplo", "marceneiro", "marceneiro", "marcenaria@exemplo.com.br"),
]

# nome, telefone, origem, bairro, ambientes, valor estimado, etapas percorridas
CLIENTES = [
    ("Ana Teste Ribeiro", "45990000001", "instagram", "Centro", "Cozinha", 18500, []),
    (
        "Bruno Teste Lima",
        "45990000002",
        "indicacao",
        "Jardim Central",
        "Cozinha e lavanderia",
        32000,
        ["medicao"],
    ),
    (
        "Carla Teste Souza",
        "45990000003",
        "google",
        "Vila Yolanda",
        "Dormitório casal",
        14200,
        ["medicao", "projeto_3d"],
    ),
    (
        "Daniel Teste Alves",
        "45990000004",
        "whatsapp",
        "Jardim Lancaster",
        "Sala e home office",
        21800,
        ["medicao", "projeto_3d", "proposta_enviada"],
    ),
    (
        "Elisa Teste Martins",
        "45990000005",
        "loja",
        "Porto Meira",
        "Banheiro social",
        6900,
        ["medicao", "perdido"],
    ),
    (
        "Fábio Teste Costa",
        "45990000006",
        "configurador",
        "Centro",
        "Closet",
        12400,
        ["medicao", "projeto_3d", "proposta_enviada"],
    ),
]


def chamar(metodo: str, caminho: str, corpo: dict | None = None, token: str | None = None):
    """Faz uma chamada JSON à API local (só HTTP em localhost) e devolve a resposta já lida."""
    alvo = urllib.parse.urlparse(API)
    cabecalhos = {"Content-Type": "application/json"}
    if token:
        cabecalhos["Authorization"] = f"Bearer {token}"
    conexao = http.client.HTTPConnection(alvo.hostname, alvo.port or 80, timeout=15)
    dados = json.dumps(corpo) if corpo is not None else None
    conexao.request(metodo, alvo.path + caminho, body=dados, headers=cabecalhos)
    resposta = conexao.getresponse()
    conteudo = resposta.read()
    conexao.close()
    if resposta.status >= 400:
        sys.exit(f"{metodo} {caminho} falhou ({resposta.status}): {conteudo.decode()[:300]}")
    return json.loads(conteudo or b"null")


def entrar() -> str:
    """Entra como o gerente de teste e devolve o token."""
    senha = os.environ.get("GERENTE_SENHA") or sys.exit(
        "Defina GERENTE_SENHA (a do gerente local)."
    )
    return chamar("POST", "/auth/login", {"email": EMAIL, "senha": senha})["access_token"]


def criar_equipe(token: str) -> dict[str, str]:
    """Cria a vendedora e o marceneiro de teste e devolve o id de usuário de cada perfil."""
    ids = {}
    for nome, funcao, perfil, email in EQUIPE:
        acesso = {"email": email, "perfil": perfil, "senha_inicial": SENHA_EQUIPE}
        corpo = {"nome": nome, "funcao": funcao, "acesso": acesso}
        ids[perfil] = chamar("POST", "/equipe/funcionarios", corpo, token)["acesso"]["id"]
    return ids


def criar_cliente(token: str, vendedor: str, linha: tuple) -> None:
    """Cadastra um cliente com endereço e leva a negociação dele pelas etapas pedidas."""
    nome, telefone, origem, bairro, ambientes, valor, etapas = linha
    endereco = {
        "apelido": "Casa",
        "cep": "85851000",
        "logradouro": "Rua Exemplo",
        "numero": telefone[-2:],
        "bairro": bairro,
        "cidade": "Foz do Iguaçu",
        "uf": "PR",
    }
    cliente = chamar(
        "POST",
        "/clientes",
        {
            "nome": nome,
            "telefone": telefone,
            "origem": origem,
            "vendedor_id": vendedor,
            "endereco": endereco,
        },
        token,
    )
    negociacao = chamar(
        "POST",
        "/negociacoes",
        {
            "cliente_id": cliente["id"],
            "ambientes": ambientes,
            "valor_estimado": valor,
            "vendedor_id": vendedor,
        },
        token,
    )
    for etapa in etapas:
        corpo = {"etapa": etapa, **({"motivo": "preco"} if etapa == "perdido" else {})}
        chamar("POST", f"/negociacoes/{negociacao['id']}/etapa", corpo, token)


def main() -> None:
    """Confere o alvo, entra e semeia equipe, clientes e funil."""
    alvo = urllib.parse.urlparse(API)
    if alvo.scheme != "http" or alvo.hostname not in ("localhost", "127.0.0.1"):
        sys.exit("Só roda contra o ambiente local (localhost).")
    token = entrar()
    if chamar("GET", "/clientes", token=token)["total"]:
        sys.exit(
            "Já há clientes neste banco; nada foi criado. Use scripts/local.sh apagar para zerar."
        )
    ids = criar_equipe(token)
    for linha in CLIENTES:
        criar_cliente(token, ids["vendas"], linha)
    print(f"Criados {len(CLIENTES)} clientes com negociações e a equipe de teste.")
    print(f"Vendas: {EQUIPE[0][3]}  Marcenaria: {EQUIPE[1][3]}  Senha de ambos: {SENHA_EQUIPE}")


if __name__ == "__main__":
    main()
