#!/usr/bin/env bash
# Updates cluster/terraform.tfvars' admin_cidr to the current public IP
# and applies it, so the EKS public API endpoint stays reachable when
# your network changes (home, hotspot, coffee shop, etc).
set -euo pipefail

CLUSTER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../cluster" && pwd)"
TFVARS="$CLUSTER_DIR/terraform.tfvars"

current_ip=$(curl -s --max-time 5 https://checkip.amazonaws.com | tr -d '[:space:]')
if [[ -z "$current_ip" ]]; then
  echo "Could not determine current public IP" >&2
  exit 1
fi

configured_ip=$(grep -oE '"[0-9.]+/32"' "$TFVARS" | sed -E 's|^"([0-9.]+)/32"$|\1|' || true)

if [[ "$current_ip" == "$configured_ip" ]]; then
  echo "admin_cidr already matches current IP ($current_ip/32) — nothing to do."
  exit 0
fi

echo "Current IP:    $current_ip"
echo "Configured IP: ${configured_ip:-<none>}"
echo "Updating admin_cidr and applying..."

sed -i '' -E "s|admin_cidr = \"[0-9.]+/32\"|admin_cidr = \"${current_ip}/32\"|" "$TFVARS"

cd "$CLUSTER_DIR"
terraform apply -target=aws_eks_cluster.vuln_cluster -auto-approve

echo "Done. admin_cidr is now ${current_ip}/32."
