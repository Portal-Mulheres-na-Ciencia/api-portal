# Imagem do banco: MySQL 8.4 com os scripts do projeto já dentro.
# Na primeira subida (banco vazio), o MySQL executa os scripts desta pasta em ordem alfabética.
# Os scripts são copiados no build, em vez de montados como volume, para funcionar em qualquer pasta do computador.
FROM mysql:8.4
COPY src/main/resources/db/schema.sql /docker-entrypoint-initdb.d/01-schema.sql
COPY src/main/resources/db/dados.sql /docker-entrypoint-initdb.d/02-dados.sql
