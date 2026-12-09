# Workflow log secret scanning / Verificação de secrets em logs

This opt-in reusable workflow complements the existing Infisical Git-history
scanner; it does not replace GitHub's native Secret Scanning or create native
security alerts. / Este workflow reutilizável complementa o Infisical no
histórico Git; não substitui o Secret Scanning nativo nem cria alertas nativos.

## Adoption / Adoção

Create a local caller on the consumer's default branch. Replace
the example workflow names with the exact names to monitor, and replace
REVIEWED_COMMIT_SHA with the full SHA of the reviewed control-plane release.
Do not include the caller itself in the list.

Crie o caller na branch padrão do consumidor. Substitua os nomes pelos
workflows reais e REVIEWED_COMMIT_SHA pelo SHA completo da release revisada.
Não inclua o próprio caller na lista.

```yaml
name: Secret scanning - workflow logs
on:
  workflow_run:
    workflows: ["Deploy", "CI"]
    types: [completed]
permissions:
  actions: read
jobs:
  scan:
    uses: rodri-oliveira-dev/.github/.github/workflows/secret-scanning-logs.yml@REVIEWED_COMMIT_SHA
    with:
      run_id: ${{ github.event.workflow_run.id }}
```

The source event must be a completed run in the same repository; each rerun
uses its exact attempt. No checkout, secrets inheritance, PAT, write access,
cache, artifacts or findings reports are needed. The Gitleaks release archive
is pinned by version and SHA-256. Scanner output and archive names are never
published. Temporary files are removed on a best-effort basis even on failure;
the job uses an ephemeral GitHub-hosted runner.

O evento deve corresponder a uma execução concluída no próprio repositório,
com a tentativa exata. Não há checkout, PAT, secrets herdados, permissões de
escrita, cache, artefatos ou relatórios de achados. Gitleaks tem versão e
SHA-256 fixos. Logs do scanner e nomes do ZIP não são publicados. Arquivos
temporários são removidos mesmo em falhas, quando o runner permite.

| Result | Meaning / Significado |
| --- | --- |
| clean | No supported pattern detected / nenhum padrão suportado encontrado |
| findings | Potential exposure, failed scan run / possível exposição, execução de scan falha |
| coverage-failure | Missing, invalid, empty, non-UTF-8 or oversized logs / cobertura incompleta |
| tool-failure | Invalid event, installation, self-test, scan or cleanup failure / falha operacional |

Limits: 100 MiB compressed download, 200 MiB uncompressed, 10 MiB per log,
10,000 archive entries, UTF-8 text; Gitleaks built-in rules only. Masked,
deleted, expired, omitted or unsupported secrets cannot be recovered. Logs
above the limits fail rather than being silently skipped. False positives
and false negatives remain possible. This is not a pre-deployment gate,
provider validation or automatic rotation. The original run's status remains
unchanged. Review the source logs privately and rotate exposed credentials;
do not post values in issues. GitHub's workflow_run chaining limits apply.

Limites: 100 MiB de download, 200 MiB descompactados, 10 MiB por log, 10 mil
entradas, texto UTF-8 e regras padrão do Gitleaks. Secrets mascarados,
expirados, excluídos, omitidos ou não suportados não são recuperáveis.
Exceder limites gera falha de cobertura. Falsos positivos e negativos são
possíveis. Não bloqueia o deploy original, não valida credenciais no provedor
nem faz rotação automática. Revise os logs originais de forma privada e
revogue/rotacione credenciais expostas. Não publique valores em issues.
Aplicam-se os limites de encadeamento de workflow_run do GitHub.
