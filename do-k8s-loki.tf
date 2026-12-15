locals {
  do-loki = {
    release_name = "loki"
    # In-cluster URL, used by Alloy (push) and the Grafana datasource (query).
    url = "http://loki.${kubernetes_namespace_v1.do-monitoring.metadata[0].name}.svc:3100"

    # Start of the tsdb/v13 schema period.
    # Logs before this date were written with boltdb-shipper/v11 (by Loki 2.x), which Loki 3 can still read.
    # It must be a date (UTC) in the future when the schema period is first deployed.
    tsdb_from = "2026-11-09"

    # Measured over 10 days (Nov - Dec 2026): p50 436Mi, p99 536Mi, max 631Mi.
    # On 2026-12-05, a few 5-day queries took it to ~1.1Gi with no limit set,
    # and the kubelet evicted it from a node that also runs the haxelib MySQL primary.
    memory_request_mib = 512
    memory_limit_mib   = 1024
  }
}

resource "random_string" "do-loki-bucket-suffix" {
  length  = 8
  lower   = true
  upper   = false
  special = false
}

resource "digitalocean_spaces_bucket" "loki" {
  name          = "loki-${random_string.do-loki-bucket-suffix.result}"
  region        = "fra1"
  acl           = "private"
  force_destroy = true
}

# kubectl -n monitoring create secret generic loki-do-spaces --from-literal=SPACES_KEY=FIXME --from-literal=SPACES_SECRET=FIXME
data "kubernetes_secret_v1" "loki-do-spaces" {
  provider = kubernetes.do
  metadata {
    namespace = kubernetes_namespace_v1.do-monitoring.metadata[0].name
    name      = "loki-do-spaces"
  }
}

# https://github.com/grafana/loki/tree/main/production/helm/loki
resource "helm_release" "do-loki" {
  provider = helm.do

  namespace  = kubernetes_namespace_v1.do-monitoring.metadata[0].name
  name       = local.do-loki.release_name
  repository = "https://grafana.github.io/helm-charts"
  chart      = "loki"
  version    = "7.7.0"
  values = [
    yamlencode({
      "deploymentMode" : "SingleBinary",
      "loki" : {
        # The chart hardcodes loki.image.tag (3.6.11 as of chart 7.7.0) instead of following its appVersion,
        # so bumping the chart version alone does not upgrade Loki. Keep this in step with the chart's appVersion.
        "image" : {
          "tag" : "3.6.20",
        },
        # Single tenant. Existing data (from loki-stack) is stored under the implicit tenant "fake".
        "auth_enabled" : false,
        "commonConfig" : {
          "replication_factor" : 1,
        },
        "storage" : {
          "type" : "s3",
          "bucketNames" : {
            "chunks" : digitalocean_spaces_bucket.loki.name,
            "ruler" : digitalocean_spaces_bucket.loki.name,
            "admin" : digitalocean_spaces_bucket.loki.name,
          },
          "s3" : {
            "endpoint" : "${digitalocean_spaces_bucket.loki.region}.digitaloceanspaces.com",
            "region" : digitalocean_spaces_bucket.loki.region,
            # Expanded by Loki (-config.expand-env) from the loki-do-spaces secret.
            "accessKeyId" : "$${SPACES_KEY}",
            "secretAccessKey" : "$${SPACES_SECRET}",
            "s3ForcePathStyle" : true,
          },
        },
        "schemaConfig" : {
          "configs" : [
            {
              "from" : "2021-01-01",
              "store" : "boltdb-shipper",
              "object_store" : "aws",
              "schema" : "v11",
              "index" : {
                "prefix" : "loki_",
                "period" : "24h",
              },
            },
            {
              "from" : local.do-loki.tsdb_from,
              "store" : "tsdb",
              "object_store" : "aws",
              "schema" : "v13",
              "index" : {
                "prefix" : "loki_tsdb_",
                "period" : "24h",
              },
            },
          ],
        },
        "limits_config" : {
          "retention_period" : "1440h", # 60 days
          # Headroom for Alloy re-reading the existing pod log files on first start.
          "ingestion_rate_mb" : 10,
          "ingestion_burst_size_mb" : 20,
          # A query is split into subqueries (15m each by default) that are scheduled in parallel.
          # The defaults (32, and 128 for tsdb) are sized for a cluster of queriers, not a single binary on a small node.
          "max_query_parallelism" : 8,
          "tsdb_max_query_parallelism" : 8,
        },
        "querier" : {
          # Subqueries executed at the same time. Fewer means long-range queries are slower but use less memory.
          "max_concurrent" : 2,
        },
        "compactor" : {
          "retention_enabled" : true,
          "delete_request_store" : "aws",
        },
      },
      "singleBinary" : {
        "replicas" : 1,
        "extraArgs" : ["-config.expand-env=true"],
        "extraEnvFrom" : [{
          "secretRef" : {
            "name" : data.kubernetes_secret_v1.loki-do-spaces.metadata[0].name,
          },
        }],
        # WAL, active index files, and compactor working directory
        "persistence" : {
          "enabled" : true,
          "size" : "10Gi",
          "storageClass" : "do-block-storage",
        },
        "extraEnv" : [{
          # Make the Go GC work harder as memory approaches the limit, instead of getting OOMKilled.
          "name" : "GOMEMLIMIT",
          "value" : "${floor(local.do-loki.memory_limit_mib * 0.8)}MiB",
        }],
        "resources" : {
          "requests" : {
            "cpu" : "100m",
            "memory" : "${local.do-loki.memory_request_mib}Mi",
          },
          # With a limit, a runaway query gets Loki OOMKilled and restarted in place,
          # instead of putting the node under memory pressure and getting evicted (and other pods with it).
          "limits" : {
            "memory" : "${local.do-loki.memory_limit_mib}Mi",
          },
        },
      },
      # Disable the components that are not used in the single binary mode.
      "backend" : { "replicas" : 0 },
      "read" : { "replicas" : 0 },
      "write" : { "replicas" : 0 },
      "gateway" : { "enabled" : false },
      "chunksCache" : { "enabled" : false },
      "resultsCache" : { "enabled" : false },
      "lokiCanary" : { "enabled" : false },
      "test" : { "enabled" : false },
      "ruler" : { "enabled" : false },
      "sidecar" : {
        "rules" : { "enabled" : false },
      },
    })
  ]
}

