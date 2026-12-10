# Mapeamento de decisões (artefato intermediário)

Rascunho de trabalho usado para chegar às ADRs. Não é ADR. Ele guarda o que foi levantado, o que virou ADR, o que ficou de fora e os erros da IA que foram pegos na conferência.

## Fontes lidas, na ordem

1. `contexto/LEIA-ME.md`: o próprio material avisa que está incompleto, escrito de memória, e que deve ser tratado como fonte, não como verdade.
2. `docs/ARQUITETURA.md` (julho de 2019): retrato da época. Quase nada dele vale no HEAD.
3. `contexto/atas/2019-04-02-kickoff-tecnico.md`, `contexto/slack/arquitetura.md`, `contexto/slack/geral.md`, `contexto/emails/2022-05-03-dpo-criptografia.md`, `docs/postmortems/2022-04-12-deploy-travado.md` e `contexto/atas/2022-05-20-reuniao-tenancy.md`, em ordem cronológica.
4. `git log --reverse` completo (161 commits, abril de 2019 a novembro de 2025, mais os 2 commits de 2026 com o export dos rastros e o enunciado). Só os commits de revert têm corpo de mensagem.
5. `git show --stat` e `git show` dos commits que os rastros citam ou que mudam a estrutura (pastas, compose, config, dependências).
6. Código no HEAD: `routes/`, `app/Http/Kernel.php`, `app/Tenancy/`, `app/Lembretes/`, `app/Jobs/`, `app/Console/`, `config/`, `docker-compose.yml`, `docker/`.

## Linha do tempo bruta (commit × rastro)

| Período | O que o git prova | O que os rastros dizem |
|---|---|---|
| 2019-04 | `c5c258b` Laravel 5.8 + pgsql; `92b00f0` remove front do skeleton | Ata do kickoff: monólito Blade, Postgres, schema por clínica |
| 2019-05 | `7a4da6a`, `797ec44`, `47031f4`: schemas, `tenants:migrate` e `tenants:criar` | #arquitetura 2019-05-14 confirma |
| 2019-06 | `2187466`: lembrete por e-mail no cron | #arquitetura 2019-06-03 ("síncrono mesmo, são 3 clínicas") |
| 2020-02 | `e4cf1d5`, `2fb26b9`, `d79772d`, `8142e75`: Redis, worker e job | #arquitetura 2020-02-11/12: duplicação, opções database, Redis e SQS |
| 2020-03 | `850b301`, `8aad430`, `ecca671`: interface, Twilio, SMS como padrão | #arquitetura 2020-03-10 |
| 2021-02/03 | `4381c6b` … `4f09b9c`: Sanctum e `/api/v1` | #arquitetura 2021-02-17/18 |
| 2021-05/06 | `69b2887` (proxies, log em stderr), `cad4e26` (remove deploy.sh), `d93c79b` (scheduler) | #arquitetura 2021-06-07: "migração da VPS pra AWS terminou". **Sem o porquê** |
| 2021-08 | `72295a3`, `1eec607`, `220dd2e`, `4e96d46`: S3 e sessão no Redis | #arquitetura 2021-08-10: anexo some e logout com 2 instâncias |
| 2022-04 | `bc6e413` convênio; `a3612e0` postmortem | Postmortem: 380 schemas, 5h30 |
| 2022-05 | `1be1d22`, `98ff77d`, `1896d92`: criptografia | E-mail da DPO 2022-05-03; ata 2022-05-20 |
| 2022-06/07 | `396964c` … `827b1b7`, `9356b12`, `d7a7363`: schema único | Ata 2022-05-20; #arquitetura 2022-06-27. **Divergência** no #geral 2023-10-17 |
| 2023-05/06 | `a08461f`, `0494bd3`, `8629f57` e os 3 reverts | #geral 2023-05-09 e 2023-06-06. Teste revertido, não virou ADR (ver erro 7) |
| 2023-09 | `174d1ba`, `e1dc55f`, `16d93d2`, `0e38e8f`: WhatsApp e fallback | #geral 2023-09-12 |
| 2023-12 | `5b4aca3`: remove `EmailCanal` | Nenhum rastro (ver erro 1 abaixo) |
| 2024-2025 | Ajustes, upgrades, refatoração da disponibilidade, compose | #arquitetura 2024-03-12 (timeouts), 2025-03-11 (entrypoint) |

