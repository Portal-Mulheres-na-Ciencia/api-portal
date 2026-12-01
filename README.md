# Portal Mulheres na Ciência — API

API REST do **Portal Mulheres na Ciência**, trabalho interdisciplinar do IFMG Campus Sabará.

O portal reúne a trajetória, as contribuições e os prêmios de cientistas brasileiras e de outros países.
Esta API guarda os dados no MySQL e atende o site (repositório
[web-portal](https://github.com/Portal-Mulheres-na-Ciencia/web-portal)):

- **Parte pública:** catálogo de cientistas, perfil de cada uma, áreas de atuação e envio de sugestões.
- **Área da equipe (exige login):** cadastro, edição e exclusão de cientistas, cadastro de prêmios e avaliação
  das sugestões enviadas pelos visitantes.

## Tecnologias

| Tecnologia | Uso |
|---|---|
| Java 21 | Linguagem |
| Spring Boot 4.1 | Base da aplicação (API REST) |
| Spring Data JPA | Acesso ao banco |
| Spring Security | Login da equipe, sessão e proteção CSRF |
| Bean Validation | Regras dos formulários, com mensagens em português |
| MySQL 8.4 | Banco de dados |
| H2 | Banco em memória usado só nos testes |
| Maven (wrapper `mvnw`) | Compilação e testes |
| Docker Compose | Ambiente de teste completo (banco, API e site) |

## Como rodar com Docker (recomendado)

Sobe o banco com os dados de exemplo, a API e o site com um comando. É preciso ter o
[Docker Desktop](https://www.docker.com/products/docker-desktop/) (ou Docker Engine com o plugin Compose).

Os dois repositórios precisam ficar **lado a lado** na mesma pasta:

```
projetos/
├── api-portal/    ← este repositório (tem o docker-compose.yml)
└── web-portal/    ← repositório do site
```

```bash
git clone -b develop https://github.com/Portal-Mulheres-na-Ciencia/api-portal.git
git clone -b develop https://github.com/Portal-Mulheres-na-Ciencia/web-portal.git
cd api-portal
docker compose up --build
```

Use `-b develop` porque a branch `main` ainda não tem o código: ela só recebe a versão de entrega.

Quando aparecer `Started PortalMulheresNaCienciaApplication` no log, abra:

| Endereço | O que é |
|---|---|
| http://localhost:4200 | Site |
| http://localhost:4200/admin | Área da equipe (login de teste: `equipe@portal.local` / `ciencia2026`) |
| http://localhost:8080/cientistas | API (resposta em JSON) |

O login de teste e a senha do banco valem **só para o ambiente de teste local**.
Detalhes, comandos úteis e problemas comuns: [docs/AMBIENTE.md](docs/AMBIENTE.md).

## Como rodar sem Docker

Precisa ter o JDK 21 e o MySQL 8.4 instalados.

**1. Crie o banco** com os scripts de `src/main/resources/db/` (comandos para cada terminal em
[docs/BANCO.md](docs/BANCO.md)). No Linux, macOS ou Git Bash:

```bash
mysql -u root -p < src/main/resources/db/schema.sql
mysql -u root -p < src/main/resources/db/dados.sql
```

**2. Defina as variáveis de ambiente.** A senha nunca fica no código nem no `application.properties`.

| Variável | Para que serve | Padrão |
|---|---|---|
| `DB_URL` | Endereço do banco | `jdbc:mysql://localhost:3306/portal_mulheres` |
| `DB_USER` | Usuário do MySQL | `root` |
| `DB_PASSWORD` | Senha do MySQL | vazio |
| `ADMIN_EMAIL` | E-mail da primeira conta da equipe | vazio (a conta não é criada) |
| `ADMIN_SENHA` | Senha da primeira conta da equipe | vazio (a conta não é criada) |
| `ADMIN_NOME` | Nome da primeira conta da equipe (opcional) | `Equipe do Portal` |
| `CORS_ORIGENS` | Endereços do site que podem chamar a API, separados por vírgula | `http://localhost:4200` |

A primeira conta da equipe só é criada quando a tabela `usuario` está vazia.

**3. Rode a API.** No Linux, macOS ou Git Bash:

```bash
DB_PASSWORD=sua_senha ADMIN_EMAIL=voce@exemplo.com ADMIN_SENHA=uma_senha ./mvnw spring-boot:run
```

No Windows (PowerShell):

```powershell
$env:DB_PASSWORD="sua_senha"; $env:ADMIN_EMAIL="voce@exemplo.com"; $env:ADMIN_SENHA="uma_senha"; .\mvnw.cmd spring-boot:run
```

A API fica em `http://localhost:8080`. Para o site, rode o `web-portal` com `npm start`: ele repassa as chamadas
de `/api` para a porta 8080.

## Como rodar os testes

```bash
./mvnw test
```

No Windows (PowerShell): `.\mvnw.cmd test`

Os testes usam um banco H2 em memória (`src/test/resources/application.properties`), então rodam sem MySQL.
São 48 testes: serviços, repositórios, endpoints públicos, login e área da equipe.

## Endpoints

| Método | Rota | Acesso | Descrição |
|---|---|---|---|
| `GET` | `/cientistas` | Público | Lista resumida das cientistas (Catálogo) |
| `GET` | `/cientistas/{id}` | Público | Dados completos de uma cientista (Perfil) |
| `GET` | `/areas` | Público | Áreas de atuação com o total de cientistas |
| `POST` | `/sugestoes` | Público | Envia a sugestão de uma nova cientista |
| `POST` | `/auth/login` | Público | Entra na área da equipe |
| `GET` | `/auth/eu` | Equipe | Mostra quem está logado |
| `POST` | `/auth/logout` | Equipe | Sai da área da equipe |
| `POST` | `/admin/cientistas` | Equipe | Cadastra uma cientista |
| `PUT` | `/admin/cientistas/{id}` | Equipe | Edita uma cientista |
| `DELETE` | `/admin/cientistas/{id}` | Equipe | Exclui uma cientista |
| `GET` | `/admin/premios` | Equipe | Lista os prêmios cadastrados |
| `POST` | `/admin/premios` | Equipe | Cadastra um prêmio |
| `GET` | `/admin/sugestoes` | Equipe | Lista as sugestões (filtro opcional `?status=`) |
| `PATCH` | `/admin/sugestoes/{id}` | Equipe | Aprova ou recusa uma sugestão |

Corpo, respostas e erros de cada rota: [docs/API.md](docs/API.md).

## Estrutura de pastas

O código fica em `src/main/java/IFMG/CiencialDelas/PortalMulheresNaCiencia/`, separado em camadas:

| Pasta | O que tem |
|---|---|
| `controle/` | Controllers: recebem as requisições HTTP e devolvem as respostas |
| `servico/` | Regras de negócio (montar o perfil, cadastrar cientista, avaliar sugestão...) |
| `repositorio/` | Interfaces do Spring Data JPA que consultam o banco |
| `entidade/` | Classes ligadas às tabelas do banco |
| `dto/` | Formatos de entrada e saída do JSON, com as regras de validação |
| `config/` | Segurança, login, CORS e criação da primeira conta da equipe |
| `erro/` | Formato único das respostas de erro e o tratamento das exceções |

Outros arquivos importantes:

| Caminho | O que é |
|---|---|
| `src/main/resources/db/schema.sql` | Cria o banco e as tabelas |
| `src/main/resources/db/dados.sql` | Dados de exemplo |
| `src/main/resources/application.properties` | Configuração (lê as variáveis de ambiente) |
| `src/test/` | Testes automatizados |
| `Dockerfile` e `docker-compose.yml` | Imagem da API e ambiente de teste completo |

## Documentação

| Documento | Conteúdo |
|---|---|
| [docs/API.md](docs/API.md) | Todas as rotas, com exemplos de JSON, regras de validação e erros; segurança |
| [docs/BANCO.md](docs/BANCO.md) | Tabelas, relações, ajustes em relação ao modelo entregue e como criar o banco |
| [docs/AMBIENTE.md](docs/AMBIENTE.md) | Ambiente de teste com Docker |

## Estratégia de branches

| Branch | Finalidade |
|---|---|
| `main` | Versão de entrega |
| `develop` | Integração do trabalho da equipe |
| `feature/*` | Novas funcionalidades (criada a partir da `develop`) |
| `bugfix/*` | Correção de erros (criada a partir da `develop`) |

Regras:

- Ninguém faz push direto na `main` nem na `develop`.
- Toda mudança entra por Pull Request, que é revisado por outra pessoa da equipe antes do merge.
- O merge é feito com a opção **"Create a merge commit"**, para manter o histórico de cada branch.

## Equipe

Arthur Vieira, Cleber Borges, Davi Vinicius, Enzo Theodoro, Guilherme Rodrigues e Jonathan Santos.
