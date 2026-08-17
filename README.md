# cnapp-eks

Rebuilding a commercial CNAPP (Cloud-Native Application Protection Platform) from open-source tools on AWS EKS, and documenting what I learn along the way.

## Why this exists

I wanted to get into cloud security for real, not just read about it. I asked a principal engineer at my company where to start, and he said: "put Prowler in front of an EKS cluster and see how it goes."

That's exactly what this became, and then it grew. A commercial CNAPP (think Wiz, Prisma Cloud) bundles a handful of capabilities together and charges for the platform. I wanted to know what's actually happening underneath, so I'm rebuilding each piece with a free tool, on a real cluster, and comparing the results.

| Layer | Tool | Commercial equivalent |
|---|---|---|
| Cloud posture (CSPM) | [Prowler](https://github.com/prowler-cloud/prowler) | Prisma CSPM |
| Kubernetes posture (KSPM) | [Kubescape](https://github.com/kubescape/kubescape) | Prisma KSPM |
| Runtime detection (CWPP) | [Falco](https://github.com/falcosecurity/falco) | Prisma Defender |
| Image scanning | [Trivy Operator](https://github.com/aquasecurity/trivy-operator) | Compute scan |
| Observability | Prometheus + Grafana | Dashboard |

## What I actually care about here

Not the cluster itself, the comparison. Once everything is running, the plan is to deliberately misconfigure a workload (privileged pod, a secret sitting in an environment variable, no resource limits) and see which tool catches what. The misses are more interesting than the catches, and that's the whole reason to run four tools instead of two.

## Following along

I'm writing this up as I go on Medium: [medium.com/@gafar.cloud](https://medium.com/@gafar.cloud)

## Status

The EKS cluster is up and healthy: node group, all add-ons, and cluster access (IAM → Kubernetes RBAC via EKS access entries and IRSA) are confirmed working. Next up: Prowler and Falco, deployed via Helm, as the first security tooling on the cluster.

## Stack

- Terraform, two state roots: a `foundation/` that's applied once and left alone, and a `cluster/` that gets destroyed and rebuilt between sessions to control cost
- AWS EKS
- Prowler, Kubescape, Falco, Trivy Operator
- Prometheus / Grafana via `kube-prometheus-stack`

More to come as the build progresses.

## Contributors

Gafar Balogun ([@gafarbalogun](https://github.com/gafarbalogun)) — sole contributor.