## Decisões que viraram ADR

Ver [README.md](README.md). São 15 ADRs, de 001 a 015.

## Erros da IA pegos na conferência

1. **"Remoção do e-mail como canal" proposta como ADR com Needs Input.** No primeiro plano, a IA tratou `5b4aca3` (2023-12-05) como uma decisão sem motivo registrado. Ao abrir os diffs, o quadro era outro. O padrão do canal virou `sms` em `ecca671` (2020-03-16, `config/lembretes.php`). Depois, `16d93d2` trocou `lembretes.canal` por `'canais' => ['whatsapp', 'sms']`, e o `AppServiceProvider` deixou de referenciar o `EmailCanal`. O `5b4aca3` só apagou código já inalcançável, ou seja, é limpeza e não decisão. **Correção:** saiu da lista de ADRs e foi para os candidatos descartados. A vaga ficou com o PostgreSQL (ADR-002), que é uma decisão real e sem porquê nas fontes.
2. **"Remoção do mailhog é consequência da remoção do e-mail".** A IA afirmou isso no plano sem prova. O diff de `9ca4b39` (2024-06-11) só troca `MAIL_MAILER=smtp` por `log` e tira o serviço do compose. Nenhuma fonte liga uma coisa à outra. **Correção:** no índice, a justificativa fala só do que o diff mostra.
3. **Origem do S3 local.** No rascunho da ADR-011, a IA escreveu que o `adobe/s3mock` estava no compose "desde `989d7cc`", o último commit de 2025, que só fixou as tags das imagens. Um `git log -S's3mock' -- docker-compose.yml` mostrou que o s3mock entrou em `23ac85a` (2025-07-08), substituindo o MinIO e o contêiner auxiliar `s3-bucket`. **Correção:** a ADR-011 cita `23ac85a` e descreve a troca.
4. **Citações lidas como caminhos inexistentes.** Os rascunhos traziam, entre crases, nomes de pacotes do Composer e a pasta de anexos em disco, que nunca foi versionada. O `_verificar.sh` acusou "caminho sem histórico na main" para os quatro trechos. **Correção:** os trechos foram reescritos sem formato de caminho, e uma varredura extra procurou outros trechos com "/" sem histórico.
5. **Data posterior ao primeiro registro.** As ADRs do monólito e do PostgreSQL foram datadas pela ata do kickoff (2019-04-02), mas `c5c258b` e `92b00f0` já as implementam em 2019-04-01. Pela regra da janela, que vai do primeiro registro ao último commit que implementa, a data da ata podia cair fora. **Correção:** ADR-001 e ADR-002 em 2019-04-01, com a ata citada como formalização.
6. **Contagem de commits.** O primeiro rascunho do README falava em "156 commits" sem ter contado. `git rev-list --count 989d7cc` mostrou 161 até novembro de 2025. **Correção:** os números foram ajustados no README e aqui.
7. **Teste revertido registrado como decisão rejeitada.** A IA transformou o POC de Scout e Meilisearch (2023-05/06) em uma ADR com status Rejected. O próprio rastro mostra outra coisa: o Rafael autorizou como prova ("duas semanas e a gente decide", #geral 2023-05-09), e os três commits foram revertidos em 2023-06-06 (`a9de541`, `307e564`, `c99efbb`). Uma prova temporária que não deixou nada no sistema não é decisão de arquitetura. O erro foi apontado na revisão da entrega. **Correção:** a ADR saiu da pasta, a do WhatsApp passou de 016 para 015, o índice, o HLD e a ADR-002 deixaram de linkar a ADR removida, e o teste foi para os candidatos descartados com a justificativa dos 3 Es.
