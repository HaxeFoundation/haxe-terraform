#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.15"
# dependencies = ["python-hcl2~=8.2"]
# ///
"""
Check whether a newer version is available for each chart of a helm_release in the tofu config.

The chart, repository and version of each helm_release are read from the *.tf files. A version may be a literal
or a reference to a local value (e.g. `local.do-mariadb-operator.version`). The latest stable version of each chart
is looked up with `helm show chart`, which works for both HTTP repositories and OCI registries.

Exits with 1 if any chart could not be checked.

Some charts have versions to keep in sync elsewhere (e.g. CRD targets in the Earthfile); look for "keep in sync"
comments next to the helm_release before upgrading.
"""

import json
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from pathlib import Path

import hcl2

ROOT = Path(__file__).resolve().parent.parent


@dataclass
class Release:
    file: Path
    name: str
    repository: str | None
    chart: str
    version: str


def unquote(value: object) -> object:
    """python-hcl2 keeps the quotes of string literals, e.g. '"1.2.3"'."""
    if isinstance(value, str) and len(value) >= 2 and value.startswith('"') and value.endswith('"'):
        return json.loads(value)
    return value


def resolve(value: object, local_values: dict) -> str:
    """Resolve a string literal, or a `${local.a.b}` reference to a string literal."""
    value = unquote(value)
    if not isinstance(value, str):
        raise ValueError(f"not a string: {value!r}")
    m = re.fullmatch(r"\$\{local\.([\w-]+(?:\.[\w-]+)*)\}", value)
    if m:
        current: object = local_values
        for key in m.group(1).split("."):
            if not isinstance(current, dict) or key not in current:
                raise ValueError(f"cannot resolve {value}")
            current = current[key]
        return resolve(current, local_values)
    if "${" in value:
        raise ValueError(f"cannot resolve {value}")
    return value


def find_releases() -> list[Release]:
    tf_files = sorted(p for p in ROOT.rglob("*.tf") if ".terraform" not in p.parts)
    parsed = {}
    for path in tf_files:
        with path.open() as f:
            parsed[path] = hcl2.load(f)

    # locals are scoped to a module, i.e. a directory
    local_values: dict[Path, dict] = {}
    for path, doc in parsed.items():
        module_locals = local_values.setdefault(path.parent, {})
        for block in doc.get("locals", []):
            module_locals.update({k: v for k, v in block.items() if not k.startswith("__")})

    releases = []
    for path, doc in parsed.items():
        for block in doc.get("resource", []):
            for rtype, resources in block.items():
                if unquote(rtype) != "helm_release":
                    continue
                for rname, attrs in resources.items():
                    lv = local_values[path.parent]
                    releases.append(
                        Release(
                            file=path.relative_to(ROOT),
                            name=unquote(rname),
                            repository=resolve(attrs["repository"], lv) if "repository" in attrs else None,
                            chart=resolve(attrs["chart"], lv),
                            version=resolve(attrs["version"], lv),
                        )
                    )
    return releases


def latest_chart(release: Release) -> dict:
    """The Chart.yaml of the latest stable version of the chart, as a dict of its top-level scalar fields."""
    if release.repository and release.repository.startswith("oci://"):
        cmd = ["helm", "show", "chart", f"{release.repository.rstrip('/')}/{release.chart}"]
    elif release.repository:
        cmd = ["helm", "show", "chart", "--repo", release.repository, release.chart]
    else:
        cmd = ["helm", "show", "chart", release.chart]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or f"{' '.join(cmd)} failed")
    fields = {}
    for line in result.stdout.splitlines():
        m = re.match(r"^(\w+):\s*(.*?)\s*$", line)
        if m:
            fields[m.group(1)] = m.group(2).strip("'\"")
    return fields


def normalize(version: str) -> str:
    return version.removeprefix("v")


def main() -> int:
    releases = find_releases()
    with ThreadPoolExecutor(max_workers=8) as pool:
        futures = [pool.submit(latest_chart, r) for r in releases]

    rows = []
    errors = 0
    outdated = 0
    for release, future in zip(releases, futures):
        try:
            chart = future.result()
            latest = chart.get("version", "?")
            if normalize(latest) == normalize(release.version):
                status = "up to date"
            else:
                status = "UPDATE AVAILABLE"
                outdated += 1
            app_version = chart.get("appVersion", "")
        except Exception as e:
            latest, app_version, status = "?", "", f"ERROR: {e}"
            errors += 1
        rows.append((f"{release.chart} ({release.file})", release.version, latest, app_version, status))

    header = ("chart", "current", "latest", "latest app", "status")
    widths = [max(len(str(row[i])) for row in [header, *rows]) for i in range(len(header))]
    for row in [header, *rows]:
        print("  ".join(str(cell).ljust(w) for cell, w in zip(row, widths)).rstrip())

    print()
    print(f"{len(releases)} charts: {outdated} with a newer version, {errors} could not be checked")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
