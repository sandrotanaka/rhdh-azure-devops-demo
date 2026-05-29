#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
# 05-verify.sh
# Verifica se todos os recursos foram aplicados corretamente.
# Uso: bash openshift/05-verify.sh
# ─────────────────────────────────────────────────────────────
set -euo pipefail

NAMESPACE="rhdh-demo"
echo ""
echo "═══════════════════════════════════════════"
echo " Verificando Demo v1 — namespace: $NAMESPACE"
echo "═══════════════════════════════════════════"

check() {
  local label=$1
  local cmd=$2
  if eval "$cmd" &>/dev/null; then
    echo "  ✅  $label"
  else
    echo "  ❌  $label"
  fi
}

echo ""
echo "── Recursos OpenShift ──────────────────────"
check "Namespace existe"          "oc get namespace $NAMESPACE"
check "Secret rhdh-demo-secrets"  "oc get secret rhdh-demo-secrets -n $NAMESPACE"
check "ConfigMap rhdh-app-config" "oc get configmap rhdh-app-config -n $NAMESPACE"
check "ConfigMap rhdh-dynamic-plugins" "oc get configmap rhdh-dynamic-plugins -n $NAMESPACE"
check "Backstage CR criado"       "oc get backstage rhdh-demo -n $NAMESPACE"

echo ""
echo "── Pod RHDH ────────────────────────────────"
POD=$(oc get pod -n $NAMESPACE -l app.kubernetes.io/name=backstage \
  --no-headers 2>/dev/null | awk '{print $1}' | head -1)

if [ -z "$POD" ]; then
  echo "  ❌  Pod não encontrado (ainda subindo?)"
else
  STATUS=$(oc get pod "$POD" -n $NAMESPACE --no-headers | awk '{print $3}')
  if [ "$STATUS" = "Running" ]; then
    echo "  ✅  Pod $POD — $STATUS"
  else
    echo "  ⏳  Pod $POD — $STATUS (aguarde...)"
  fi
fi

echo ""
echo "── Route ───────────────────────────────────"
ROUTE=$(oc get route -n $NAMESPACE --no-headers 2>/dev/null | awk '{print $2}' | head -1)
if [ -z "$ROUTE" ]; then
  echo "  ❌  Route não encontrada"
else
  echo "  ✅  URL: https://$ROUTE"
fi

echo ""
echo "── Plugins carregados ──────────────────────"
if [ -n "$ROUTE" ]; then
  PLUGINS=$(curl -sk "https://$ROUTE/api/dynamic-plugins-info/loaded-plugins" \
    | grep -o '"backstage-community-plugin-azure-devops[^"]*"' || true)
  if echo "$PLUGINS" | grep -q "azure-devops"; then
    echo "  ✅  Plugins Azure DevOps detectados"
    echo "$PLUGINS" | sed 's/^/      /'
  else
    echo "  ❌  Plugins Azure DevOps não encontrados"
    echo "      Verifique os logs: oc logs $POD -n $NAMESPACE -c install-dynamic-plugins"
  fi
else
  echo "  ⚠️   Route indisponível — verifique manualmente:"
  echo "      https://<RHDH_HOST>/api/dynamic-plugins-info/loaded-plugins"
fi

echo ""
echo "── Variáveis de ambiente injetadas ─────────"
if [ -n "$POD" ] && [ "$STATUS" = "Running" ]; then
  for VAR in RHDH_HOST AZURE_CLIENT_ID AZURE_TENANT_ID AZURE_DEVOPS_ORG AZURE_DEVOPS_PROJECT; do
    VAL=$(oc exec "$POD" -n $NAMESPACE -- printenv "$VAR" 2>/dev/null || echo "")
    if [ -n "$VAL" ]; then
      echo "  ✅  $VAR = $VAL"
    else
      echo "  ❌  $VAR não injetada"
    fi
  done
  # Variáveis sensíveis — apenas confirma presença, não exibe valor
  for VAR in BACKEND_SECRET AZURE_CLIENT_SECRET AZURE_DEVOPS_PAT; do
    VAL=$(oc exec "$POD" -n $NAMESPACE -- printenv "$VAR" 2>/dev/null || echo "")
    if [ -n "$VAL" ]; then
      echo "  ✅  $VAR = [definida]"
    else
      echo "  ❌  $VAR não injetada"
    fi
  done
fi

echo ""
