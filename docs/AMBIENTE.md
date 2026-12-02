# Ambiente de teste (Docker)

Sobe o sistema completo com um comando: banco MySQL com os dados de exemplo, API e site.

## O que é preciso

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (Windows/macOS) ou Docker Engine com o plugin Compose (Linux).
- Os dois repositórios **lado a lado** na mesma pasta:

```
projetos/
├── api-portal/    ← este repositório (tem o docker-compose.yml)
└── web-portal/    ← repositório do site
```

```bash
git clone -b develop https://github.com/Portal-Mulheres-na-Ciencia/api-portal.git
git clone -b develop https://github.com/Portal-Mulheres-na-Ciencia/web-portal.git
```

Use `-b develop` porque a branch `main` ainda não tem o código: ela só recebe a versão de entrega.

## Como subir

```bash
cd api-portal
docker compose up --build
```

A primeira vez demora alguns minutos (baixa as imagens e compila a API e o site). Quando aparecer
`Started PortalMulheresNaCienciaApplication`, abra:

| Endereço | O que é |
|---|---|
| http://localhost:4200 | Site |
| http://localhost:4200/admin | Área da equipe |
| http://localhost:8080/cientistas | API (resposta em JSON) |
| `localhost:3306` | Banco MySQL (usuário `root`, senha `portal_teste`) |

O site acessa a API pelo próprio endereço (`/api/...`): o nginx do container do site repassa as chamadas.

## Login de teste da área da equipe

| Campo | Valor |
|---|---|
| Endereço | http://localhost:4200/admin |
| E-mail | `equipe@portal.local` |
| Senha | `ciencia2026` |

Esse login e a senha `portal_teste` do banco valem **só para este ambiente de teste local**. Não use esses valores em
nenhum outro lugar.

A conta é criada pela API na primeira subida, quando a tabela `usuario` ainda está vazia, a partir das variáveis
`ADMIN_EMAIL` e `ADMIN_SENHA` do `docker-compose.yml`. A senha é gravada criptografada (BCrypt).

## Trocar as senhas de teste

Crie um arquivo `.env` ao lado do `docker-compose.yml` (o `.env` não vai para o Git):

```
DB_PASSWORD=outra_senha_do_banco
ADMIN_EMAIL=voce@exemplo.com
ADMIN_SENHA=outra_senha_da_equipe
```

Depois rode `docker compose down -v` e suba de novo. Sem apagar o volume, o banco continua com a senha antiga e a conta da
equipe não é recriada (ela só é criada com a tabela `usuario` vazia).

## Comandos úteis

| Comando | O que faz |
|---|---|
| `docker compose up --build -d` | Sobe tudo em segundo plano |
| `docker compose ps` | Mostra se os três serviços estão rodando (o banco aparece como `healthy` quando está pronto) |
| `docker compose logs -f api` | Acompanha o log da API |
| `docker compose down` | Para tudo (os dados do banco ficam guardados) |
| `docker compose down -v` | Para tudo **e apaga o banco**; na próxima subida, os scripts rodam de novo |

Para ver as sugestões gravadas no banco:

```bash
docker compose exec banco mysql -uroot -pportal_teste --default-character-set=utf8mb4 -e "SELECT id_sugestao_cientista, nome_cientista, status FROM portal_mulheres.sugestao_cientista;"
```

O `--default-character-set=utf8mb4` faz os acentos aparecerem corretos no terminal. Se você trocou a senha no `.env`,
use a nova senha depois do `-p`.

## Como funciona

| Serviço | Imagem | Detalhes |
|---|---|---|
| `banco` | `docker/banco.Dockerfile` (MySQL 8.4) | Os scripts `schema.sql` e `dados.sql` (`src/main/resources/db/`) são copiados para dentro da imagem no build e executados na primeira subida. Dados guardados no volume `dados-banco`. |
| `api` | `Dockerfile` deste repositório | Java 21; conecta ao banco pelas variáveis `DB_URL`, `DB_USER` e `DB_PASSWORD`. Só sobe depois que o banco está pronto. |
| `site` | `Dockerfile` do `web-portal` | Angular servido pelo nginx, que repassa `/api` para a API. |

### Quando o banco fica pronto

O `healthcheck` do banco conecta por TCP (`-h 127.0.0.1`) e consulta a tabela `cientista`. Enquanto o MySQL executa os
scripts da primeira subida, ele não aceita conexões de rede. Por isso o banco só aparece como pronto (`healthy`) depois que
os scripts terminaram e o servidor final subiu. A API espera esse momento (`depends_on` com `condition: service_healthy`).

Se mesmo assim a API cair ao iniciar (por exemplo, banco ainda indisponível), o Docker tenta de novo sozinho
(`restart: on-failure`).

### Fuso horário

O banco e a API usam o fuso `America/Sao_Paulo` (variável `TZ`). Assim, a data de cada sugestão é a data do Brasil, e não a
do horário universal.

### Os scripts só rodam com o banco vazio

O MySQL executa `schema.sql` e `dados.sql` apenas quando o volume `dados-banco` está vazio. Depois de mudar um dos scripts,
ou ao atualizar para uma versão com outra estrutura de banco, rode `docker compose down -v` e suba de novo com `docker compose up --build`.

## Problemas comuns

| Problema | Solução |
|---|---|
| `port is already allocated` | Outra aplicação usa a porta 3306, 8080 ou 4200. Pare o MySQL local, a API ou o `ng serve` e suba de novo. |
| Site abre, mas aparece "Não foi possível carregar os dados" | A API ainda está iniciando. Espere a mensagem `Started...` no log e clique em "Tentar novamente". |
| Mudei o `dados.sql` e nada mudou | Os scripts só rodam com o banco vazio e entram na imagem no build: `docker compose down -v` e depois `docker compose up --build`. |
| A API não sobe depois de atualizar o código | O banco guardado é de uma versão anterior. Rode `docker compose down -v` e suba de novo. |
| "E-mail ou senha incorretos." com o login de teste | A conta só é criada com a tabela `usuario` vazia. Se o banco foi criado com outros valores, rode `docker compose down -v`. |
| `unable to prepare context: path "../web-portal" not found` | Clone o `web-portal` na mesma pasta que o `api-portal`. |
