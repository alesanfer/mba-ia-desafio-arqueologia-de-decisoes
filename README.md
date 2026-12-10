# Arqueologia de Decisões: Horalis

Reconstrução das decisões arquiteturais da Horalis (2019–2025) e do retrato da arquitetura atual, a partir do código, do histórico do git e dos rastros deixados pelo time. O trabalho foi conduzido com IA, e cada afirmação foi conferida nas fontes antes de entrar na entrega.

> Enunciado original: [README do commit base `683762f`](https://github.com/alesanfer/mba-ia-desafio-arqueologia-de-decisoes/blob/683762f/README.md).

## Ferramentas de IA e para que foram usadas

**Claude Code** (no VS Code, modelo Claude Opus), a ferramenta principal, usado para:

- ler o enunciado e propor o plano de trabalho;
- percorrer os rastros (`contexto/`, `docs/ARQUITETURA.md`, `docs/postmortems/`), o `git log` completo, os diffs dos commits e o código no HEAD;
- montar o mapeamento commit × rastro e escrever os rascunhos das ADRs, do índice, do HLD e dos diagramas C4;
- escrever o script [`_verificar.sh`](docs/adrs/_verificar.sh), que confere as afirmações da IA de forma mecânica: se os hashes existem, se os caminhos têm histórico na main, a ordem das datas, a reciprocidade das relações e se o Mermaid bate com os metadados;
- validar os diagramas com o PlantUML (`-checkonly`) e renderizá-los para conferência visual.

## Como a investigação foi organizada

1. **Plano.** A partir do enunciado, a IA propôs as fases do trabalho e uma primeira lista de decisões candidatas.
2. **Rastros, em ordem cronológica.** Primeiro o `contexto/LEIA-ME.md`, que avisa que o material é incompleto e escrito de memória. Depois o `docs/ARQUITETURA.md`, a ata do kickoff, o #arquitetura, o #geral, o e-mail da DPO, o postmortem e a ata de tenancy. Daqui saiu o **porquê** de cada decisão, quando havia.
3. **Histórico do git.** `git log --reverse` dos 161 commits de abril de 2019 a novembro de 2025, mais `git show` dos commits citados nos rastros ou que mexem em estrutura (compose, configs, dependências, pastas). Daqui saíram **o quê e quando**, e por isso as datas e janelas de cada decisão.
4. **Código no HEAD.** Rotas, middlewares, tenancy, lembretes, jobs, comandos, configs, migrations e Docker. Daqui saiu **o que está vigente**.
5. **Mapeamento** ([_mapeamento.md](docs/adrs/_mapeamento.md)): cruzamento commit × rastro e triagem pela regra dos 3 Es.
6. **Produção:** primeiro as ADRs, com o script rodando a cada lote; depois o índice; depois o HLD, escrito a partir do código; por fim o C4, derivado do HLD e validado assim que o primeiro nível ficou pronto.

### Comandos usados na análise e na conferência

| Comando | Para que serviu |
|---|---|
| `git log --reverse --date=short --format='%h %ad %an \| %s'` | Linha do tempo completa dos commits, do mais antigo ao mais novo, com data e autor: base das datas das ADRs |
| `git show --stat <hash>` / `git show --name-status <hash>` | Quais arquivos um commit criou, alterou, renomeou ou apagou: revela mudanças de estrutura, como o schema por clínica e a remoção do deploy na VPS |
| `git show <hash> -- <arquivo>` | O diff de um arquivo num commit: prova o que mudou de fato, como o canal padrão de `email` para `sms` |
| `git show -s --format=%B <hash>` | Corpo da mensagem do commit: confirmou que só os reverts tinham descrição, então o porquê teria de vir dos rastros |
| `git log -S'<texto>' -- <arquivo>` | Em qual commit um trecho entrou ou saiu do arquivo: corrigiu a origem do s3mock |
| `git log main --oneline -- <caminho>` | Se um caminho citado tem histórico na main, inclusive arquivos já apagados (critério de evidência) |
| `git cat-file -e <hash>` | Se um hash citado existe no repositório (critério de evidência) |
| `git merge-base --is-ancestor 683762f main` | Se o histórico do repositório base continua intacto sob a main |
| `git diff --stat 683762f main -- . ':!docs/adrs' ...` | Se nada mudou fora das pastas permitidas |
| `grep -rn '<termo>' app config routes` | Onde algo é usado no código do HEAD, como `BelongsToTenant` nos models e as consultas que filtram `tenant_id` à mão |
| `java -jar plantuml.jar -checkonly "docs/c4/*.puml"` | Se os diagramas C4 compilam, do mesmo jeito que o avaliador confere (`-tpng` gerou as imagens para conferência visual) |
| `bash docs/adrs/_verificar.sh` | Junta as checagens acima: restrições, numeração e datas, hashes, caminhos, relações recíprocas, Mermaid × metadados e PlantUML |

## Prompts escritos e adaptados

Abertura do trabalho, como foi usada:

```text
Analise esse enunciado e crie um plano de implementação.
```

Versão refinada depois. A original deixava a IA inferir objetivo, fontes e regras, e o primeiro plano saiu com afirmações sem prova (ver erros 1 e 2 abaixo). A versão refinada põe a regra de evidência já na abertura:

```text
Você vai me ajudar a reconstruir as decisões arquiteturais de um sistema legado (Horalis)
a partir do código, do histórico do git e de rastros incompletos. Leia o enunciado e crie
um plano de implementação, sem executar nada ainda.

Fontes: o git log completo (é material de trabalho), o código no HEAD e os rastros
(contexto/, docs/ARQUITETURA.md, docs/postmortems/). Comece por contexto/LEIA-ME.md.
Trate os rastros como fonte, não como verdade: são incompletos e podem divergir entre si.

Regra central: não invente. Todo "porquê", alternativa ou consequência precisa vir de uma
fonte citada (hash de commit ou arquivo + data do rastro). O que as fontes não responderem
fica como Needs Input. Separe sempre o que está provado do que é hipótese.

O plano deve trazer:
1. fases de trabalho e a ordem de produção dos entregáveis (ADRs, índice, HLD, C4, README);
2. uma tabela de decisões candidatas com data, commits, rastro do porquê, status e relações;
3. os candidatos que provavelmente não pedem ADR, pela regra dos 3 Es;
4. os riscos de reprovação nos critérios de aceite (restrições de diretório, histórico,
   hashes e caminhos citados, compilação do PlantUML) e como verificá-los;
5. os pontos de julgamento que eu preciso decidir.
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
5. **Data posterior ao primeiro registro da decisão.**
   - **Erro:** a IA datou as ADRs do monólito e do PostgreSQL com o dia da ata do kickoff (2019-04-02), tratando a reunião como o momento da decisão.
   - **Evidência:** o `git log --reverse` mostra `c5c258b` (Laravel com `pgsql`) e `92b00f0` ("vamos de blade puro") em 2019-04-01, um dia antes da ata. Pela regra da janela da decisão, que vai do primeiro registro ao último commit que a implementa, a data da ata podia ficar fora da janela.
   - **Correção:** a [ADR-001](docs/adrs/ADR-001-monolito-laravel-com-blade-renderizado-no-servidor.md) e a [ADR-002](docs/adrs/ADR-002-postgresql-como-banco-de-dados.md) passaram a 2019-04-01, citando a ata como formalização.
6. **Teste revertido registrado como decisão rejeitada** (apontado na revisão da entrega).
   - **Erro:** a IA registrou o POC de Scout e Meilisearch de 2023 como uma ADR com status Rejected.
   - **Evidência:** o teste foi autorizado como prova ("duas semanas e a gente decide", #geral 2023-05-09), e os três commits foram revertidos em 2023-06-06 (`a9de541`, `307e564`, `c99efbb`). Uma prova temporária que não deixou nada no sistema não é decisão de arquitetura.
   - **Correção:** a ADR foi removida, a do WhatsApp passou a ser a [ADR-015](docs/adrs/ADR-015-whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md), e o teste foi para os [candidatos descartados](docs/adrs/README.md#candidatos-avaliados-que-não-viraram-adr) com a justificativa dos 3 Es.

## Como navegar a entrega

Ordem sugerida de leitura:

1. **[docs/adrs/README.md](docs/adrs/README.md):** índice das ADRs, com linha do tempo, grafo de relações e candidatos que não viraram ADR, justificados pelos 3 Es.
2. **ADRs**, de [ADR-001](docs/adrs/ADR-001-monolito-laravel-com-blade-renderizado-no-servidor.md) a [ADR-015](docs/adrs/ADR-015-whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md). Três delas valem como amostra:
   - [ADR-014](docs/adrs/ADR-014-schema-unico-com-tenant-id-e-escopo-global.md): divergência entre fontes;
   - [ADR-010](docs/adrs/ADR-010-migracao-da-vps-para-a-aws.md): Needs Input;
   - [ADR-015](docs/adrs/ADR-015-whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md): decisão que emenda outra (amends ADR-007).
3. **[docs/HLD.md](docs/HLD.md):** a Horalis como está hoje.
4. **[docs/c4/](docs/c4/):** [C1 contexto](docs/c4/horalis-c1.puml), [C2 containers](docs/c4/horalis-c2.puml) e [C3 componentes](docs/c4/horalis-c3.puml).
5. **Apoio:** [docs/adrs/_mapeamento.md](docs/adrs/_mapeamento.md) (levantamento intermediário) e [docs/adrs/_verificar.sh](docs/adrs/_verificar.sh) (`bash docs/adrs/_verificar.sh` confere a entrega).
