# ADR-015: Busca de pacientes com Laravel Scout e Meilisearch

- **Status:** Rejected
- **Data:** 2023-06-06
- **Decisores:** Rafael Lima, Marcos Teixeira, Thiago Fonseca
- **Relações:**
  - relates to [ADR-002](ADR-002-postgresql-como-banco-de-dados.md)

## Contexto e problema

As clínicas grandes reclamavam da busca de pacientes: "se a recepção digita o nome com erro ou sem acento não acha" (Marcos, #geral 2023-05-09). Marcos e Thiago propuseram testar um buscador tolerante a erros de digitação. O Rafael autorizou como teste: "duas semanas e a gente decide".

## Opções consideradas

1. Laravel Scout + Meilisearch, num contêiner ao lado do worker.
2. Manter a busca no banco (PostgreSQL, [ADR-002](ADR-002-postgresql-como-banco-de-dados.md)) e melhorar o filtro por nome, se precisar.

## Decisão

**Rejeitada** a opção 1, depois do teste. Resultado apresentado em 2023-06-06: "não compensou. é mais um serviço pra manter (índice, reindexação quando falha, backup, alerta), e pro volume atual a diferença foi pequena" (Marcos). O Thiago completou: "a maior clínica tem uns 30 mil pacientes. a busca de hoje no banco dá conta". O Rafael aprovou: "era pra isso que servia o teste. pode reverter".

Durante o teste, um reinício do Meilisearch perdeu atualizações do índice, e paciente novo não aparecia na busca (#geral, 2023-05-24).

O POC entrou em `a08461f` (Scout), `0494bd3` (Meilisearch no compose) e `8629f57` (indexação). Os três foram revertidos em 2023-06-06: `a9de541`, `307e564` e `c99efbb`.

## Consequências

### Positivas

- Nenhum serviço novo para operar. A busca continua no banco (`app/Http/Controllers/PacienteController.php`), e a de CPF usa o hash da [ADR-013](ADR-013-criptografia-de-cpf-e-notas-clinicas-em-nivel-de-campo.md).

### Negativas

- O problema original continua: nome com erro de digitação ou sem acento pode não ser encontrado.
- **Needs Input:** as fontes não dizem se a "melhoria do filtro por nome" sugerida pelo Thiago foi feita, nem quais números o teste produziu.

## Evidências

- Rastro: `contexto/slack/geral.md`, 2023-05-09, 2023-05-18, 2023-05-24, 2023-06-06 e 2023-06-07.
- Commits: `a08461f`, `0494bd3`, `8629f57`, `a9de541`, `307e564`, `c99efbb`.
- Arquivos: `config/scout.php` (criado em `a08461f`, removido no revert), `app/Http/Controllers/PacienteController.php`, `docker-compose.yml`.
