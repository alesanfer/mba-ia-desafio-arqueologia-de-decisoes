# Arqueologia de Decisões: Horalis

Reconstrução das decisões arquiteturais da Horalis (2019–2025) e do retrato da arquitetura atual, feita a partir do código, do histórico do git e dos rastros incompletos deixados pelo time. O trabalho foi conduzido com IA, e cada afirmação foi conferida contra as fontes.

> Enunciado original do desafio: [README do commit base `683762f`](https://github.com/alesanfer/mba-ia-desafio-arqueologia-de-decisoes/blob/683762f/README.md) (repositório base: [devfullcycle/mba-ia-desafio-arqueologia-de-decisoes](https://github.com/devfullcycle/mba-ia-desafio-arqueologia-de-decisoes)).

## Como navegar a entrega

Ordem sugerida de leitura:

1. **[docs/adrs/README.md](docs/adrs/README.md):** índice das 16 ADRs, com linha do tempo, grafo Mermaid das relações, pontos de Needs Input e divergência, e os 14 candidatos avaliados que **não** viraram ADR, cada um justificado pela regra dos 3 Es.
2. **ADRs em ordem**, de [ADR-001](docs/adrs/ADR-001-monolito-laravel-com-blade-renderizado-no-servidor.md) a [ADR-016](docs/adrs/ADR-016-whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md). Três delas valem como amostra do método:
   - [ADR-014](docs/adrs/ADR-014-schema-unico-com-tenant-id-e-escopo-global.md): divergência entre fontes;
   - [ADR-010](docs/adrs/ADR-010-migracao-da-vps-para-a-aws.md): decisão quase toda em Needs Input;
   - [ADR-015](docs/adrs/ADR-015-busca-de-pacientes-com-scout-e-meilisearch.md): decisão rejeitada.
3. **[docs/HLD.md](docs/HLD.md):** a Horalis no HEAD. Objetivo técnico, arquitetura, componentes, fluxos, modelo de dados, interfaces, escalabilidade, segurança, observabilidade e riscos, com links para as ADRs vigentes.
4. **[docs/c4/](docs/c4/):**
   - [horalis-c1.puml](docs/c4/horalis-c1.puml): contexto;
   - [horalis-c2.puml](docs/c4/horalis-c2.puml): containers, com a tecnologia de cada relação;
   - [horalis-c3.puml](docs/c4/horalis-c3.puml): componentes da aplicação Laravel.
5. **[docs/adrs/_mapeamento.md](docs/adrs/_mapeamento.md):** artefato intermediário com as fontes lidas, a linha do tempo bruta commit × rastro e o registro dos erros da IA.
6. **[docs/adrs/_verificar.sh](docs/adrs/_verificar.sh):** script que repete as checagens do avaliador.

Para conferir tudo:

```bash
bash docs/adrs/_verificar.sh     # restrições, ADRs, hashes, caminhos, relações, índice e C4
java -jar plantuml.jar -checkonly "docs/c4/*.puml"
```

## Ferramentas de IA e o papel de cada uma

| Ferramenta | Papel |
|---|---|
| **Claude Code** (CLI, modelo Claude Opus) | Ferramenta principal. Leu o enunciado, os rastros, o `git log` completo, os diffs dos commits e o código no HEAD. Propôs o plano, o mapeamento de decisões e os rascunhos de ADRs, HLD e C4. Escreveu o script de verificação e rodou as checagens. |
| **Plugins do curso** (`adrs-management` e `diagrams-generator`, do [claude-mkt-place](https://github.com/devfullcycle/claude-mkt-place)) | Instalados, mas **não usados para gerar a entrega**. O enunciado avisa que o gerador de ADRs sai fora do formato pedido (status traduzidos, outro formato de data, sem citar commits) e que o gerador de C4 parte de um FDD, que este repositório não tem. Em vez de corrigir a saída deles, a geração foi feita direto no Claude Code, com as regras do desafio no prompt. O fluxo de trabalho segue as mesmas fases do curso (mapear → identificar → gerar → linkar), e o papel do FDD ficou com o HLD, escrito antes do C4. |
| **PlantUML 1.2026.10 + Java 25 (SDKMAN)** | Não é IA. Validou os diagramas com o mesmo `-checkonly` do avaliador, rodado logo depois do primeiro nível, e renderizou PNGs para conferência visual. |
| **Script `_verificar.sh`** | Não é IA. Foi escrito com a IA para **não depender da palavra dela**: verifica se cada hash existe (`git cat-file -e`), se cada caminho citado tem histórico na main, a ordem das datas, a reciprocidade de supersedes/amends e se as setas do Mermaid batem com os metadados. |

## Como o trabalho foi organizado

1. **Enunciado → plano.** A IA leu o PRD e propôs um plano em fases, já com uma tabela candidata de decisões. Antes de qualquer escrita, o plano apontou dois riscos eliminatórios: um `.gitignore` modificado localmente, que violaria a restrição de "nada muda fora das pastas", e a falta de Java/PlantUML. O plano ficou numa pasta local ignorada pelo git (via `.git/info/exclude`) para não sujar o diff.
2. **Pré-requisitos.** Java pelo SDKMAN, o `plantuml.jar` da release oficial e os plugins do curso em escopo de usuário. O escopo de projeto criaria `.claude/settings.json` no repositório.
3. **Rastros primeiro, na ordem cronológica.** Primeiro o `contexto/LEIA-ME.md`, que avisa que o material é incompleto e escrito de memória. Depois `docs/ARQUITETURA.md`, a ata do kickoff, o #arquitetura, o #geral, o e-mail da DPO, o postmortem e a ata de tenancy. Daí saiu a hipótese de "o porquê" de cada decisão.
4. **Histórico do git.** O `git log --reverse` completo (156 commits) e `git show --stat`/`git show` dos commits citados pelos rastros ou que mexem em estrutura (compose, config, dependências, pastas). Daí saíram "o quê" e "quando", e as **datas e janelas** de cada decisão.
5. **Código no HEAD.** Rotas, middlewares, tenancy, lembretes, jobs, comandos, configs, migrations e Docker. Daí saiu o que está **vigente** hoje: o que o HLD e o C4 retratam e o que as ADRs citam como "vigente no HEAD".
6. **Mapeamento** ([_mapeamento.md](docs/adrs/_mapeamento.md)): tabela commit × rastro, com a escolha de quais decisões passam pelos 3 Es.
7. **ADRs**, uma por decisão, sempre com o script rodando depois. Em seguida o **índice**, com o diagrama gerado a partir das relações dos metadados.
8. **HLD** a partir do código, separando o que o repositório prova (ambiente de desenvolvimento) do que só os rastros descrevem (produção na AWS, retrato de 2022).
9. **C4**, com C1, C2 e C3 derivados do HLD. O `-checkonly` rodou assim que o primeiro nível ficou pronto, e os PNGs foram conferidos visualmente.
10. **README** e verificação final.

## Prompts usados

Prompt de abertura, sobre o PRD:

```text
Analise esse PRD e crie um plano de implementação.
```

Os três prompts seguintes consolidam as regras do plano que guiaram a escrita das ADRs, do HLD/C4 e da verificação.

Prompt de regras para a escrita das ADRs, adaptado ao formato exigido no desafio:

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

Prompt para o HLD e o C4. Ele substitui o FDD que o gerador de C4 espera:

```text
Escreva docs/HLD.md com a Horalis como está no HEAD, conferida no código, não no docs/ARQUITETURA.md.
Seções: objetivo técnico, arquitetura geral, componentes, fluxo de requisição, modelo de dados,
interfaces públicas, escalabilidade, segurança, observabilidade, riscos. Separe o que o repositório
prova do que só os rastros dizem (produção). Linke a ADR vigente de cada escolha.
Depois gere docs/c4/horalis-c1|c2|c3.puml com !include <C4/...>, usando o HLD como fonte:
nada que deixou de existir (schemas por clínica, e-mail, mailhog, VPS, disco local, Meilisearch),
todos os containers do docker-compose no C2 e tecnologia/protocolo em toda relação do C2.
```

Prompt de verificação, usado depois de cada lote:

```text
Antes de aceitar o texto, rode docs/adrs/_verificar.sh e procure, entre crases,
qualquer trecho com "/" que não tenha histórico no git. Para cada afirmação sobre
"quando" ou "desde quando", confirme com git log -S ou git show.
```

## Erros da IA que foram pegos

1. **Decisão inventada a partir de um commit de limpeza.** No plano, a IA propôs a ADR "Remoção do e-mail como canal de lembrete", com Needs Input, porque o commit `5b4aca3` (2023-12-05) não tinha rastro. **Evidência que denunciou:** os diffs de `ecca671` (2020-03-16), em que o padrão de `config/lembretes.php` passa de `email` para `sms`, e de `16d93d2` (2023-09-12), em que `lembretes.canal` vira `'canais' => ['whatsapp', 'sms']` e o `AppServiceProvider` deixa de referenciar o `EmailCanal`. O `5b4aca3` só apagou código inalcançável. **Correção:** o item foi para a lista de descartados ("não evidente como decisão"), e a vaga ficou com o PostgreSQL ([ADR-002](docs/adrs/ADR-002-postgresql-como-banco-de-dados.md)), uma decisão real cujo motivo nenhuma fonte explica.
2. **Causalidade sem prova.** O plano dizia que a remoção do mailhog (`9ca4b39`) era "consequência" da remoção do e-mail. **Evidência:** o diff só troca `MAIL_MAILER=smtp` por `log` e tira o serviço do compose, e nenhuma fonte liga as duas coisas. **Correção:** a justificativa no índice descreve só o que o diff mostra.
3. **Data errada para a origem de um componente.** No rascunho da ADR-011, a IA escreveu que o S3 local `adobe/s3mock` existia "desde `989d7cc`", o commit que só fixou tags de imagens. **Evidência:** `git log -S's3mock' -- docker-compose.yml` apontou `23ac85a` (2025-07-08), em que o s3mock substituiu o MinIO e o contêiner `s3-bucket`. **Correção:** a ADR cita `23ac85a` e descreve a troca.
4. **Citações que o avaliador leria como caminhos inexistentes.** O rascunho tinha, entre crases, nomes de pacotes (`laravel/sanctum`, `tymon/jwt-auth`, `adobe/s3mock`) e a pasta `storage/app/anexos`, que nunca foi versionada. **Evidência:** o `_verificar.sh` acusou "caminho sem histórico na main" para os quatro. **Correção:** os trechos foram reescritos sem formato de caminho, e uma varredura extra procurou qualquer outro trecho com "/" sem histórico.
5. **Ordem cronológica quebrada.** A primeira data sugerida para o PostgreSQL foi 2019-04-01, a do commit inicial. Isso colocaria a decisão antes da ADR-001 (2019-04-02) com número maior, quebrando a regra de numeração por data. **Evidência:** a ata do kickoff de 2019-04-02 registra "Banco: Postgres (o Rafael já deixou configurado)", data que também cai na janela da decisão. **Correção:** a ADR usa a data da ata e cita o commit de 04-01 como prova de que a configuração era anterior.

Também ficou de fora uma tentação recorrente: dar "economia no RDS" como motivo da unificação de schemas. Essa frase aparece no #geral em 2023, mas a ata da decisão de 2022 diz explicitamente o contrário. A [ADR-014](docs/adrs/ADR-014-schema-unico-com-tenant-id-e-escopo-global.md) registra a divergência e adota a ata.

## Restrições respeitadas

- Só mudaram `README.md`, `docs/adrs/`, `docs/HLD.md` e `docs/c4/`. Código, configuração, testes e rastros ficaram como estavam. Problemas encontrados nas fontes foram registrados nas ADRs (Needs Input, divergências) ou nos riscos do HLD.
- O histórico do repositório base está intacto: os commits deste trabalho entram por cima de `683762f`, sem rebase, squash ou force push.
