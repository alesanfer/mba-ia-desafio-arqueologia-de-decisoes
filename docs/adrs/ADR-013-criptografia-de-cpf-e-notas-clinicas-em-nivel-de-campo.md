# ADR-013: Criptografia de CPF e notas clínicas em nível de campo, com hash para busca

- **Status:** Accepted
- **Data:** 2022-05-04
- **Decisores:** Rafael Lima, por orientação de Paula Mendes (DPO)
- **Relações:**
  - relates to [ADR-014](ADR-014-schema-unico-com-tenant-id-e-escopo-global.md)

## Contexto e problema

Depois do incidente de 2022-04-12, o time avaliava deixar de separar as clínicas por schema e consultou a DPO. A resposta, em 2022-05-03, foi que unificar "não é proibido, mas muda o nível de proteção que hoje vem 'de graça' pela separação". A orientação dela: se os dados forem unificados, notas clínicas (dado de saúde) e CPF devem ser gravados já criptografados pela aplicação, campo a campo.

A recepção busca paciente por CPF "o tempo todo", e o CPF criptografado não pode ser pesquisado diretamente.

## Opções consideradas

1. Confiar só na criptografia em repouso do banco gerenciado, já ativada na AWS. A DPO considerou insuficiente: ela "protege contra outro tipo de risco (alguém levar o disco ou um backup)", mas não contra acesso pela aplicação, consultas mal escritas ou quem tem acesso ao banco.
2. Criptografia de `cpf` e `notas_clinicas` pela aplicação, mais uma "impressão digital" do CPF (hash com chave) para a busca, com a chave guardada fora do banco.
3. Fazer a unificação e "criptografar depois". A DPO não recomendou.

## Decisão

Opção 2, aceita pelo Rafael em 2022-05-04: "Vamos fazer a criptografia de CPF e notas clínicas antes de qualquer unificação, com o hash para a busca por CPF do jeito que você descreveu". A ata de 2022-05-20 detalha: `cpf` e `notas_clinicas` com o cast `encrypted` do Laravel, coluna `cpf_hash` (HMAC-SHA256 com chave própria) e conversão dos dados existentes.

Implementação:

- `1be1d22` (2022-05-10): casts `encrypted` e CPF como `text`;
- `98ff77d` (2022-05-12): `app/Criptografia/HashCpf.php`, coluna `cpf_hash` e busca por CPF;
- `1896d92` (2022-05-17): comando `pacientes:criptografar`;
- `0b019de`: testes.

## Consequências

### Positivas

- Quem consulta a tabela diretamente vê só texto cifrado em `cpf` e `notas_clinicas`.
- A busca por CPF continua funcionando pelo `cpf_hash`, recalculado ao salvar o paciente (`app/Models/Paciente.php`).
- Era a condição para a unificação de schemas ([ADR-014](ADR-014-schema-unico-com-tenant-id-e-escopo-global.md)).

### Negativas

- Não é possível buscar por parte do CPF nem ordenar por ele, e notas clínicas não são pesquisáveis no banco.
- Duas chaves para guardar e girar: a `APP_KEY`, usada pelo cast `encrypted`, e a chave do HMAC (`config/app.php`, `cpf_hash_key`). A perda de qualquer uma torna os dados ilegíveis ou a busca inútil.
- **Needs Input:** as fontes não dizem onde as chaves ficam guardadas em produção, nem se existe procedimento de rotação. A DPO pediu que a chave do hash ficasse "separada do banco".

## Evidências

- Rastro: `contexto/emails/2022-05-03-dpo-criptografia.md` (orientação de 2022-05-03 e aceite de 2022-05-04).
- Rastro: `contexto/atas/2022-05-20-reuniao-tenancy.md`, seção "Condição para a migração".
- Commits: `1be1d22`, `98ff77d`, `1896d92`, `0b019de`.
- Arquivos: `app/Criptografia/HashCpf.php`, `app/Models/Paciente.php`, `app/Models/Agendamento.php`, `app/Console/Commands/CriptografarDadosPacientes.php`, `database/migrations/2022_05_12_110000_add_cpf_hash_to_pacientes_table.php`.
