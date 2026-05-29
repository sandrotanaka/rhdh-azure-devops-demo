# Demo v1 — Red Hat Developer Hub + Azure DevOps + Golden Path

**Stack:** RHDH 1.9.4 · Backstage 1.45.3 · Quarkus 3.17 · Azure DevOps CI

---

## Estrutura

```
demo-v1/
├── .gitignore                              ← exclui o secret do git
├── SETUP.md                                ← este arquivo
│
├── openshift/                              ← aplicar no OpenShift (em ordem)
│   ├── 00-namespace.yaml                   ← namespace rhdh-demo
│   ├── 01-secret.yaml                      ← ⚠️  preencher — não commitar
│   ├── 02-configmap-app-config.yaml        ← configuração do RHDH
│   ├── 03-configmap-dynamic-plugins.yaml   ← plugins ADO habilitados
│   ├── 04-backstage-cr.yaml                ← CR do RHDH Operator
│   ├── 05-verify.sh                        ← verifica tudo após aplicar
│   └── 06-apply-all.sh                     ← aplica tudo de uma vez
│
└── rhdh-templates/                         ← commitar no Azure DevOps
    ├── all-templates.yaml
    └── quarkus-ado/
        ├── template.yaml                   ← Golden Path
        └── skeleton/                       ← código gerado por app
            ├── catalog-info.yaml
            ├── azure-pipelines.yml
            ├── pom.xml
            └── src/
```

---

## Como os dados sensíveis são protegidos

```
01-secret.yaml (OpenShift Secret)
   │
   │  O RHDH Operator injeta cada chave
   │  como variável de ambiente no pod
   ▼
Pod RHDH
   │
   │  app-config.yaml lê via ${NOME_DA_VARIAVEL}
   │  Nenhum valor hardcoded nos ConfigMaps
   ▼
02-configmap-app-config.yaml
03-configmap-dynamic-plugins.yaml
04-backstage-cr.yaml
```

Os arquivos `02`, `03` e `04` são **seguros para commitar** — contêm apenas
referências a variáveis (`${AZURE_CLIENT_ID}`), nunca os valores.

O arquivo `01-secret.yaml` está no `.gitignore`.

---

## Passo a passo

### 1. Pré-requisitos

- [ ] OpenShift com RHDH Operator instalado (via OperatorHub)
- [ ] `oc` CLI instalado e autenticado (`oc login`)
- [ ] App Registration criada no Azure Entra ID
- [ ] Projeto criado no Azure DevOps com PAT gerado

### 2. Preencher o secret

Edite `openshift/01-secret.yaml` substituindo cada `<PLACEHOLDER>`:

| Placeholder | Onde encontrar |
|---|---|
| `<RHDH_HOST>` | URL do RHDH após o deploy (sem `https://`) |
| `<BACKEND_SECRET>` | Gerar: `openssl rand -hex 32` |
| `<AZURE_CLIENT_ID>` | Entra ID → App registrations → rhdh-demo → Overview |
| `<AZURE_CLIENT_SECRET>` | Entra ID → rhdh-demo → Certificates & secrets → Value |
| `<AZURE_TENANT_ID>` | Entra ID → Overview → Directory (tenant) ID |
| `<AZURE_DEVOPS_ORG>` | Nome da organização em `dev.azure.com/<org>` |
| `<AZURE_DEVOPS_PROJECT>` | Nome do projeto ADO |
| `<AZURE_DEVOPS_PAT>` | ADO → User icon → Personal access tokens |

### 3. Aplicar no OpenShift

```bash
# Opção A — tudo de uma vez
bash openshift/06-apply-all.sh

# Opção B — passo a passo
oc apply -f openshift/00-namespace.yaml
oc apply -f openshift/01-secret.yaml
oc apply -f openshift/02-configmap-app-config.yaml
oc apply -f openshift/03-configmap-dynamic-plugins.yaml
oc apply -f openshift/04-backstage-cr.yaml
```

### 4. Verificar

```bash
bash openshift/05-verify.sh
```

### 5. Commitar os templates no Azure DevOps

```bash
git clone https://dev.azure.com/<org>/rhdh-demo/_git/rhdh-templates
cp -r rhdh-templates/* rhdh-templates-repo/
cd rhdh-templates-repo
git add .
git commit -m "feat: quarkus golden path template v1"
git push
```

### 6. Verificar template no RHDH

Acesse o RHDH → **Create** → procure "Quarkus App + Azure DevOps"

Se não aparecer imediatamente:
**Settings → Catalog → Locations → forçar refresh**

---

## Azure DevOps — PAT mínimo necessário

| Scope | Permissão |
|---|---|
| Code | Read, write & manage |
| Build | Read & execute |
| Project and Team | Read |

## Entra ID — Redirect URI obrigatória

```
https://<RHDH_HOST>/api/auth/microsoft/handler/frame
```

---

## Roteiro da Demo (5 min)

| # | Onde | Ação |
|---|---|---|
| 1 | RHDH | Login com conta Microsoft |
| 2 | RHDH | **Create** → "Quarkus App + Azure DevOps" |
| 3 | RHDH | Preencher nome + org/projeto ADO → **Create** |
| 4 | RHDH | Acompanhar 3 steps em tempo real |
| 5 | ADO | Repositório criado com código + pipeline |
| 6 | ADO | Pipeline CI executando (build + test) |
| 7 | RHDH | Componente no catálogo → aba **CI/CD** com status do pipeline |
