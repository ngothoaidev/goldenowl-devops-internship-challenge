#!/usr/bin/env bash
# Deploy an image to Azure Container Apps, verify it, and roll back on failure.
# Usage: APP_NAME=... RESOURCE_GROUP=... ACR_SERVER=... deploy.sh <image>
set -euo pipefail

: "${APP_NAME:?}" "${RESOURCE_GROUP:?}" "${ACR_SERVER:?}"
NEW_IMAGE=${1:?image is required}
EXPECTED='Welcome warriors to Golden Owl!'
INTERVAL=${INTERVAL:-5}

app_id=$(az containerapp show -n "$APP_NAME" -g "$RESOURCE_GROUP" --query id -o tsv)
app_api="https://management.azure.com${app_id}?api-version=2026-07-01"

app_json=$(az rest --method get --url "$app_api")
old_image=$(jq -r '.properties.template.containers[0].image' <<<"$app_json")
url="https://$(jq -r '.properties.configuration.ingress.fqdn' <<<"$app_json")"

# Send the registry together with the image: Express environments do not keep
# a registry that the current image does not use.
set_image() {
  jq --arg image "$1" --arg server "$ACR_SERVER" '
    (.identity.userAssignedIdentities | keys[0]) as $identity
    | {properties: {
        configuration: {registries: [{server: $server, identity: $identity}]},
        template: (.properties.template
          | del(.revisionSuffix)
          | .containers[0].image = $image)
      }}' <<<"$app_json" >patch.json
  az rest --method patch --url "$app_api" --body @patch.json --output none
}

# The revision is always named "latest" on Express, so compare the image
wait_until_ready() {
  for _ in $(seq 60); do
    ready=$(az containerapp revision list -n "$APP_NAME" -g "$RESOURCE_GROUP" -o json |
      jq --arg image "$1" '[.[].properties
        | select(.active and .healthState == "Healthy"
            and .template.containers[0].image == $image)] | length')
    [ "$ready" -gt 0 ] && return 0
    sleep "$INTERVAL"
  done
  echo "Timed out waiting for $1"
  return 1
}

# Require several successes in a row, so one lucky response is not enough
smoke_test() {
  local ok=0
  for _ in $(seq 30); do
    if curl -sf --max-time 5 "$url" | grep -q "$EXPECTED"; then
      ok=$((ok + 1))
      [ "$ok" -ge 5 ] && return 0
    else
      ok=0
    fi
    sleep "$INTERVAL"
  done
  echo "Smoke test failed for $url"
  return 1
}

echo "Deploying $NEW_IMAGE (current: $old_image)"
if set_image "$NEW_IMAGE" && wait_until_ready "$NEW_IMAGE" && smoke_test; then
  echo "Deployed successfully: $url"
  exit 0
fi

echo "::error::Deployment failed, rolling back to $old_image"
set_image "$old_image"
wait_until_ready "$old_image"
echo "Rolled back to $old_image"
exit 1
