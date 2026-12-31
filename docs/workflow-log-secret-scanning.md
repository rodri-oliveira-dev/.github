# Workflow log secret scanning / Verificação de secrets em logs

This opt-in reusable workflow complements the existing Infisical Git-history
scanner; it does not replace GitHub's native Secret Scanning or create native
security alerts. / Este workflow reutilizável complementa o Infisical no
histórico Git; não substitui o Secret Scanning nativo nem cria alertas nativos.

## Adoption / Adoção

Copy the [canonical consumer template](../workflow-templates/secret-scanning-logs.yml)
to the consumer's .github/workflows/secret-scanning-logs.yml on its default branch.
Replace only the sample CI workflow name with the exact source names;
never include the caller itself. The template release v1.7.0 intentionally
pins the unchanged scanner from the reviewed v1.6.0 release by full SHA.
No automatic rollout is performed; personal repositories can copy the file
even if GitHub does not offer the template in its Actions UI.

Copie o [template oficial](../workflow-templates/secret-scanning-logs.yml)
para .github/workflows/secret-scanning-logs.yml na branch padrão do consumidor.
Troque apenas o nome de exemplo CI pelos nomes reais; nunca inclua o próprio
caller. A release do template v1.7.0 fixa intencionalmente por SHA completo
o scanner inalterado da release revisada v1.6.0. A adoção não é automática;
contas pessoais podem copiar o arquivo mesmo sem template na interface.

## Security decision / Decisão de segurança

Zizmor's [dangerous-triggers](https://docs.zizmor.sh/audits/#dangerous-triggers)
audit flags workflow_run because it may have more privileges than the source
run, including runs from forks. Post-run scanning needs this event to access
the completed run's logs. Accept only this single inline exception on the
on line in the canonical caller; do not disable the rule globally or
lower security thresholds. The contract requires one read-only job with an
immutable reviewed pin, no inherited secrets, checkout, cache, writes or
build artifacts. Logs are untrusted and scanned as data, with bounded archive
handling, sanitized results and cleanup. The residual risk includes parser
or scanner vulnerabilities, resource exhaustion and malicious log content.
Any change to these assumptions, permissions, trigger or pin requires a
new security review. Consumers must retain their existing security checks;
the template contract and Zizmor positive/negative fixtures run in central CI.
This is a narrowly scoped risk acceptance, not a claim that the trigger
is inherently safe.

O audit dangerous-triggers sinaliza workflow_run porque pode executar
com privilégios superiores ao workflow original, inclusive a partir de forks.
A análise após conclusão precisa desse evento para ler os logs. Aceite apenas
a supressão inline da regra na linha on do caller oficial; não desabilite
globalmente a regra nem reduza os limites do gate. O contrato exige um job
somente leitura, SHA imutável revisado, sem secrets herdados, checkout, cache,
escrita ou artefatos de build. Logs são dados não confiáveis, com limites de
descompactação, saída sanitizada e limpeza. Riscos residuais incluem falhas
de parser/scanner, exaustão de recursos e conteúdo malicioso dos logs.
Qualquer mudança dessas premissas, permissões, evento ou SHA exige nova
revisão de segurança. Preserve os checks dos consumidores. O CI central
valida o contrato e fixtures positivas/negativas do Zizmor. A exceção é uma
aceitação de risco restrita, não uma afirmação de segurança intrínseca.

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

## Portfolio exception identity / Identidade da exceção do portfólio

The existing exact-hash exceptions for verified public IndexNow and Entra
application metadata are limited to the portfolio repository and to the
matching pair of source workflow path and repository-scoped workflow ID in the
validated workflow_run event. Display names (including custom run-name values)
are not identity. Missing or mismatched metadata preserves the finding; a
recreated workflow requires review. Site-only remains limited to IndexNow.
No fingerprint, rule, variable, permission or scanner threshold is broadened.

As exceções existentes por hash exato para metadados públicos verificados do
IndexNow e do aplicativo Entra ficam limitadas ao repositório do portfólio e
ao par exato de caminho e ID do workflow de origem no evento workflow_run
validado. Nomes de exibição não constituem identidade. Metadados ausentes ou
incompatíveis mantêm o achado; recriar um workflow exige revisão. Site-only
permanece limitado ao IndexNow. Nenhuma impressão digital, regra, variável,
permissão ou limite do scanner é ampliado.
