locals {
  do_cluster_name = local.stack_name
}

resource "digitalocean_kubernetes_cluster" "cluster" {
  name         = local.do_cluster_name
  region       = "lon1"

  # run `mise run update-k8s-version` to update this value to match the live cluster
  version      = "1.34.13-do.1"
  auto_upgrade = true


  # List available Droplet sizes by `doctl compute size list`
  node_pool {
    name       = "worker-pool"
    size       = "s-2vcpu-4gb"
    auto_scale = true
    min_nodes  = 3
    max_nodes  = 5
  }

  lifecycle {
    prevent_destroy = true
  }
}

# resource "digitalocean_kubernetes_node_pool" "s-4vcpu-8gb" {
#   cluster_id = digitalocean_kubernetes_cluster.cluster.id
#   name       = "s-4vcpu-8gb"
#   size       = "s-4vcpu-8gb"
#   node_count = 1
# }

provider "kubernetes" {
  alias = "do"

  # run `mise run get-kubeconfig` to generate this file
  config_path = "./kubeconfig_do"
}

provider "helm" {
  alias = "do"
  kubernetes = {
    config_path = "./kubeconfig_do"
  }
}

resource "kubernetes_namespace_v1" "do-monitoring" {
  provider = kubernetes.do
  metadata {
    name = "monitoring"
  }
}

# For our own node agent DaemonSets (alloy, node-exporter).
# A DaemonSet pod can only run on its own node, and the cluster autoscaler doesn't add nodes for it.
# When a node is replaced (e.g. by an automatic k8s upgrade), regular pods may fill the new node first,
# leaving the node agent Pending forever. With this priority it preempts a regular pod instead,
# which then reschedules elsewhere (or triggers a scale-up).
# Kept well below the built-in system-cluster-critical (2000000000).
resource "kubernetes_priority_class_v1" "do-node-agent" {
  provider = kubernetes.do
  metadata {
    name = "node-agent"
  }
  value             = 1000000
  global_default    = false
  preemption_policy = "PreemptLowerPriority"
  description       = "Node agent DaemonSets (alloy, node-exporter) that must run on every node."
}

# For pods that are fine to restart at any time (grafana, dev workloads).
# Pods without a priority class get 0, so when a pod needs room on a full node
# (e.g. a node-agent pod, or a prod pod during a rollout), the scheduler preempts these first.
# A preempted pod goes Pending and triggers a scale-up by itself.
# Keep it at -10 or above: the cluster autoscaler treats pods below -10 as expendable
# (--expendable-pods-priority-cutoff), and wouldn't add a node for them.
resource "kubernetes_priority_class_v1" "do-best-effort" {
  provider = kubernetes.do
  metadata {
    name = "best-effort"
  }
  value             = -1
  global_default    = false
  preemption_policy = "PreemptLowerPriority"
  description       = "Pods that are fine to restart at any time (grafana, dev workloads). Preempted first."
}

resource "kubernetes_secret_v1" "do-k8s-imagepullsecrets" {
  provider = kubernetes.do
  metadata {
    name = "dockerhub-imagepullsecrets"
  }
  data = {
    ".dockerconfigjson" = jsonencode({
      auths = {
        "https://index.docker.io/v1/" = {
          username = "haxeci"
          password = data.aws_ssm_parameter.do-k8s-imagepullsecrets.value
          email    = "haxe-ci@onthewings.net"
          auth     = base64encode("haxeci:${data.aws_ssm_parameter.do-k8s-imagepullsecrets.value}")
        }
      }
    })
  }
  type = "kubernetes.io/dockerconfigjson"
}
