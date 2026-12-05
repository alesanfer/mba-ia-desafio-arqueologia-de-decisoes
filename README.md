# Arqueologia de Decisões: Horalis

Reconstrução das decisões arquiteturais da Horalis (2019–2025) e do retrato da arquitetura atual, a partir do código, do histórico do git e dos rastros deixados pelo time. O trabalho foi conduzido com IA, e cada afirmação foi conferida nas fontes antes de entrar na entrega.

> Enunciado original: [README do commit base `683762f`](https://github.com/alesanfer/mba-ia-desafio-arqueologia-de-decisoes/blob/683762f/README.md).

## Ferramentas de IA e para que foram usadas

**Claude Code** (CLI, modelo Claude Opus), a ferramenta principal, usado para:

- ler o enunciado e propor o plano de trabalho;
- percorrer os rastros (`contexto/`, `docs/ARQUITETURA.md`, `docs/postmortems/`), o `git log` completo, os diffs dos commits e o código no HEAD;
- montar o mapeamento commit × rastro e escrever os rascunhos das ADRs, do índice, do HLD e dos diagramas C4;
- escrever o script [`_verificar.sh`](docs/adrs/_verificar.sh), que confere as afirmações da IA de forma mecânica: se os hashes existem, se os caminhos têm histórico na main, a ordem das datas, a reciprocidade das relações e se o Mermaid bate com os metadados;
- validar os diagramas com o PlantUML (`-checkonly`) e renderizá-los para conferência visual.

## Como a investigação foi organizada

1. **Plano.** A partir do enunciado, a IA propôs as fases do trabalho e uma primeira lista de decisões candidatas.
2. **Rastros, em ordem cronológica.** Primeiro o `contexto/LEIA-ME.md`, que avisa que o material é incompleto e escrito de memória. Depois o `docs/ARQUITETURA.md`, a ata do kickoff, o #arquitetura, o #geral, o e-mail da DPO, o postmortem e a ata de tenancy. Daqui saiu o **porquê** de cada decisão, quando havia.
3. **Histórico do git.** `git log --reverse` dos 156 commits, mais `git show` dos commits citados nos rastros ou que mexem em estrutura (compose, configs, dependências, pastas). Daqui saíram **o quê e quando**, e por isso as datas e janelas de cada decisão.
4. **Código no HEAD.** Rotas, middlewares, tenancy, lembretes, jobs, comandos, configs, migrations e Docker. Daqui saiu **o que está vigente**.
5. **Mapeamento** ([_mapeamento.md](docs/adrs/_mapeamento.md)): cruzamento commit × rastro e triagem pela regra dos 3 Es.
6. **Produção:** primeiro as ADRs, com o script rodando a cada lote; depois o índice; depois o HLD, escrito a partir do código; por fim o C4, derivado do HLD e validado assim que o primeiro nível ficou pronto.

## Prompts escritos e adaptados

Abertura do trabalho:

```text
Analise esse enunciado e crie um plano de implementação.
```

Regras para a escrita das ADRs:

```text
Escreva uma ADR por decisão, em MADR e em português, em docs/adrs/ADR-NNN-titulo-em-kebab-case.md.
Metadados: **Status:** (Proposed|Accepted|Rejected|Deprecated|Superseded, em inglês),
**Data:** AAAA-MM-DD (a data da decisão, que precisa ser a de um commit ou de um rastro citado na ADR)
e relações com os termos exatos supersedes / superseded by / amends / amended by / depends on / relates to, com link.
Seções: Contexto e problema, Opções consideradas, Decisão, Consequências (### Positivas, ### Negativas), Evidências.
Regra principal: todo motivo, alternativa ou consequência precisa citar de onde saiu
(arquivo do rastro + data da mensagem, ou hash do commit). O que as fontes não respondem
vira "**Needs Input:**" dizendo o que falta saber. Não preencha lacunas com o que parece razoável.
Se duas fontes discordarem sobre o motivo, crie a seção "Divergência entre fontes",
diga qual fonte foi adotada e por quê. Nada de opinião sobre a decisão: riscos vão para o HLD.
Cite só hashes que existem (git cat-file -e) e caminhos com histórico na main.
```

HLD e C4, com o HLD servindo de base para os diagramas:

```text
Escreva docs/HLD.md com a Horalis como está no HEAD, conferida no código, não no docs/ARQUITETURA.md.
Seções: objetivo técnico, arquitetura geral, componentes, fluxo de requisição, modelo de dados,
interfaces públicas, escalabilidade, segurança, observabilidade, riscos. Separe o que o repositório
prova do que só os rastros dizem (produção). Linke a ADR vigente de cada escolha.
Depois gere docs/c4/horalis-c1|c2|c3.puml com !include <C4/...>, usando o HLD como fonte:
nada que deixou de existir (schemas por clínica, e-mail, mailhog, VPS, disco local, Meilisearch),
todos os containers do docker-compose no C2 e tecnologia/protocolo em toda relação do C2.
```

Conferência depois de cada lote:

```text
Antes de aceitar o texto, rode docs/adrs/_verificar.sh e procure, entre crases,
qualquer trecho com "/" que não tenha histórico no git. Para cada afirmação sobre
"quando" ou "desde quando", confirme com git log -S ou git show.
```

## Quando a IA errou

1. **Decisão inventada a partir de um commit de limpeza.**
   - **Erro:** a IA propôs a ADR "Remoção do e-mail como canal de lembrete", com Needs Input, porque o commit `5b4aca3` (2023-12-05) não tinha rastro.
   - **Evidência:** os diffs de `ecca671`, em que o padrão de `config/lembretes.php` passa de `email` para `sms`, e de `16d93d2`, em que a config vira `'canais' => ['whatsapp', 'sms']` e o `EmailCanal` deixa de ser referenciado. O `5b4aca3` só apagou código inalcançável.
   - **Correção:** o item foi para os descartados no índice, e a vaga ficou com o PostgreSQL ([ADR-002](docs/adrs/ADR-002-postgresql-como-banco-de-dados.md)).
2. **Causalidade sem prova.**
   - **Erro:** a IA afirmou que a remoção do mailhog (`9ca4b39`) era consequência da remoção do e-mail.
   - **Evidência:** o diff só troca `MAIL_MAILER=smtp` por `log`, e nenhuma fonte liga uma coisa à outra.
   - **Correção:** a justificativa descreve só o que o diff mostra.
3. **Data errada para a origem de um componente.**
   - **Erro:** a IA escreveu que o S3 local s3mock existia "desde `989d7cc`", um commit que só fixou tags de imagens.
   - **Evidência:** `git log -S's3mock' -- docker-compose.yml` apontou `23ac85a` (2025-07-08), em que o s3mock substituiu o MinIO.
   - **Correção:** a [ADR-011](docs/adrs/ADR-011-anexos-no-s3-com-url-pre-assinada.md) cita `23ac85a`.
4. **Citações lidas como caminhos inexistentes.**
   - **Erro:** a IA pôs entre crases nomes de pacotes do Composer e a pasta de anexos em disco, que nunca foi versionada.
   - **Evidência:** o `_verificar.sh` acusou "caminho sem histórico na main" para os quatro trechos.
   - **Correção:** os trechos foram reescritos sem formato de caminho.
5. **Ordem cronológica quebrada.**
   - **Erro:** a IA sugeriu datar a ADR do PostgreSQL em 2019-04-01, a data do commit inicial, o que a colocaria antes da ADR-001 (2019-04-02).
   - **Evidência:** a ata do kickoff, de 2019-04-02, registra o Postgres já configurado.
   - **Correção:** a ADR usa a data da ata e cita o commit de 04-01 como evidência.

## Como navegar a entrega

Ordem sugerida de leitura:

1. **[docs/adrs/README.md](docs/adrs/README.md):** índice das ADRs, com linha do tempo, grafo de relações e candidatos que não viraram ADR, justificados pelos 3 Es.
2. **ADRs**, de [ADR-001](docs/adrs/ADR-001-monolito-laravel-com-blade-renderizado-no-servidor.md) a [ADR-016](docs/adrs/ADR-016-whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md). Três delas valem como amostra:
   - [ADR-014](docs/adrs/ADR-014-schema-unico-com-tenant-id-e-escopo-global.md): divergência entre fontes;
   - [ADR-010](docs/adrs/ADR-010-migracao-da-vps-para-a-aws.md): Needs Input;
   - [ADR-015](docs/adrs/ADR-015-busca-de-pacientes-com-scout-e-meilisearch.md): decisão rejeitada.
3. **[docs/HLD.md](docs/HLD.md):** a Horalis como está hoje.
4. **[docs/c4/](docs/c4/):** [C1 contexto](docs/c4/horalis-c1.puml), [C2 containers](docs/c4/horalis-c2.puml) e [C3 componentes](docs/c4/horalis-c3.puml).
5. **Apoio:** [docs/adrs/_mapeamento.md](docs/adrs/_mapeamento.md) (levantamento intermediário) e [docs/adrs/_verificar.sh](docs/adrs/_verificar.sh) (`bash docs/adrs/_verificar.sh` confere a entrega).