# Loki has no authentication (auth_enabled = false), so only Alloy (push) and Grafana (query) can reach it.
# Not affected: kubelet probes (Cilium allows traffic from the local node) and `kubectl port-forward`.
resource "kubernetes_network_policy_v1" "do-loki" {
  provider = kubernetes.do

  metadata {
    name      = local.do-loki.release_name
    namespace = kubernetes_namespace_v1.do-monitoring.metadata[0].name
  }

  spec {
    pod_selector {
      match_labels = {
        "app.kubernetes.io/name"     = "loki"
        "app.kubernetes.io/instance" = local.do-loki.release_name
      }
    }
    policy_types = ["Ingress"]

    ingress {
      from {
        pod_selector {
          match_labels = {
            "app.kubernetes.io/name"     = "alloy"
            "app.kubernetes.io/instance" = "alloy" # helm_release.do-alloy
          }
        }
      }
      from {
        pod_selector {
          match_labels = {
            "app.kubernetes.io/name"     = "grafana"
            "app.kubernetes.io/instance" = "prometheus-stack" # helm_release.do-prometheus
          }
        }
      }
      ports {
        protocol = "TCP"
        port     = "3100"
      }
    }

    # Loki to itself: gRPC (9095) and memberlist (7946) between its components.
    ingress {
      from {
        pod_selector {
          match_labels = {
            "app.kubernetes.io/name"     = "loki"
            "app.kubernetes.io/instance" = local.do-loki.release_name
          }
        }
      }
    }
  }
}

