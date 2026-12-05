# ADR-011: Anexos no S3 com download por URL pré-assinada

- **Status:** Accepted
- **Data:** 2021-08-10
- **Decisores:** Rafael Lima, Thiago Fonseca, Juliana Prado
- **Relações:**
  - depends on [ADR-010](ADR-010-migracao-da-vps-para-a-aws.md)

## Contexto e problema

Os anexos (exames e documentos) ficavam no disco local do servidor, numa pasta "anexos" dentro de `storage/app` (disco `anexos` do `config/filesystems.php`, segundo o `docs/ARQUITETURA.md`), e o download passava pelo Laravel. Em 2021-08-09, o Thiago colocou uma segunda instância da aplicação atrás do balanceador. No dia seguinte, a Clínica Movimento relatou que "o anexo sumiu": o upload caía numa instância e o download na outra (#arquitetura, 2021-08-10). A segunda instância foi retirada até a correção.

## Opções consideradas

1. Manter um só servidor de aplicação, com anexos em disco local.
2. Guardar os anexos num armazenamento de objetos (S3), com download por URL pré-assinada de curta duração.

**Needs Input:** as fontes não registram outras alternativas discutidas, como disco compartilhado (EFS/NFS) ou download sempre passando pela aplicação a partir do S3.

## Decisão

Opção 2: "anexos vão pro S3. download por URL pré-assinada (`temporaryUrl`), expirando em poucos minutos. o arquivo nunca fica público" (Rafael, #arquitetura 2021-08-10). O Thiago criou o bucket com bloqueio de acesso público e criptografia, e uma role da aplicação só com put/get.

Implementação:

- `72295a3` (2021-08-10): disco `s3` e S3 local no compose;
- `1eec607` (2021-08-11): `app/Anexos/ArmazenamentoAnexos.php`;
- `220dd2e` (2021-08-12): comando `anexos:migrar-para-s3`, que copiou cerca de 41 mil arquivos; o comando foi removido em `d7a7363`, depois de executado.

## Consequências

### Positivas

- A aplicação deixou de guardar estado de anexos em disco, e as duas instâncias voltaram ao balanceador em 2021-08-18.
- O arquivo nunca fica público: o link expira em 10 minutos (`ArmazenamentoAnexos::VALIDADE_MINUTOS`). No HEAD, cada arquivo é gravado sob um prefixo com o id da clínica e o id do agendamento, com nome UUID (método `guardar` de `app/Anexos/ArmazenamentoAnexos.php`).
- Em desenvolvimento, o compose sobe um S3 local. Até 2025 era o MinIO, com um contêiner auxiliar para criar o bucket. Em `23ac85a` (2025-07-08), virou a imagem s3mock da Adobe, que já cria o bucket `horalis-anexos` na subida.

### Negativas

- Dependência de um serviço externo para ler e gravar anexos.
- Quem tiver a URL pré-assinada consegue baixar o arquivo durante a validade dela, sem login.
- Correções posteriores: o content-type dos anexos (`6ac7756`) e um endpoint público separado para gerar URLs válidas fora da rede do compose (`AWS_PUBLIC_ENDPOINT`, `config/filesystems.php`).

## Evidências

- Rastro: `contexto/slack/arquitetura.md`, 2021-08-10 a 2021-08-19.
- Rastro: `docs/ARQUITETURA.md`, seção "Anexos" (estado anterior).
- Commits: `72295a3`, `1eec607`, `220dd2e`, `6ac7756`, `d7a7363`.
- Arquivos: `app/Anexos/ArmazenamentoAnexos.php`, `app/Http/Controllers/AnexoController.php`, `config/filesystems.php`, `docker-compose.yml`.
