#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
# 06-apply-all.sh
# Aplica todos os recursos na ordem correta.
#
# ANTES de executar:
#   1. Preencha openshift/01-secret.yaml com os valores reais
#   2. Certifique-se de estar logado: oc whoami
#   3. RHDH Operator instalado no cluster
#
# Uso: bash openshift/06-apply-all.sh
# ─────────────────────────────────────────────────────────────
set -euo pipefail

NAMESPACE="rhdh-demo"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo ""
echo "═══════════════════════════════════════════"
echo " Aplicando Demo v1 — namespace: $NAMESPACE"
echo "═══════════════════════════════════════════"
echo ""

# Verifica login no OpenShift
if ! oc whoami &>/dev/null; then
  echo "❌  Não autenticado. Execute: oc login"
  exit 1
fi
echo "✅  Logado como: $(oc whoami)"

# Verifica se o secret foi preenchido
if grep -q "<AZURE_CLIENT_ID>" "$DIR/01-secret.yaml"; then
  echo ""
  echo "❌  O arquivo openshift/01-secret.yaml contém placeholders."
  echo "    Preencha os valores antes de continuar."
  exit 1
fi

echo ""
echo "── Aplicando recursos ──────────────────────"

apply() {
  local file=$1
  local label=$2
  oc apply -f "$DIR/$file" && echo "  ✅  $label" || echo "  ❌  $label (falhou)"
}

apply "00-namespace.yaml"                  "Namespace"
apply "01-secret.yaml"                     "Secret (dados sensíveis)"
apply "02-configmap-app-config.yaml"       "ConfigMap app-config"
apply "03-configmap-dynamic-plugins.yaml"  "ConfigMap dynamic-plugins"
apply "04-backstage-cr.yaml"               "Backstage CR (RHDH)"

echo ""
echo "── Aguardando pod subir ────────────────────"
oc rollout status deployment/backstage-rhdh-demo \
  -n $NAMESPACE --timeout=300s 2>/dev/null \
  || echo "  ⏳  Aguarde o pod subir e execute: bash openshift/05-verify.sh"

echo ""
echo "Concluído. Execute para verificar:"
echo "  bash openshift/05-verify.sh"
echo ""
