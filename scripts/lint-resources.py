#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.15"
# dependencies = ["pyyaml~=6.0"]
# ///
"""
Check that every k8s workload defined in the tofu config sets, for each container:
  resources.requests.cpu, resources.requests.memory, resources.limits.memory

It works on a tofu plan, so it sees the config as it would be applied:
  - kubernetes_* resources (deployments, stateful sets, cron jobs, ...): checked directly.
  - kubernetes_manifest: the manifest is checked like a rendered k8s object.
  - helm_release: the chart is rendered with `helm template`, using the values from the plan,
    and the rendered objects are checked.

Some pods are created by operators from custom resources. For these, the resources set in the custom resource are
checked: Prometheus, Alertmanager, PrometheusAgent, ThanosRuler (the main container) and NginxProxy (the NGINX
container). Containers added through patches are not checked.

The defaults of a LimitRange (from kubernetes_limit_range or kubernetes_manifest) in the namespace of a container count
as set, since they are applied to the container when its pod is created.
"""

import argparse
import json
import re
import subprocess
import sys
import tempfile
from collections.abc import Iterator, Mapping
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import yaml

REPO_ROOT = Path(__file__).resolve().parent.parent

# The plan JSON and k8s objects are untyped JSON.
type Json = Any
type K8sObject = Mapping[str, Json]
# The default container resources of a namespace, like a container's resources: {"requests": {...}, "limits": {...}}
type ContainerDefaults = Mapping[str, Mapping[str, Json]]
type NamespaceDefaults = Mapping[str, ContainerDefaults]

REQUIRED: tuple[tuple[str, str], ...] = (
    ("requests", "cpu"),
    ("requests", "memory"),
    ("limits", "memory"),
)

TF_WORKLOAD_TYPE = re.compile(
    r"^kubernetes_(pod|deployment|stateful_set|daemon_?set|replication_controller|job|cron_job)(_v[0-9]+)?$"
)
TF_LIMIT_RANGE_TYPE = re.compile(r"^kubernetes_limit_range(_v[0-9]+)?$")
POD_TEMPLATE_KINDS = {"Deployment", "StatefulSet", "DaemonSet", "ReplicaSet", "ReplicationController", "Job"}
PROMETHEUS_OPERATOR_KINDS = {"Prometheus", "Alertmanager", "PrometheusAgent", "ThanosRuler"}

# The C loader is much faster on the large charts (kube-prometheus-stack), when available.
YAML_LOADER: type[yaml.SafeLoader] = getattr(yaml, "CSafeLoader", yaml.SafeLoader)


@dataclass(frozen=True)
class Problem:
    source: str
    message: str

    def __str__(self) -> str:
        return f"{self.source}: {self.message}"


def missing(resources: Mapping[str, Json] | None, defaults: ContainerDefaults | None = None) -> list[str]:
    """The required settings that are set neither in a container's resources, nor by the defaults of its namespace."""
    resources = resources or {}
    defaults = defaults or {}
    return [
        f"{group}.{name}"
        for group, name in REQUIRED
        if (resources.get(group) or {}).get(name) is None and (defaults.get(group) or {}).get(name) is None
    ]


def load_plan(plan_path: Path | None) -> Json:
    if plan_path is not None:
        return json.loads(plan_path.read_text())

    print("Running tofu plan...", file=sys.stderr)
    with tempfile.TemporaryDirectory() as tmp:
        plan_file = Path(tmp) / "plan"
        result = subprocess.run(
            ["tofu", "plan", "-lock=false", "-input=false", f"-out={plan_file}"],
            cwd=REPO_ROOT,
            capture_output=True,
            text=True,
        )
        if result.returncode != 0:
            sys.stderr.write(result.stdout + result.stderr)
            sys.exit(1)
        # The plan JSON contains secrets in plain text, so keep it in memory only.
        shown = subprocess.run(
            ["tofu", "show", "-json", str(plan_file)],
            cwd=REPO_ROOT,
            capture_output=True,
            text=True,
            check=True,
        )
        return json.loads(shown.stdout)


def all_resources(plan: Json) -> Iterator[Json]:
    """The managed resources of the root module and the child modules."""
    modules: list[Json] = [plan["planned_values"]["root_module"]]
    while modules:
        module = modules.pop(0)
        for resource in module.get("resources", []):
            if resource.get("mode") == "managed":
                yield resource
        modules.extend(module.get("child_modules", []))


