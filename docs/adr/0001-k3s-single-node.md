# 0001. Kubernetes: k3s on one EC2 node (variant k3s-1-node)

Status: accepted · Date: 2026-12-11

## Context
My variant is `k3s-1-node`. I use AWS Academy Learner Lab: limited credit, sessions of a few hours,
no IAM role creation. EKS costs $0.10/hour for the control plane only.

## Decision
One `t3.large` EC2 instance in the public subnet runs k3s (server). Traefik (built into k3s) is the ingress,
metrics-server (built in) feeds the HPA, local-path provisioner gives the MySQL PVC. The node is created by
Terraform and bootstrapped by user data, so it can be rebuilt with `terraform apply`.

## Alternatives
* EKS: managed control plane, but costs credit 24/7 and needs IAM roles I cannot create.
* k3s with 2 nodes: real node-failure drill, but double cost; the private subnet is ready for a 2nd node.
* Docker Compose on a VM: no HPA, probes, rolling updates.

## Consequences
+ Cheap, fast to rebuild, one public IP, no NAT or load balancer.
− Single point of failure: if the node stops, the app stops (no node-failure drill in this variant).
− Prometheus, Grafana, MySQL and the app share 8 GB RAM, so I set requests/limits on everything.
