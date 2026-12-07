resource "kubernetes_manifest" "customresourcedefinition_servicemonitors_monitoring_coreos_com" {
  manifest = {
    "apiVersion" = "apiextensions.k8s.io/v1"
    "kind" = "CustomResourceDefinition"
    "metadata" = {
      "annotations" = {
        "controller-gen.kubebuilder.io/version" = "v0.23.0"
        "operator.prometheus.io/version" = "0.95.2"
      }
      "name" = "servicemonitors.monitoring.coreos.com"
    }
    "spec" = {
      "group" = "monitoring.coreos.com"
      "names" = {
        "categories" = [
          "prometheus-operator",
        ]
        "kind" = "ServiceMonitor"
        "listKind" = "ServiceMonitorList"
        "plural" = "servicemonitors"
        "shortNames" = [
          "smon",
        ]
        "singular" = "servicemonitor"
      }
      "scope" = "Namespaced"
      "versions" = [
        {
          "name" = "v1"
          "schema" = {
            "openAPIV3Schema" = {
              "description" = <<-EOT
              The `ServiceMonitor` custom resource definition (CRD) defines how `Prometheus` and `PrometheusAgent` can scrape metrics from a group of services.
              Among other things, it allows to specify:
              * The services to scrape via label selectors.
              * The container ports to scrape.
              * Authentication credentials to use.
              * Target and metric relabeling.
              
              `Prometheus` and `PrometheusAgent` objects select `ServiceMonitor` objects using label and namespace selectors.
              
              Service targets that aren't backed by Pods (for instance manually managed
              Endpoints or EndpointSlices) can only be scraped when the endpoint selects
              the service port with `port` instead of `targetPort` and `filterRunning` is
              set to `false`. Manually created Pods have no such restriction.
              
              For targets that aren't backed by Pods, you can also consider using the
              `ScrapeConfig` CRD.
              EOT
              "properties" = {
                "apiVersion" = {
                  "description" = <<-EOT
                  APIVersion defines the versioned schema of this representation of an object.
                  Servers should convert recognized schemas to the latest internal value, and
                  may reject unrecognized values.
                  More info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#resources
                  EOT
                  "type" = "string"
                }
                "kind" = {
                  "description" = <<-EOT
                  Kind is a string value representing the REST resource this object represents.
                  Servers may infer this from the endpoint the client submits requests to.
                  Cannot be updated.
                  In CamelCase.
                  More info: https://git.k8s.io/community/contributors/devel/sig-architecture/api-conventions.md#types-kinds
                  EOT
                  "type" = "string"
                }
                "metadata" = {
                  "type" = "object"
                }
                "spec" = {
                  "description" = <<-EOT
                  spec defines the specification of desired Service selection for target discovery by
                  Prometheus.
                  EOT
                  "properties" = {
                    "attachMetadata" = {
                      "description" = <<-EOT
                      attachMetadata defines additional metadata which is added to the
                      discovered targets.
                      
                      It requires Prometheus >= v2.37.0.
                      EOT
                      "properties" = {
                        "node" = {
                          "description" = <<-EOT
                          node when set to true, Prometheus attaches node metadata to the discovered
                          targets.
                          
                          The Prometheus service account must have the `list` and `watch`
                          permissions on the `Nodes` objects.
                          
                          Node metadata labels are not automatically added to scraped metrics. They are
                          exposed as `__meta_kubernetes_node_*` labels and can be copied to timeseries
                          with relabeling configuration.
                          EOT
                          "type" = "boolean"
                        }
                      }
                      "type" = "object"
                    }
                    "bodySizeLimit" = {
                      "description" = <<-EOT
                      bodySizeLimit when defined, bodySizeLimit specifies a job level limit on the size
                      of uncompressed response body that will be accepted by Prometheus.
                      
                      It requires Prometheus >= v2.28.0.
                      EOT
                      "pattern" = "(^0|([0-9]*[.])?[0-9]+((K|M|G|T|E|P)i?)?B)$"
                      "type" = "string"
                    }
                    "convertClassicHistogramsToNHCB" = {
                      "description" = <<-EOT
                      convertClassicHistogramsToNHCB defines whether to convert all scraped classic histograms into a native histogram with custom buckets.
                      It requires Prometheus >= v3.0.0.
                      EOT
                      "type" = "boolean"
                    }
                    "endpoints" = {
                      "description" = <<-EOT
                      endpoints defines the list of endpoints part of this ServiceMonitor.
                      Defines how to scrape metrics from Kubernetes [Endpoints](https://kubernetes.io/docs/concepts/services-networking/service/#endpoints) objects.
                      In most cases, an Endpoints object is backed by a Kubernetes [Service](https://kubernetes.io/docs/concepts/services-networking/service/) object with the same name and labels.
                      EOT
                      "items" = {
                        "description" = <<-EOT
                        Endpoint defines an endpoint serving Prometheus metrics to be scraped by
                        Prometheus.
                        EOT
                        "properties" = {
                          "authorization" = {
                            "description" = <<-EOT
                            authorization configures the Authorization header credentials used by
                            the client.
                            
                            Cannot be set at the same time as `basicAuth`, `bearerTokenSecret` or `oauth2`.
                            EOT
                            "properties" = {
                              "credentials" = {
                                "description" = "credentials defines a key of a Secret in the namespace that contains the credentials for authentication."
                                "properties" = {
                                  "key" = {
                                    "description" = "The key of the secret to select from.  Must be a valid secret key."
                                    "type" = "string"
                                  }
                                  "name" = {
                                    "default" = ""
                                    "description" = <<-EOT
                                    Name of the referent.
                                    This field is effectively required, but due to backwards compatibility is
                                    allowed to be empty. Instances of this type with an empty value here are
                                    almost certainly wrong.
                                    More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                    EOT
                                    "type" = "string"
                                  }
                                  "optional" = {
                                    "description" = "Specify whether the Secret or its key must be defined"
                                    "type" = "boolean"
                                  }
                                }
                                "required" = [
                                  "key",
                                ]
                                "type" = "object"
                                "x-kubernetes-map-type" = "atomic"
                              }
                              "type" = {
                                "description" = <<-EOT
                                type defines the authentication type. The value is case-insensitive.
                                
                                "Basic" is not a supported value.
                                
                                Default: "Bearer"
                                EOT
                                "type" = "string"
                              }
                            }
                            "type" = "object"
                          }
                          "basicAuth" = {
                            "description" = <<-EOT
                            basicAuth defines the Basic Authentication credentials used by the
                            client.
                            
                            Cannot be set at the same time as `authorization`, `bearerTokenSecret` or `oauth2`.
                            EOT
                            "properties" = {
                              "password" = {
                                "description" = <<-EOT
                                password defines a key of a Secret containing the password for
                                authentication.
                                EOT
                                "properties" = {
                                  "key" = {
                                    "description" = "The key of the secret to select from.  Must be a valid secret key."
                                    "type" = "string"
                                  }
                                  "name" = {
                                    "default" = ""
                                    "description" = <<-EOT
                                    Name of the referent.
                                    This field is effectively required, but due to backwards compatibility is
                                    allowed to be empty. Instances of this type with an empty value here are
                                    almost certainly wrong.
                                    More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                    EOT
                                    "type" = "string"
                                  }
                                  "optional" = {
                                    "description" = "Specify whether the Secret or its key must be defined"
                                    "type" = "boolean"
                                  }
                                }
                                "required" = [
                                  "key",
                                ]
                                "type" = "object"
                                "x-kubernetes-map-type" = "atomic"
                              }
                              "username" = {
                                "description" = <<-EOT
                                username defines a key of a Secret containing the username for
                                authentication.
                                EOT
                                "properties" = {
                                  "key" = {
                                    "description" = "The key of the secret to select from.  Must be a valid secret key."
                                    "type" = "string"
                                  }
                                  "name" = {
                                    "default" = ""
                                    "description" = <<-EOT
                                    Name of the referent.
                                    This field is effectively required, but due to backwards compatibility is
                                    allowed to be empty. Instances of this type with an empty value here are
                                    almost certainly wrong.
                                    More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                    EOT
                                    "type" = "string"
                                  }
                                  "optional" = {
                                    "description" = "Specify whether the Secret or its key must be defined"
                                    "type" = "boolean"
                                  }
                                }
                                "required" = [
                                  "key",
                                ]
                                "type" = "object"
                                "x-kubernetes-map-type" = "atomic"
                              }
                            }
                            "type" = "object"
                          }
                          "bearerTokenFile" = {
                            "description" = <<-EOT
                            bearerTokenFile defines the file to read bearer token for scraping the target.
                            
                            Deprecated: use `authorization` instead.
                            EOT
                            "type" = "string"
                          }
                          "bearerTokenSecret" = {
                            "description" = <<-EOT
                            bearerTokenSecret defines a key of a Secret containing the bearer token
                            used by the client for authentication. The secret needs to be in the
                            same namespace as the custom resource and readable by the Prometheus
                            Operator.
                            
                            Cannot be set at the same time as `authorization`, `basicAuth` or `oauth2`.
                            
                            Deprecated: use `authorization` instead.
                            EOT
                            "properties" = {
                              "key" = {
                                "description" = "The key of the secret to select from.  Must be a valid secret key."
                                "type" = "string"
                              }
                              "name" = {
                                "default" = ""
                                "description" = <<-EOT
                                Name of the referent.
                                This field is effectively required, but due to backwards compatibility is
                                allowed to be empty. Instances of this type with an empty value here are
                                almost certainly wrong.
                                More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                EOT
                                "type" = "string"
                              }
                              "optional" = {
                                "description" = "Specify whether the Secret or its key must be defined"
                                "type" = "boolean"
                              }
                            }
                            "required" = [
                              "key",
                            ]
                            "type" = "object"
                            "x-kubernetes-map-type" = "atomic"
                          }
                          "enableHttp2" = {
                            "description" = "enableHttp2 can be used to disable HTTP2."
                            "type" = "boolean"
                          }
                          "filterRunning" = {
                            "description" = <<-EOT
                            filterRunning when true, the pods which are not running (e.g. either in Failed or
                            Succeeded state) are dropped during the target discovery.
                            
                            If unset, the filtering is enabled.
                            
                            More info: https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/#pod-phase
                            EOT
                            "type" = "boolean"
                          }
                          "followRedirects" = {
                            "description" = <<-EOT
                            followRedirects defines whether the client should follow HTTP 3xx
                            redirects.
                            EOT
                            "type" = "boolean"
                          }
                          "honorLabels" = {
                            "description" = <<-EOT
                            honorLabels defines when true the metric's labels when they collide
                            with the target's labels.
                            EOT
                            "type" = "boolean"
                          }
                          "honorTimestamps" = {
                            "description" = <<-EOT
                            honorTimestamps defines whether Prometheus preserves the timestamps
                            when exposed by the target.
                            EOT
                            "type" = "boolean"
                          }
                          "interval" = {
                            "description" = <<-EOT
                            interval at which Prometheus scrapes the metrics from the target.
                            
                            If empty, Prometheus uses the global scrape interval.
                            EOT
                            "pattern" = "^(0|(([0-9]+)y)?(([0-9]+)w)?(([0-9]+)d)?(([0-9]+)h)?(([0-9]+)m)?(([0-9]+)s)?(([0-9]+)ms)?)$"
                            "type" = "string"
                          }
                          "metricRelabelings" = {
                            "description" = <<-EOT
                            metricRelabelings defines the relabeling rules to apply to the
                            samples before ingestion.
                            EOT
                            "items" = {
                              "description" = <<-EOT
                              RelabelConfig allows dynamic rewriting of the label set for targets, alerts,
                              scraped samples and remote write samples.
                              
                              More info: https://prometheus.io/docs/prometheus/latest/configuration/configuration/#relabel_config
                              EOT
                              "properties" = {
                                "action" = {
                                  "default" = "replace"
                                  "description" = <<-EOT
                                  action to perform based on the regex matching.
                                  
                                  `Uppercase` and `Lowercase` actions require Prometheus >= v2.36.0.
                                  `DropEqual` and `KeepEqual` actions require Prometheus >= v2.41.0.
                                  
                                  Default: "Replace"
                                  EOT
                                  "enum" = [
                                    "replace",
                                    "Replace",
                                    "keep",
                                    "Keep",
                                    "drop",
                                    "Drop",
                                    "hashmod",
                                    "HashMod",
                                    "labelmap",
                                    "LabelMap",
                                    "labeldrop",
                                    "LabelDrop",
                                    "labelkeep",
                                    "LabelKeep",
                                    "lowercase",
                                    "Lowercase",
                                    "uppercase",
                                    "Uppercase",
                                    "keepequal",
                                    "KeepEqual",
                                    "dropequal",
                                    "DropEqual",
                                  ]
                                  "type" = "string"
                                }
                                "modulus" = {
                                  "description" = <<-EOT
                                  modulus to take of the hash of the source label values.
                                  
                                  Only applicable when the action is `HashMod`.
                                  EOT
                                  "format" = "int64"
                                  "minimum" = 0
                                  "type" = "integer"
                                }
                                "regex" = {
                                  "description" = "regex defines the regular expression against which the extracted value is matched."
                                  "type" = "string"
                                }
                                "replacement" = {
                                  "description" = <<-EOT
                                  replacement value against which a Replace action is performed if the
                                  regular expression matches.
                                  
                                  Regex capture groups are available.
                                  EOT
                                  "type" = "string"
                                }
                                "separator" = {
                                  "description" = "separator defines the string between concatenated SourceLabels."
                                  "type" = "string"
                                }
                                "sourceLabels" = {
                                  "description" = <<-EOT
                                  sourceLabels defines the source labels select values from existing labels. Their content is
                                  concatenated using the configured Separator and matched against the
                                  configured regular expression.
                                  EOT
                                  "items" = {
                                    "description" = <<-EOT
                                    LabelName is a valid Prometheus label name.
                                    For Prometheus 3.x, a label name is valid if it contains UTF-8 characters.
                                    For Prometheus 2.x, a label name is only valid if it contains ASCII characters, letters, numbers, as well as underscores.
                                    EOT
                                    "type" = "string"
                                  }
                                  "type" = "array"
                                }
                                "targetLabel" = {
                                  "description" = <<-EOT
                                  targetLabel defines the label to which the resulting string is written in a replacement.
                                  
                                  It is mandatory for `Replace`, `HashMod`, `Lowercase`, `Uppercase`,
                                  `KeepEqual` and `DropEqual` actions.
                                  
                                  Regex capture groups are available.
                                  EOT
                                  "type" = "string"
                                }
                              }
                              "type" = "object"
                            }
                            "type" = "array"
                          }
                          "noProxy" = {
                            "description" = <<-EOT
                            noProxy defines a comma-separated string that can contain IPs, CIDR notation, domain names
                            that should be excluded from proxying. IP and domain names can
                            contain port numbers.
                            
                            It requires Prometheus >= v2.43.0, Alertmanager >= v0.25.0 or Thanos >= v0.32.0.
                            EOT
                            "type" = "string"
                          }
                          "oauth2" = {
                            "description" = <<-EOT
                            oauth2 defines the OAuth2 settings used by the client.
                            
                            It requires Prometheus >= 2.27.0.
                            
                            Cannot be set at the same time as `authorization`, `basicAuth` or `bearerTokenSecret`.
                            EOT
                            "properties" = {
                              "clientId" = {
                                "description" = <<-EOT
                                clientId defines a key of a Secret or ConfigMap containing the
                                OAuth2 client's ID.
                                EOT
                                "properties" = {
                                  "configMap" = {
                                    "description" = "configMap defines the ConfigMap containing data to use for the targets."
                                    "properties" = {
                                      "key" = {
                                        "description" = <<-EOT
                                        The key to select from the ConfigMap's Data field.
                                        Keys in the BinaryData field are not currently propagated to container env vars.
                                        EOT
                                        "type" = "string"
                                      }
                                      "name" = {
                                        "default" = ""
                                        "description" = <<-EOT
                                        Name of the referent.
                                        This field is effectively required, but due to backwards compatibility is
                                        allowed to be empty. Instances of this type with an empty value here are
                                        almost certainly wrong.
                                        More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                        EOT
                                        "type" = "string"
                                      }
                                      "optional" = {
                                        "description" = "Specify whether the ConfigMap or its key must be defined"
                                        "type" = "boolean"
                                      }
                                    }
                                    "required" = [
                                      "key",
                                    ]
                                    "type" = "object"
                                    "x-kubernetes-map-type" = "atomic"
                                  }
                                  "secret" = {
                                    "description" = "secret defines the Secret containing data to use for the targets."
                                    "properties" = {
                                      "key" = {
                                        "description" = "The key of the secret to select from.  Must be a valid secret key."
                                        "type" = "string"
                                      }
                                      "name" = {
                                        "default" = ""
                                        "description" = <<-EOT
                                        Name of the referent.
                                        This field is effectively required, but due to backwards compatibility is
                                        allowed to be empty. Instances of this type with an empty value here are
                                        almost certainly wrong.
                                        More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                        EOT
                                        "type" = "string"
                                      }
                                      "optional" = {
                                        "description" = "Specify whether the Secret or its key must be defined"
                                        "type" = "boolean"
                                      }
                                    }
                                    "required" = [
                                      "key",
                                    ]
                                    "type" = "object"
                                    "x-kubernetes-map-type" = "atomic"
                                  }
                                }
                                "type" = "object"
                              }
                              "clientSecret" = {
                                "description" = <<-EOT
                                clientSecret defines a key of a Secret containing the OAuth2
                                client's secret.
                                EOT
                                "properties" = {
                                  "key" = {
                                    "description" = "The key of the secret to select from.  Must be a valid secret key."
                                    "type" = "string"
                                  }
                                  "name" = {
                                    "default" = ""
                                    "description" = <<-EOT
                                    Name of the referent.
                                    This field is effectively required, but due to backwards compatibility is
                                    allowed to be empty. Instances of this type with an empty value here are
                                    almost certainly wrong.
                                    More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                    EOT
                                    "type" = "string"
                                  }
                                  "optional" = {
                                    "description" = "Specify whether the Secret or its key must be defined"
                                    "type" = "boolean"
                                  }
                                }
                                "required" = [
                                  "key",
                                ]
                                "type" = "object"
                                "x-kubernetes-map-type" = "atomic"
                              }
                              "endpointParams" = {
                                "additionalProperties" = {
                                  "type" = "string"
                                }
                                "description" = <<-EOT
                                endpointParams configures the HTTP parameters to append to the token
                                URL.
                                EOT
                                "type" = "object"
                              }
                              "noProxy" = {
                                "description" = <<-EOT
                                noProxy defines a comma-separated string that can contain IPs, CIDR notation, domain names
                                that should be excluded from proxying. IP and domain names can
                                contain port numbers.
                                
                                It requires Prometheus >= v2.43.0, Alertmanager >= v0.25.0 or Thanos >= v0.32.0.
                                EOT
                                "type" = "string"
                              }
                              "proxyConnectHeader" = {
                                "additionalProperties" = {
                                  "items" = {
                                    "description" = "SecretKeySelector selects a key of a Secret."
                                    "properties" = {
                                      "key" = {
                                        "description" = "The key of the secret to select from.  Must be a valid secret key."
                                        "type" = "string"
                                      }
                                      "name" = {
                                        "default" = ""
                                        "description" = <<-EOT
                                        Name of the referent.
                                        This field is effectively required, but due to backwards compatibility is
                                        allowed to be empty. Instances of this type with an empty value here are
                                        almost certainly wrong.
                                        More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                        EOT
                                        "type" = "string"
                                      }
                                      "optional" = {
                                        "description" = "Specify whether the Secret or its key must be defined"
                                        "type" = "boolean"
                                      }
                                    }
                                    "required" = [
                                      "key",
                                    ]
                                    "type" = "object"
                                    "x-kubernetes-map-type" = "atomic"
                                  }
                                  "type" = "array"
                                }
                                "description" = <<-EOT
                                proxyConnectHeader optionally specifies headers to send to
                                proxies during CONNECT requests.
                                
                                It requires Prometheus >= v2.43.0, Alertmanager >= v0.25.0 or Thanos >= v0.32.0.
                                EOT
                                "type" = "object"
                                "x-kubernetes-map-type" = "atomic"
                              }
                              "proxyFromEnvironment" = {
                                "description" = <<-EOT
                                proxyFromEnvironment defines whether to use the proxy configuration defined by environment variables (HTTP_PROXY, HTTPS_PROXY, and NO_PROXY).
                                
                                It requires Prometheus >= v2.43.0, Alertmanager >= v0.25.0 or Thanos >= v0.32.0.
                                EOT
                                "type" = "boolean"
                              }
                              "proxyUrl" = {
                                "description" = "proxyUrl defines the HTTP proxy server to use."
                                "pattern" = "^(http|https|socks5)://.+$"
                                "type" = "string"
                              }
                              "scopes" = {
                                "description" = "scopes defines the OAuth2 scopes used for the token request."
                                "items" = {
                                  "type" = "string"
                                }
                                "type" = "array"
                              }
                              "tlsConfig" = {
                                "description" = <<-EOT
                                tlsConfig defines the TLS configuration to use when connecting to the OAuth2 server.
                                It requires Prometheus >= v2.43.0.
                                EOT
                                "properties" = {
                                  "ca" = {
                                    "description" = "ca defines the Certificate authority used when verifying server certificates."
                                    "properties" = {
                                      "configMap" = {
                                        "description" = "configMap defines the ConfigMap containing data to use for the targets."
                                        "properties" = {
                                          "key" = {
                                            "description" = <<-EOT
                                            The key to select from the ConfigMap's Data field.
                                            Keys in the BinaryData field are not currently propagated to container env vars.
                                            EOT
                                            "type" = "string"
                                          }
                                          "name" = {
                                            "default" = ""
                                            "description" = <<-EOT
                                            Name of the referent.
                                            This field is effectively required, but due to backwards compatibility is
                                            allowed to be empty. Instances of this type with an empty value here are
                                            almost certainly wrong.
                                            More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                            EOT
                                            "type" = "string"
                                          }
                                          "optional" = {
                                            "description" = "Specify whether the ConfigMap or its key must be defined"
                                            "type" = "boolean"
                                          }
                                        }
                                        "required" = [
                                          "key",
                                        ]
                                        "type" = "object"
                                        "x-kubernetes-map-type" = "atomic"
                                      }
                                      "secret" = {
                                        "description" = "secret defines the Secret containing data to use for the targets."
                                        "properties" = {
                                          "key" = {
                                            "description" = "The key of the secret to select from.  Must be a valid secret key."
                                            "type" = "string"
                                          }
                                          "name" = {
                                            "default" = ""
                                            "description" = <<-EOT
                                            Name of the referent.
                                            This field is effectively required, but due to backwards compatibility is
                                            allowed to be empty. Instances of this type with an empty value here are
                                            almost certainly wrong.
                                            More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                            EOT
                                            "type" = "string"
                                          }
                                          "optional" = {
                                            "description" = "Specify whether the Secret or its key must be defined"
                                            "type" = "boolean"
                                          }
                                        }
                                        "required" = [
                                          "key",
                                        ]
                                        "type" = "object"
                                        "x-kubernetes-map-type" = "atomic"
                                      }
                                    }
                                    "type" = "object"
                                  }
                                  "cert" = {
                                    "description" = "cert defines the Client certificate to present when doing client-authentication."
                                    "properties" = {
                                      "configMap" = {
                                        "description" = "configMap defines the ConfigMap containing data to use for the targets."
                                        "properties" = {
                                          "key" = {
                                            "description" = <<-EOT
                                            The key to select from the ConfigMap's Data field.
                                            Keys in the BinaryData field are not currently propagated to container env vars.
                                            EOT
                                            "type" = "string"
                                          }
                                          "name" = {
                                            "default" = ""
                                            "description" = <<-EOT
                                            Name of the referent.
                                            This field is effectively required, but due to backwards compatibility is
                                            allowed to be empty. Instances of this type with an empty value here are
                                            almost certainly wrong.
                                            More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                            EOT
                                            "type" = "string"
                                          }
                                          "optional" = {
                                            "description" = "Specify whether the ConfigMap or its key must be defined"
                                            "type" = "boolean"
                                          }
                                        }
                                        "required" = [
                                          "key",
                                        ]
                                        "type" = "object"
                                        "x-kubernetes-map-type" = "atomic"
                                      }
                                      "secret" = {
                                        "description" = "secret defines the Secret containing data to use for the targets."
                                        "properties" = {
                                          "key" = {
                                            "description" = "The key of the secret to select from.  Must be a valid secret key."
                                            "type" = "string"
                                          }
                                          "name" = {
                                            "default" = ""
                                            "description" = <<-EOT
                                            Name of the referent.
                                            This field is effectively required, but due to backwards compatibility is
                                            allowed to be empty. Instances of this type with an empty value here are
                                            almost certainly wrong.
                                            More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                            EOT
                                            "type" = "string"
                                          }
                                          "optional" = {
                                            "description" = "Specify whether the Secret or its key must be defined"
                                            "type" = "boolean"
                                          }
                                        }
                                        "required" = [
                                          "key",
                                        ]
                                        "type" = "object"
                                        "x-kubernetes-map-type" = "atomic"
                                      }
                                    }
                                    "type" = "object"
                                  }
                                  "insecureSkipVerify" = {
                                    "description" = "insecureSkipVerify defines how to disable target certificate validation."
                                    "type" = "boolean"
                                  }
                                  "keySecret" = {
                                    "description" = "keySecret defines the Secret containing the client key file for the targets."
                                    "properties" = {
                                      "key" = {
                                        "description" = "The key of the secret to select from.  Must be a valid secret key."
                                        "type" = "string"
                                      }
                                      "name" = {
                                        "default" = ""
                                        "description" = <<-EOT
                                        Name of the referent.
                                        This field is effectively required, but due to backwards compatibility is
                                        allowed to be empty. Instances of this type with an empty value here are
                                        almost certainly wrong.
                                        More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                        EOT
                                        "type" = "string"
                                      }
                                      "optional" = {
                                        "description" = "Specify whether the Secret or its key must be defined"
                                        "type" = "boolean"
                                      }
                                    }
                                    "required" = [
                                      "key",
                                    ]
                                    "type" = "object"
                                    "x-kubernetes-map-type" = "atomic"
                                  }
                                  "maxVersion" = {
                                    "description" = <<-EOT
                                    maxVersion defines the maximum acceptable TLS version.
                                    
                                    It requires Prometheus >= v2.41.0 or Thanos >= v0.31.0.
                                    EOT
                                    "enum" = [
                                      "TLS10",
                                      "TLS11",
                                      "TLS12",
                                      "TLS13",
                                    ]
                                    "type" = "string"
                                  }
                                  "minVersion" = {
                                    "description" = <<-EOT
                                    minVersion defines the minimum acceptable TLS version.
                                    
                                    It requires Prometheus >= v2.35.0 or Thanos >= v0.28.0.
                                    EOT
                                    "enum" = [
                                      "TLS10",
                                      "TLS11",
                                      "TLS12",
                                      "TLS13",
                                    ]
                                    "type" = "string"
                                  }
                                  "serverName" = {
                                    "description" = "serverName is used to verify the hostname for the targets."
                                    "type" = "string"
                                  }
                                }
                                "type" = "object"
                              }
                              "tokenUrl" = {
                                "description" = "tokenUrl defines the URL to fetch the token from."
                                "pattern" = "^(http|https)://.+$"
                                "type" = "string"
                              }
                            }
                            "required" = [
                              "clientId",
                              "clientSecret",
                              "tokenUrl",
                            ]
                            "type" = "object"
                          }
                          "params" = {
                            "additionalProperties" = {
                              "items" = {
                                "type" = "string"
                              }
                              "type" = "array"
                            }
                            "description" = "params define optional HTTP URL parameters."
                            "type" = "object"
                          }
                          "path" = {
                            "description" = <<-EOT
                            path defines the HTTP path from which to scrape for metrics.
                            
                            If empty, Prometheus uses the default value (e.g. `/metrics`).
                            EOT
                            "type" = "string"
                          }
                          "port" = {
                            "description" = <<-EOT
                            port defines the name of the Service port which this endpoint refers to
                            (e.g. `.spec.ports[].name`).
                            
                            It takes precedence over `targetPort`.
                            EOT
                            "type" = "string"
                          }
                          "proxyConnectHeader" = {
                            "additionalProperties" = {
                              "items" = {
                                "description" = "SecretKeySelector selects a key of a Secret."
                                "properties" = {
                                  "key" = {
                                    "description" = "The key of the secret to select from.  Must be a valid secret key."
                                    "type" = "string"
                                  }
                                  "name" = {
                                    "default" = ""
                                    "description" = <<-EOT
                                    Name of the referent.
                                    This field is effectively required, but due to backwards compatibility is
                                    allowed to be empty. Instances of this type with an empty value here are
                                    almost certainly wrong.
                                    More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                    EOT
                                    "type" = "string"
                                  }
                                  "optional" = {
                                    "description" = "Specify whether the Secret or its key must be defined"
                                    "type" = "boolean"
                                  }
                                }
                                "required" = [
                                  "key",
                                ]
                                "type" = "object"
                                "x-kubernetes-map-type" = "atomic"
                              }
                              "type" = "array"
                            }
                            "description" = <<-EOT
                            proxyConnectHeader optionally specifies headers to send to
                            proxies during CONNECT requests.
                            
                            It requires Prometheus >= v2.43.0, Alertmanager >= v0.25.0 or Thanos >= v0.32.0.
                            EOT
                            "type" = "object"
                            "x-kubernetes-map-type" = "atomic"
                          }
                          "proxyFromEnvironment" = {
                            "description" = <<-EOT
                            proxyFromEnvironment defines whether to use the proxy configuration defined by environment variables (HTTP_PROXY, HTTPS_PROXY, and NO_PROXY).
                            
                            It requires Prometheus >= v2.43.0, Alertmanager >= v0.25.0 or Thanos >= v0.32.0.
                            EOT
                            "type" = "boolean"
                          }
                          "proxyUrl" = {
                            "description" = "proxyUrl defines the HTTP proxy server to use."
                            "pattern" = "^(http|https|socks5)://.+$"
                            "type" = "string"
                          }
                          "relabelings" = {
                            "description" = <<-EOT
                            relabelings defines the relabeling rules to apply the target's
                            metadata labels.
                            
                            The Operator automatically adds relabelings for a few standard Kubernetes fields.
                            
                            The original scrape job's name is available via the `__tmp_prometheus_job_name` label.
                            
                            More info: https://prometheus.io/docs/prometheus/latest/configuration/configuration/#relabel_config
                            EOT
                            "items" = {
                              "description" = <<-EOT
                              RelabelConfig allows dynamic rewriting of the label set for targets, alerts,
                              scraped samples and remote write samples.
                              
                              More info: https://prometheus.io/docs/prometheus/latest/configuration/configuration/#relabel_config
                              EOT
                              "properties" = {
                                "action" = {
                                  "default" = "replace"
                                  "description" = <<-EOT
                                  action to perform based on the regex matching.
                                  
                                  `Uppercase` and `Lowercase` actions require Prometheus >= v2.36.0.
                                  `DropEqual` and `KeepEqual` actions require Prometheus >= v2.41.0.
                                  
                                  Default: "Replace"
                                  EOT
                                  "enum" = [
                                    "replace",
                                    "Replace",
                                    "keep",
                                    "Keep",
                                    "drop",
                                    "Drop",
                                    "hashmod",
                                    "HashMod",
                                    "labelmap",
                                    "LabelMap",
                                    "labeldrop",
                                    "LabelDrop",
                                    "labelkeep",
                                    "LabelKeep",
                                    "lowercase",
                                    "Lowercase",
                                    "uppercase",
                                    "Uppercase",
                                    "keepequal",
                                    "KeepEqual",
                                    "dropequal",
                                    "DropEqual",
                                  ]
                                  "type" = "string"
                                }
                                "modulus" = {
                                  "description" = <<-EOT
                                  modulus to take of the hash of the source label values.
                                  
                                  Only applicable when the action is `HashMod`.
                                  EOT
                                  "format" = "int64"
                                  "minimum" = 0
                                  "type" = "integer"
                                }
                                "regex" = {
                                  "description" = "regex defines the regular expression against which the extracted value is matched."
                                  "type" = "string"
                                }
                                "replacement" = {
                                  "description" = <<-EOT
                                  replacement value against which a Replace action is performed if the
                                  regular expression matches.
                                  
                                  Regex capture groups are available.
                                  EOT
                                  "type" = "string"
                                }
                                "separator" = {
                                  "description" = "separator defines the string between concatenated SourceLabels."
                                  "type" = "string"
                                }
                                "sourceLabels" = {
                                  "description" = <<-EOT
                                  sourceLabels defines the source labels select values from existing labels. Their content is
                                  concatenated using the configured Separator and matched against the
                                  configured regular expression.
                                  EOT
                                  "items" = {
                                    "description" = <<-EOT
                                    LabelName is a valid Prometheus label name.
                                    For Prometheus 3.x, a label name is valid if it contains UTF-8 characters.
                                    For Prometheus 2.x, a label name is only valid if it contains ASCII characters, letters, numbers, as well as underscores.
                                    EOT
                                    "type" = "string"
                                  }
                                  "type" = "array"
                                }
                                "targetLabel" = {
                                  "description" = <<-EOT
                                  targetLabel defines the label to which the resulting string is written in a replacement.
                                  
                                  It is mandatory for `Replace`, `HashMod`, `Lowercase`, `Uppercase`,
                                  `KeepEqual` and `DropEqual` actions.
                                  
                                  Regex capture groups are available.
                                  EOT
                                  "type" = "string"
                                }
                              }
                              "type" = "object"
                            }
                            "type" = "array"
                          }
                          "scheme" = {
                            "description" = "scheme defines the HTTP scheme to use when scraping the metrics."
                            "enum" = [
                              "http",
                              "https",
                              "HTTP",
                              "HTTPS",
                            ]
                            "type" = "string"
                          }
                          "scrapeTimeout" = {
                            "description" = <<-EOT
                            scrapeTimeout defines the timeout after which Prometheus considers the scrape to be failed.
                            
                            If empty, Prometheus uses the global scrape timeout unless it is less
                            than the target's scrape interval value in which the latter is used.
                            The value cannot be greater than the scrape interval otherwise the operator will reject the resource.
                            EOT
                            "pattern" = "^(0|(([0-9]+)y)?(([0-9]+)w)?(([0-9]+)d)?(([0-9]+)h)?(([0-9]+)m)?(([0-9]+)s)?(([0-9]+)ms)?)$"
                            "type" = "string"
                          }
                          "targetPort" = {
                            "anyOf" = [
                              {
                                "type" = "integer"
                              },
                              {
                                "type" = "string"
                              },
                            ]
                            "description" = <<-EOT
                            targetPort defines the name or number of a container port on Pods selected
                            by the Service.
                            If a name, it matches against `.spec.containers[].ports[].name` of the Pods.
                            If a number, it matches against `.spec.containers[].ports[].containerPort` of the Pods.
                            
                            Because it relies on Pod metadata, endpoints which aren't backed by Pods
                            are never scraped when `targetPort` is used.
                            EOT
                            "x-kubernetes-int-or-string" = true
                          }
                          "tlsConfig" = {
                            "description" = "tlsConfig defines TLS configuration used by the client."
                            "properties" = {
                              "ca" = {
                                "description" = "ca defines the Certificate authority used when verifying server certificates."
                                "properties" = {
                                  "configMap" = {
                                    "description" = "configMap defines the ConfigMap containing data to use for the targets."
                                    "properties" = {
                                      "key" = {
                                        "description" = <<-EOT
                                        The key to select from the ConfigMap's Data field.
                                        Keys in the BinaryData field are not currently propagated to container env vars.
                                        EOT
                                        "type" = "string"
                                      }
                                      "name" = {
                                        "default" = ""
                                        "description" = <<-EOT
                                        Name of the referent.
                                        This field is effectively required, but due to backwards compatibility is
                                        allowed to be empty. Instances of this type with an empty value here are
                                        almost certainly wrong.
                                        More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                        EOT
                                        "type" = "string"
                                      }
                                      "optional" = {
                                        "description" = "Specify whether the ConfigMap or its key must be defined"
                                        "type" = "boolean"
                                      }
                                    }
                                    "required" = [
                                      "key",
                                    ]
                                    "type" = "object"
                                    "x-kubernetes-map-type" = "atomic"
                                  }
                                  "secret" = {
                                    "description" = "secret defines the Secret containing data to use for the targets."
                                    "properties" = {
                                      "key" = {
                                        "description" = "The key of the secret to select from.  Must be a valid secret key."
                                        "type" = "string"
                                      }
                                      "name" = {
                                        "default" = ""
                                        "description" = <<-EOT
                                        Name of the referent.
                                        This field is effectively required, but due to backwards compatibility is
                                        allowed to be empty. Instances of this type with an empty value here are
                                        almost certainly wrong.
                                        More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                        EOT
                                        "type" = "string"
                                      }
                                      "optional" = {
                                        "description" = "Specify whether the Secret or its key must be defined"
                                        "type" = "boolean"
                                      }
                                    }
                                    "required" = [
                                      "key",
                                    ]
                                    "type" = "object"
                                    "x-kubernetes-map-type" = "atomic"
                                  }
                                }
                                "type" = "object"
                              }
                              "caFile" = {
                                "description" = "caFile defines the path to the CA cert in the Prometheus container to use for the targets."
                                "type" = "string"
                              }
                              "cert" = {
                                "description" = "cert defines the Client certificate to present when doing client-authentication."
                                "properties" = {
                                  "configMap" = {
                                    "description" = "configMap defines the ConfigMap containing data to use for the targets."
                                    "properties" = {
                                      "key" = {
                                        "description" = <<-EOT
                                        The key to select from the ConfigMap's Data field.
                                        Keys in the BinaryData field are not currently propagated to container env vars.
                                        EOT
                                        "type" = "string"
                                      }
                                      "name" = {
                                        "default" = ""
                                        "description" = <<-EOT
                                        Name of the referent.
                                        This field is effectively required, but due to backwards compatibility is
                                        allowed to be empty. Instances of this type with an empty value here are
                                        almost certainly wrong.
                                        More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                        EOT
                                        "type" = "string"
                                      }
                                      "optional" = {
                                        "description" = "Specify whether the ConfigMap or its key must be defined"
                                        "type" = "boolean"
                                      }
                                    }
                                    "required" = [
                                      "key",
                                    ]
                                    "type" = "object"
                                    "x-kubernetes-map-type" = "atomic"
                                  }
                                  "secret" = {
                                    "description" = "secret defines the Secret containing data to use for the targets."
                                    "properties" = {
                                      "key" = {
                                        "description" = "The key of the secret to select from.  Must be a valid secret key."
                                        "type" = "string"
                                      }
                                      "name" = {
                                        "default" = ""
                                        "description" = <<-EOT
                                        Name of the referent.
                                        This field is effectively required, but due to backwards compatibility is
                                        allowed to be empty. Instances of this type with an empty value here are
                                        almost certainly wrong.
                                        More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                        EOT
                                        "type" = "string"
                                      }
                                      "optional" = {
                                        "description" = "Specify whether the Secret or its key must be defined"
                                        "type" = "boolean"
                                      }
                                    }
                                    "required" = [
                                      "key",
                                    ]
                                    "type" = "object"
                                    "x-kubernetes-map-type" = "atomic"
                                  }
                                }
                                "type" = "object"
                              }
                              "certFile" = {
                                "description" = "certFile defines the path to the client cert file in the Prometheus container for the targets."
                                "type" = "string"
                              }
                              "insecureSkipVerify" = {
                                "description" = "insecureSkipVerify defines how to disable target certificate validation."
                                "type" = "boolean"
                              }
                              "keyFile" = {
                                "description" = "keyFile defines the path to the client key file in the Prometheus container for the targets."
                                "type" = "string"
                              }
                              "keySecret" = {
                                "description" = "keySecret defines the Secret containing the client key file for the targets."
                                "properties" = {
                                  "key" = {
                                    "description" = "The key of the secret to select from.  Must be a valid secret key."
                                    "type" = "string"
                                  }
                                  "name" = {
                                    "default" = ""
                                    "description" = <<-EOT
                                    Name of the referent.
                                    This field is effectively required, but due to backwards compatibility is
                                    allowed to be empty. Instances of this type with an empty value here are
                                    almost certainly wrong.
                                    More info: https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#names
                                    EOT
                                    "type" = "string"
                                  }
                                  "optional" = {
                                    "description" = "Specify whether the Secret or its key must be defined"
                                    "type" = "boolean"
                                  }
                                }
                                "required" = [
                                  "key",
                                ]
                                "type" = "object"
                                "x-kubernetes-map-type" = "atomic"
                              }
                              "maxVersion" = {
                                "description" = <<-EOT
                                maxVersion defines the maximum acceptable TLS version.
                                
                                It requires Prometheus >= v2.41.0 or Thanos >= v0.31.0.
                                EOT
                                "enum" = [
                                  "TLS10",
                                  "TLS11",
                                  "TLS12",
                                  "TLS13",
                                ]
                                "type" = "string"
                              }
                              "minVersion" = {
                                "description" = <<-EOT
                                minVersion defines the minimum acceptable TLS version.
                                
                                It requires Prometheus >= v2.35.0 or Thanos >= v0.28.0.
                                EOT
                                "enum" = [
                                  "TLS10",
                                  "TLS11",
                                  "TLS12",
                                  "TLS13",
                                ]
                                "type" = "string"
                              }
                              "serverName" = {
                                "description" = "serverName is used to verify the hostname for the targets."
                                "type" = "string"
                              }
                            }
                            "type" = "object"
                          }
                          "trackTimestampsStaleness" = {
                            "description" = <<-EOT
                            trackTimestampsStaleness defines whether Prometheus tracks staleness of
                            the metrics that have an explicit timestamp present in scraped data.
                            Has no effect if `honorTimestamps` is false.
                            
                            It requires Prometheus >= v2.48.0.
                            EOT
                            "type" = "boolean"
                          }
                        }
                        "type" = "object"
                      }
                      "type" = "array"
                    }
                    "extraScrapeMetrics" = {
                      "description" = <<-EOT
                      extraScrapeMetrics defines whether to store additional time series for each scrape:
                      `scrape_timeout_seconds`, `scrape_sample_limit` and `scrape_body_size_bytes`.
                      These metrics help monitor how close targets are to their configured limits.
                      
                      It requires Prometheus >= v3.10.0.
                      EOT
                      "type" = "boolean"
                    }
                    "fallbackScrapeProtocol" = {
                      "description" = <<-EOT
                      fallbackScrapeProtocol defines the protocol to use if a scrape returns blank, unparseable, or otherwise invalid Content-Type.
                      
                      It requires Prometheus >= v3.0.0.
                      EOT
                      "enum" = [
                        "PrometheusProto",
                        "OpenMetricsText0.0.1",
                        "OpenMetricsText1.0.0",
                        "PrometheusText0.0.4",
                        "PrometheusText1.0.0",
                      ]
                      "type" = "string"
                    }
                    "jobLabel" = {
                      "description" = <<-EOT
                      jobLabel selects the label from the associated Kubernetes `Service`
                      object which will be used as the `job` label for all metrics.
                      
                      For example if `jobLabel` is set to `foo` and the Kubernetes `Service`
                      object is labeled with `foo: bar`, then Prometheus adds the `job="bar"`
                      label to all ingested metrics.
                      
                      If the value of this field is empty or if the label doesn't exist for
                      the given Service, the `job` label of the metrics defaults to the name
                      of the associated Kubernetes `Service`.
                      EOT
                      "type" = "string"
                    }
                    "keepDroppedTargets" = {
                      "description" = <<-EOT
                      keepDroppedTargets defines the per-scrape limit on the number of targets dropped by relabeling
                      that will be kept in memory. 0 means no limit.
                      
                      It requires Prometheus >= v2.47.0.
                      EOT
                      "format" = "int64"
                      "minimum" = 0
                      "type" = "integer"
                    }
                    "labelLimit" = {
                      "description" = <<-EOT
                      labelLimit defines the per-scrape limit on number of labels that will be accepted for a sample.
                      
                      It requires Prometheus >= v2.27.0.
                      EOT
                      "format" = "int64"
                      "minimum" = 0
                      "type" = "integer"
                    }
                    "labelNameLengthLimit" = {
                      "description" = <<-EOT
                      labelNameLengthLimit defines the per-scrape limit on length of labels name that will be accepted for a sample.
                      
                      It requires Prometheus >= v2.27.0.
                      EOT
                      "format" = "int64"
                      "minimum" = 0
                      "type" = "integer"
                    }
                    "labelValueLengthLimit" = {
                      "description" = <<-EOT
                      labelValueLengthLimit defines the per-scrape limit on length of labels value that will be accepted for a sample.
                      
                      It requires Prometheus >= v2.27.0.
                      EOT
                      "format" = "int64"
                      "minimum" = 0
                      "type" = "integer"
                    }
                    "namespaceSelector" = {
                      "description" = <<-EOT
                      namespaceSelector defines in which namespace(s) Prometheus should discover the services.
                      By default, the services are discovered in the same namespace as the `ServiceMonitor` object but it is possible to select pods across different/all namespaces.
                      EOT
                      "properties" = {
                        "any" = {
                          "description" = <<-EOT
                          any defines the boolean describing whether all namespaces are selected in contrast to a
                          list restricting them.
                          EOT
                          "type" = "boolean"
                        }
                        "matchNames" = {
                          "description" = "matchNames defines the list of namespace names to select from."
                          "items" = {
                            "type" = "string"
                          }
                          "type" = "array"
                        }
                      }
                      "type" = "object"
                    }
                    "nativeHistogramBucketLimit" = {
                      "description" = <<-EOT
                      nativeHistogramBucketLimit defines ff there are more than this many buckets in a native histogram,
                      buckets will be merged to stay within the limit.
                      It requires Prometheus >= v2.45.0.
                      EOT
                      "format" = "int64"
                      "minimum" = 0
                      "type" = "integer"
                    }
                    "nativeHistogramMinBucketFactor" = {
                      "anyOf" = [
                        {
                          "type" = "integer"
                        },
                        {
                          "type" = "string"
                        },
                      ]
                      "description" = <<-EOT
                      nativeHistogramMinBucketFactor defines if the growth factor of one bucket to the next is smaller than this,
                      buckets will be merged to increase the factor sufficiently.
                      It requires Prometheus >= v2.50.0.
                      EOT
                      "pattern" = "^(\\+|-)?(([0-9]+(\\.[0-9]*)?)|(\\.[0-9]+))(([KMGTPE]i)|[numkMGTPE]|([eE](\\+|-)?(([0-9]+(\\.[0-9]*)?)|(\\.[0-9]+))))?$"
                      "x-kubernetes-int-or-string" = true
                    }
                    "podTargetLabels" = {
                      "description" = <<-EOT
                      podTargetLabels defines the labels which are transferred from the
                      associated Kubernetes `Pod` object onto the ingested metrics.
                      EOT
                      "items" = {
                        "type" = "string"
                      }
                      "type" = "array"
                    }
                    "sampleLimit" = {
                      "description" = <<-EOT
                      sampleLimit defines a per-scrape limit on the number of scraped samples
                      that will be accepted.
                      EOT
                      "format" = "int64"
                      "minimum" = 0
                      "type" = "integer"
                    }
                    "scrapeClass" = {
                      "description" = "scrapeClass defines the scrape class to apply."
                      "minLength" = 1
                      "type" = "string"
                    }
                    "scrapeClassicHistograms" = {
                      "description" = <<-EOT
                      scrapeClassicHistograms defines whether to scrape a classic histogram that is also exposed as a native histogram.
                      It requires Prometheus >= v2.45.0.
                      
                      Notice: `scrapeClassicHistograms` corresponds to the `always_scrape_classic_histograms` field in the Prometheus configuration.
                      EOT
                      "type" = "boolean"
                    }
                    "scrapeNativeHistograms" = {
                      "description" = <<-EOT
                      scrapeNativeHistograms defines whether to enable scraping of native histograms.
                      It requires Prometheus >= v3.8.0.
                      EOT
                      "type" = "boolean"
                    }
                    "scrapeProtocols" = {
                      "description" = <<-EOT
                      scrapeProtocols defines the protocols to negotiate during a scrape. It tells clients the
                      protocols supported by Prometheus in order of preference (from most to least preferred).
                      
                      If unset, Prometheus uses its default value.
                      
                      It requires Prometheus >= v2.49.0.
                      EOT
                      "items" = {
                        "description" = <<-EOT
                        ScrapeProtocol represents a protocol used by Prometheus for scraping metrics.
                        Supported values are:
                        * `OpenMetricsText0.0.1`
                        * `OpenMetricsText1.0.0`
                        * `PrometheusProto`
                        * `PrometheusText0.0.4`
                        * `PrometheusText1.0.0`
                        EOT
                        "enum" = [
                          "PrometheusProto",
                          "OpenMetricsText0.0.1",
                          "OpenMetricsText1.0.0",
                          "PrometheusText0.0.4",
                          "PrometheusText1.0.0",
                        ]
                        "type" = "string"
                      }
                      "type" = "array"
                      "x-kubernetes-list-type" = "set"
                    }
                    "selector" = {
                      "description" = "selector defines the label selector to select the Kubernetes `Endpoints` objects to scrape metrics from."
                      "properties" = {
                        "matchExpressions" = {
                          "description" = "matchExpressions is a list of label selector requirements. The requirements are ANDed."
                          "items" = {
                            "description" = <<-EOT
                            A label selector requirement is a selector that contains values, a key, and an operator that
                            relates the key and values.
                            EOT
                            "properties" = {
                              "key" = {
                                "description" = "key is the label key that the selector applies to."
                                "type" = "string"
                              }
                              "operator" = {
                                "description" = <<-EOT
                                operator represents a key's relationship to a set of values.
                                Valid operators are In, NotIn, Exists and DoesNotExist.
                                EOT
                                "type" = "string"
                              }
                              "values" = {
                                "description" = <<-EOT
                                values is an array of string values. If the operator is In or NotIn,
                                the values array must be non-empty. If the operator is Exists or DoesNotExist,
                                the values array must be empty. This array is replaced during a strategic
                                merge patch.
                                EOT
                                "items" = {
                                  "type" = "string"
                                }
                                "type" = "array"
                                "x-kubernetes-list-type" = "atomic"
                              }
                            }
                            "required" = [
                              "key",
                              "operator",
                            ]
                            "type" = "object"
                          }
                          "type" = "array"
                          "x-kubernetes-list-type" = "atomic"
                        }
                        "matchLabels" = {
                          "additionalProperties" = {
                            "type" = "string"
                          }
                          "description" = <<-EOT
                          matchLabels is a map of {key,value} pairs. A single {key,value} in the matchLabels
                          map is equivalent to an element of matchExpressions, whose key field is "key", the
                          operator is "In", and the values array contains only "value". The requirements are ANDed.
                          EOT
                          "type" = "object"
                        }
                      }
                      "type" = "object"
                      "x-kubernetes-map-type" = "atomic"
                    }
                    "selectorMechanism" = {
                      "description" = <<-EOT
                      selectorMechanism defines the mechanism used to select the endpoints to scrape.
                      By default, the selection process relies on relabel configurations to filter the discovered targets.
                      Alternatively, you can opt in for role selectors, which may offer better efficiency in large clusters.
                      Which strategy is best for your use case needs to be carefully evaluated.
                      
                      It requires Prometheus >= v2.17.0.
                      EOT
                      "enum" = [
                        "RelabelConfig",
                        "RoleSelector",
                      ]
                      "type" = "string"
                    }
                    "serviceDiscoveryRole" = {
                      "description" = <<-EOT
                      serviceDiscoveryRole defines the service discovery role used to discover targets.
                      
                      If set, the value should be either "Endpoints" or "EndpointSlice".
                      Otherwise it defaults to the value defined in the
                      Prometheus/PrometheusAgent resource.
                      EOT
                      "enum" = [
                        "Endpoints",
                        "EndpointSlice",
                      ]
                      "type" = "string"
                    }
                    "targetLabels" = {
                      "description" = <<-EOT
                      targetLabels defines the labels which are transferred from the
                      associated Kubernetes `Service` object onto the ingested metrics.
                      EOT
                      "items" = {
                        "type" = "string"
                      }
                      "type" = "array"
                    }
                    "targetLimit" = {
                      "description" = <<-EOT
                      targetLimit defines a limit on the number of scraped targets that will
                      be accepted.
                      EOT
                      "format" = "int64"
                      "minimum" = 0
                      "type" = "integer"
                    }
                  }
                  "required" = [
                    "endpoints",
                    "selector",
                  ]
                  "type" = "object"
                }
                "status" = {
                  "description" = <<-EOT
                  status defines the status subresource. It is under active development and is updated only when the
                  "StatusForConfigurationResources" feature gate is enabled.
                  
                  Most recent observed status of the ServiceMonitor. Read-only.
                  More info:
                  https://github.com/kubernetes/community/blob/master/contributors/devel/sig-architecture/api-conventions.md#spec-and-status
                  EOT
                  "properties" = {
                    "bindings" = {
                      "description" = "bindings defines the list of workload resources (Prometheus, PrometheusAgent, ThanosRuler or Alertmanager) which select the configuration resource."
                      "items" = {
                        "description" = "WorkloadBinding is a link between a configuration resource and a workload resource."
                        "properties" = {
                          "conditions" = {
                            "description" = "conditions defines the current state of the configuration resource when bound to the referenced Workload object."
                            "items" = {
                              "description" = "ConfigResourceCondition describes the status of configuration resources linked to Prometheus, PrometheusAgent, Alertmanager or ThanosRuler."
                              "properties" = {
                                "lastTransitionTime" = {
                                  "description" = "lastTransitionTime defines the time of the last update to the current status property."
                                  "format" = "date-time"
                                  "type" = "string"
                                }
                                "message" = {
                                  "description" = "message defines the human-readable message indicating details for the condition's last transition."
                                  "type" = "string"
                                }
                                "observedGeneration" = {
                                  "description" = <<-EOT
                                  observedGeneration defines the .metadata.generation that the
                                  condition was set based upon. For instance, if `.metadata.generation` is
                                  currently 12, but the `.status.conditions[].observedGeneration` is 9, the
                                  condition is out of date with respect to the current state of the object.
                                  EOT
                                  "format" = "int64"
                                  "type" = "integer"
                                }
                                "reason" = {
                                  "description" = "reason for the condition's last transition."
                                  "type" = "string"
                                }
                                "status" = {
                                  "description" = "status of the condition."
                                  "minLength" = 1
                                  "type" = "string"
                                }
                                "type" = {
                                  "description" = <<-EOT
                                  type of the condition being reported.
                                  Currently, only "Accepted" is supported.
                                  EOT
                                  "enum" = [
                                    "Accepted",
                                  ]
                                  "minLength" = 1
                                  "type" = "string"
                                }
                              }
                              "required" = [
                                "lastTransitionTime",
                                "status",
                                "type",
                              ]
                              "type" = "object"
                            }
                            "type" = "array"
                            "x-kubernetes-list-map-keys" = [
                              "type",
                            ]
                            "x-kubernetes-list-type" = "map"
                          }
                          "group" = {
                            "description" = "group defines the group of the referenced resource."
                            "enum" = [
                              "monitoring.coreos.com",
                            ]
                            "type" = "string"
                          }
                          "name" = {
                            "description" = "name defines the name of the referenced object."
                            "minLength" = 1
                            "type" = "string"
                          }
                          "namespace" = {
                            "description" = "namespace defines the namespace of the referenced object."
                            "minLength" = 1
                            "type" = "string"
                          }
                          "resource" = {
                            "description" = "resource defines the type of resource being referenced (e.g. Prometheus, PrometheusAgent, ThanosRuler or Alertmanager)."
                            "enum" = [
                              "prometheuses",
                              "prometheusagents",
                              "thanosrulers",
                              "alertmanagers",
                            ]
                            "type" = "string"
                          }
                        }
                        "required" = [
                          "group",
                          "name",
                          "namespace",
                          "resource",
                        ]
                        "type" = "object"
                      }
                      "type" = "array"
                      "x-kubernetes-list-map-keys" = [
                        "group",
                        "resource",
                        "name",
                        "namespace",
                      ]
                      "x-kubernetes-list-type" = "map"
                    }
                  }
                  "type" = "object"
                }
              }
              "required" = [
                "spec",
              ]
              "type" = "object"
            }
          }
          "served" = true
          "storage" = true
          "subresources" = {
            "status" = {}
          }
        },
      ]
    }
  }
}