def limit_range_defaults(resources: list[Json]) -> NamespaceDefaults:
    """The default container resources of each namespace, from the LimitRanges in the plan."""
    defaults: dict[str, dict[str, dict[str, Json]]] = {}

    def add(namespace: str | None, default_request: Json, default: Json) -> None:
        ns = defaults.setdefault(namespace or "default", {"requests": {}, "limits": {}})
        # Like k8s does, a default limit without a default request is also the default request.
        ns["requests"].update({**(default or {}), **(default_request or {})})
        ns["limits"].update(default or {})

    for resource in resources:
        values = resource["values"]
        if TF_LIMIT_RANGE_TYPE.match(resource["type"]):
            namespace = (values.get("metadata") or [{}])[0].get("namespace")
            for spec in values.get("spec") or []:
                for limit in spec.get("limit") or []:
                    if limit.get("type") == "Container":
                        add(namespace, limit.get("default_request"), limit.get("default"))
        elif resource["type"] == "kubernetes_manifest" and (values.get("manifest") or {}).get("kind") == "LimitRange":
            manifest = values["manifest"]
            for limit in (manifest.get("spec") or {}).get("limits") or []:
                if limit.get("type") == "Container":
                    add(
                        (manifest.get("metadata") or {}).get("namespace"),
                        limit.get("defaultRequest"),
                        limit.get("default"),
                    )
    return defaults


# kubernetes_* resources


def tf_containers(values: Json) -> Iterator[tuple[str, Json]]:
    """
    The [label, container] of every "container" and "init_container" block, anywhere in the values of a kubernetes_*
    resource. This covers every workload type, whatever the nesting of its pod spec.
    """
    if isinstance(values, Mapping):
        for container in values.get("init_container") or []:
            yield f"init container {container.get('name')}", container
        for container in values.get("container") or []:
            yield f"container {container.get('name')}", container
        for value in values.values():
            yield from tf_containers(value)
    elif isinstance(values, list):
        for value in values:
            yield from tf_containers(value)


def check_tf_workload(resource: Json, defaults: NamespaceDefaults) -> Iterator[Problem]:
    namespace = (resource["values"].get("metadata") or [{}])[0].get("namespace") or "default"
    for label, container in tf_containers(resource["values"]):
        # A block is a list of at most one element in the plan JSON.
        resources = (container.get("resources") or [{}])[0]
        if m := missing(resources, defaults.get(namespace)):
            yield Problem(resource["address"], f"{label}: missing {', '.join(m)}")


# k8s objects (kubernetes_manifest and rendered helm charts)


def pod_spec(obj: K8sObject) -> Json | None:
    kind = obj.get("kind")
    spec = obj.get("spec") or {}
    if kind == "Pod":
        return spec
    if kind == "CronJob":
        return spec.get("jobTemplate", {}).get("spec", {}).get("template", {}).get("spec")
    if kind in POD_TEMPLATE_KINDS:
        return spec.get("template", {}).get("spec")
    return None


def object_containers(obj: K8sObject) -> Iterator[tuple[str, Json]]:
    """
    The [label, resources] of every container of a workload, or of the operator-managed container of a custom resource.
    """
    api_version: str = obj.get("apiVersion", "")
    kind = obj.get("kind")
    spec = obj.get("spec") or {}

    if (pod := pod_spec(obj)) is not None:
        for container in pod.get("initContainers") or []:
            yield f"init container {container.get('name')}", container.get("resources")
        for container in pod.get("containers") or []:
            yield f"container {container.get('name')}", container.get("resources")
    elif api_version.startswith("monitoring.coreos.com/") and kind in PROMETHEUS_OPERATOR_KINDS:
        yield "main container (spec.resources)", spec.get("resources")
    elif api_version.startswith("gateway.nginx.org/") and kind == "NginxProxy":
        kubernetes = spec.get("kubernetes") or {}
        for workload in ("deployment", "daemonSet"):
            if workload in kubernetes:
                yield (
                    f"nginx container (spec.kubernetes.{workload}.container.resources)",
                    (kubernetes[workload].get("container") or {}).get("resources"),
                )