# Collects pod logs on every node and pushes them to Loki.
# The labels are the same as the ones produced by promtail of loki-stack,
# such that queries work across logs collected before and after the migration.
# https://github.com/grafana/alloy/tree/main/operations/helm/charts/alloy
resource "helm_release" "do-alloy" {
  provider = helm.do

  namespace  = kubernetes_namespace_v1.do-monitoring.metadata[0].name
  name       = "alloy"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "alloy"
  version    = "1.17.0"
  values = [
    yamlencode({
      # The sidecar that reloads Alloy when its ConfigMap changes.
      "configReloader" : {
        "resources" : {
          "requests" : { "cpu" : "5m", "memory" : "16Mi" }, # p50 10-22Mi, peak 22Mi
          "limits" : { "memory" : "64Mi" },
        },
      },
      "controller" : {
        "type" : "daemonset",
        "priorityClassName" : kubernetes_priority_class_v1.do-node-agent.metadata[0].name,
        "podAnnotations" : {
          # Node agent: tails /var/log on the node and keeps read positions in /var/lib/alloy.
          "clusterlint.digitalocean.com/disabled-checks" : "hostpath-volume",
        },
        "volumes" : {
          "extra" : [{
            "name" : "alloy-data",
            "hostPath" : {
              "path" : "/var/lib/alloy",
              "type" : "DirectoryOrCreate",
            },
          }],
        },
      },
      "alloy" : {
        # Keep the read positions of the log files on the node, to avoid re-sending logs when the pod restarts.
        "storagePath" : "/var/lib/alloy",
        "mounts" : {
          "varlog" : true,
          "extra" : [{
            "name" : "alloy-data",
            "mountPath" : "/var/lib/alloy",
          }],
        },
        # Resources are based on the measured usage (Nov-Dec 2026): requests ~ steady state, memory limits ~ 3x the peak.
        # No CPU limits, to avoid throttling.
        "resources" : {
          "requests" : { "cpu" : "20m", "memory" : "96Mi" }, # p50 52-105Mi depending on the node, peak 134Mi; CPU p50 6-27m
          "limits" : { "memory" : "384Mi" },
        },
        "configMap" : {
          "content" : <<-EOT
            discovery.kubernetes "pods" {
              role = "pod"
              selectors {
                role  = "pod"
                field = "spec.nodeName=" + sys.env("HOSTNAME")
              }
            }

            discovery.relabel "pods" {
              targets = discovery.kubernetes.pods.targets

              rule {
                source_labels = ["__meta_kubernetes_pod_controller_name"]
                regex         = "([0-9a-z-.]+?)(-[0-9a-f]{8,10})?"
                target_label  = "__tmp_controller_name"
              }
              rule {
                source_labels = [
                  "__meta_kubernetes_pod_label_app_kubernetes_io_name",
                  "__meta_kubernetes_pod_label_app",
                  "__tmp_controller_name",
                  "__meta_kubernetes_pod_name",
                ]
                regex        = "^;*([^;]+)(;.*)?$"
                target_label = "app"
              }
              rule {
                source_labels = [
                  "__meta_kubernetes_pod_label_app_kubernetes_io_instance",
                  "__meta_kubernetes_pod_label_release",
                ]
                regex        = "^;*([^;]+)(;.*)?$"
                target_label = "instance"
              }
              rule {
                source_labels = [
                  "__meta_kubernetes_pod_label_app_kubernetes_io_component",
                  "__meta_kubernetes_pod_label_component",
                ]
                regex        = "^;*([^;]+)(;.*)?$"
                target_label = "component"
              }
              rule {
                source_labels = ["__meta_kubernetes_pod_node_name"]
                target_label  = "node_name"
              }
              rule {
                source_labels = ["__meta_kubernetes_namespace"]
                target_label  = "namespace"
              }
              rule {
                source_labels = ["namespace", "app"]
                separator     = "/"
                target_label  = "job"
              }
              rule {
                source_labels = ["__meta_kubernetes_pod_name"]
                target_label  = "pod"
              }
              rule {
                source_labels = ["__meta_kubernetes_pod_container_name"]
                target_label  = "container"
              }
              rule {
                source_labels = ["__meta_kubernetes_pod_uid", "__meta_kubernetes_pod_container_name"]
                separator     = "/"
                replacement   = "/var/log/pods/*$1/*.log"
                target_label  = "__path__"
              }
              // static pods
              rule {
                source_labels = [
                  "__meta_kubernetes_pod_annotationpresent_kubernetes_io_config_hash",
                  "__meta_kubernetes_pod_annotation_kubernetes_io_config_hash",
                  "__meta_kubernetes_pod_container_name",
                ]
                separator    = "/"
                regex        = "true/(.*)"
                replacement  = "/var/log/pods/*$1/*.log"
                target_label = "__path__"
              }
            }

            local.file_match "pods" {
              path_targets = discovery.relabel.pods.output
            }

            loki.source.file "pods" {
              targets    = local.file_match.pods.targets
              forward_to = [loki.process.pods.receiver]
            }

            loki.process "pods" {
              stage.cri {}
              forward_to = [loki.write.default.receiver]
            }

            loki.write "default" {
              endpoint {
                url = "${local.do-loki.url}/loki/api/v1/push"
                // Keep retrying for ~6 hours (backoff doubles from 500ms up to max_backoff_period)
                // before dropping a batch, so a Loki restart/upgrade/outage doesn't lose logs.
                // While retrying, Alloy stops reading, and the logs wait in the pod log files on the node.
                max_backoff_period  = "5m"
                max_backoff_retries = 80
              }
            }
          EOT
        },
      },
    })
  ]

  depends_on = [
    helm_release.do-loki,
  ]
}
