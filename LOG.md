# Issue Log

Dated record of real problems hit while building this, and how they got fixed. Kept separate from the README (what the project is) and Notion (day-to-day status) — this is just the "what broke, why, how it got fixed" trail.

---

## 2026-08-15 — `gafar-cli` had AWS admin but no Kubernetes access

**Issue:** The `gafar-cli` IAM user had `AdministratorAccess` attached, so every AWS API call worked, but `kubectl` couldn't reach the cluster at all.

**Why:** `vuln-cluster` uses EKS `authentication_mode = "API"`, which means Kubernetes RBAC is controlled entirely by **EKS access entries**, separate from IAM policy. IAM permissions get you AWS API access (describe the cluster, list nodegroups, etc.) but not a way into the Kubernetes API itself. Only one access entry existed, and it was scoped to `gafar.eks.admin.role`, not `gafar-cli`.

**Fix:** Added an `aws_eks_access_entry` + `aws_eks_access_policy_association` (`AmazonEKSClusterAdminPolicy`, cluster-wide scope) for `gafar-cli` in `cluster/eks.tf`. Confirmed with `aws eks update-kubeconfig` + `kubectl get nodes`.

---

## 2026-08-15/16 — EBS CSI driver stuck in CrashLoopBackOff

**Issue:** `ebs-csi-controller` pods sat at `1/6 Ready`, restarting continuously.

**Why:** The `aws-ebs-csi-driver` addon had no `service_account_role_arn`, and its ServiceAccount (`ebs-csi-controller-sa`) had no IRSA annotation. With no IRSA role to assume, the driver fell back to the **node's own instance role** (`gafar.eks.node.role`), which only carries worker-node policies — no EC2 permissions. Every container's first move is a dry-run `ec2:DescribeAvailabilityZones` health check, which failed with `403 UnauthorizedOperation` and crash-looped the whole pod.

**Fix:** Created a dedicated IRSA role (`gafar.eks.ebs-csi-driver.role`) trusted only by `system:serviceaccount:kube-system:ebs-csi-controller-sa` via the cluster's OIDC provider, attached `AmazonEBSCSIDriverPolicy`, and wired it into the addon via `service_account_role_arn`. Confirmed: both pods `6/6 Running`, 0 restarts.

**Side note:** mid-apply, `aws_eks_access_entry.gafar_cli` and the EBS CSI addon briefly fell out of sync with Terraform state (still real in AWS, missing from state) — re-imported both, `terraform plan` came back clean.

---

## 2026-08-16 — `kubectl` hangs after switching networks

**Issue:** `kubectl` commands would just hang and time out, even though `aws eks describe-cluster` showed the cluster as `ACTIVE`.

**Why:** The cluster's public API endpoint is locked to a single `/32` CIDR (`var.admin_cidr`) for security. Every time the public IP changes — home network, mobile hotspot, coffee shop — the old IP falls off the allowlist and the endpoint stops responding to that machine, with no clear error, just a timeout.

**Fix:** Wrote `scripts/update-admin-cidr.sh` — detects the current public IP, updates `cluster/terraform.tfvars`, and applies the change. Run it whenever `kubectl` unexpectedly hangs.