def check_object(source: str, obj: Json, defaults: NamespaceDefaults, namespace: str = "default") -> Iterator[Problem]:
    """Check a k8s object. namespace is used when the object doesn't set one (e.g. the namespace of a helm release)."""
    if not isinstance(obj, Mapping) or "kind" not in obj:
        return
    metadata = obj.get("metadata") or {}
    name = f"{obj['kind']}/{metadata.get('name', '?')}"
    namespace_defaults = defaults.get(metadata.get("namespace") or namespace)
    for label, resources in object_containers(obj):
        if m := missing(resources, namespace_defaults):
            yield Problem(source, f"{name} {label}: missing {', '.join(m)}")


# helm_release resources


def helm_template_args(values: Json, kube_version: str | None, values_files: list[Path]) -> list[str]:
    chart: str = values["chart"]
    repo: str = values.get("repository") or ""
    args = ["template", values["name"]]
    if repo.startswith("oci://"):
        args.append(f"{repo.rstrip('/')}/{chart}")
    elif repo:
        args += [chart, "--repo", repo]
    else:
        args.append(chart)
    if version := values.get("version"):
        args += ["--version", version]
    args += ["--namespace", values.get("namespace") or "default"]
    if kube_version:
        args += ["--kube-version", kube_version]
    if values.get("skip_crds"):
        args.append("--skip-crds")
    # Tests are not workloads; they only run with `helm test`.
    args.append("--skip-tests")
    for path in values_files:
        args += ["--values", str(path)]
    for s in (values.get("set") or []) + (values.get("set_sensitive") or []):
        flag = {"string": "--set-string", "literal": "--set-literal"}.get(s.get("type") or "", "--set")
        args += [flag, f"{s['name']}={s['value']}"]
    return args


def check_helm_release(resource: Json, kube_version: str | None, defaults: NamespaceDefaults) -> list[Problem]:
    address: str = resource["address"]
    values = resource["values"]
    print(f"Rendering {address}...", file=sys.stderr)

    release_values: list[str | None] | None = values.get("values")
    if release_values is None or any(v is None for v in release_values):
        return [Problem(address, "the values are not known until apply, so the chart cannot be rendered")]
    if values.get("set_list"):
        return [Problem(address, f"set_list is not supported by {Path(__file__).name}")]

    with tempfile.TemporaryDirectory() as tmp:
        values_files: list[Path] = []
        for i, content in enumerate(release_values):
            path = Path(tmp) / f"values-{i}.yaml"
            path.write_text(content or "")
            values_files.append(path)
        result = subprocess.run(
            ["helm", *helm_template_args(values, kube_version, values_files)],
            capture_output=True,
            text=True,
        )

    if result.returncode != 0:
        log = "\n".join(f"  {line}" for line in result.stderr.splitlines())
        return [Problem(address, f"helm template failed:\n{log}")]

    namespace = values.get("namespace") or "default"
    return [
        problem
        for obj in yaml.load_all(result.stdout, Loader=YAML_LOADER)
        for problem in check_object(address, obj, defaults, namespace)
    ]


def lint(plan: Json) -> list[Problem]:
    resources = list(all_resources(plan))
    defaults = limit_range_defaults(resources)
    problems: list[Problem] = []

    for resource in resources:
        if TF_WORKLOAD_TYPE.match(resource["type"]):
            problems += check_tf_workload(resource, defaults)

    for resource in resources:
        if resource["type"] == "kubernetes_manifest":
            problems += check_object(resource["address"], resource["values"].get("manifest"), defaults)

    kube_version = next(
        (
            re.sub(r"-do\..*$", "", r["values"]["version"])
            for r in resources
            if r["type"] == "digitalocean_kubernetes_cluster"
        ),
        None,
    )
    releases = [r for r in resources if r["type"] == "helm_release"]
    with ThreadPoolExecutor() as pool:
        for release_problems in pool.map(lambda r: check_helm_release(r, kube_version, defaults), releases):
            problems += release_problems

    return problems


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument(
        "plan_json",
        nargs="?",
        type=Path,
        help="the output of `tofu show -json <planfile>`; if omitted, runs `tofu plan` (needs the usual credentials)",
    )
    args = parser.parse_args()

    problems = lint(load_plan(args.plan_json))
    if problems:
        print("\nEvery container needs resources.requests.cpu, resources.requests.memory and resources.limits.memory:")
        for problem in problems:
            print(f"  {problem}")
        sys.exit(1)

    print("All workloads set cpu and memory requests, and a memory limit.")


if __name__ == "__main__":
    main()
