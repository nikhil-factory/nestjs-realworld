#!/usr/bin/env python3
"""Validate the OpenAPI baseline and diff it against the served document.

Usage:
    python3 .factory/scripts/openapi-check.py
    python3 .factory/scripts/openapi-check.py --served http://127.0.0.1:3000/api-json

Without --served, the script validates the baseline only. With --served, it also fetches the
document the application serves and compares the two structurally.

Exit codes: 0 pass, 1 failure.
"""
import argparse
import json
import os
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BASELINE = os.path.join(ROOT, "specs", "api", "realworld-express.openapi.yaml")
CONTRACT = os.path.join(ROOT, "specs", "legacy", "legacy-api-contract.json")

METHODS = {"get", "post", "put", "delete", "patch", "head", "options", "trace"}
EXPECTED_OPERATIONS = 19


def load_yaml(path):
    try:
        import yaml
    except ImportError:
        print("openapi-check: PyYAML is not installed. Install it with 'pip install pyyaml'.")
        sys.exit(2)
    with open(path) as fh:
        return yaml.safe_load(fh)


def load_json(path):
    with open(path) as fh:
        return json.load(fh)


def operations(doc):
    out = []
    for path, item in (doc.get("paths") or {}).items():
        if not isinstance(item, dict):
            continue
        for method, op in item.items():
            if method in METHODS and isinstance(op, dict):
                out.append((method.upper(), path, op.get("operationId")))
    return out


def collect_refs(node, out=None):
    if out is None:
        out = set()
    if isinstance(node, dict):
        for key, value in node.items():
            if key == "$ref" and isinstance(value, str):
                out.add(value)
            else:
                collect_refs(value, out)
    elif isinstance(node, list):
        for item in node:
            collect_refs(item, out)
    return out


def normalize(node):
    """Sort object keys recursively so two documents with the same content but
    a different key order compare equal."""
    if isinstance(node, dict):
        return {k: normalize(node[k]) for k in sorted(node)}
    if isinstance(node, list):
        return [normalize(i) for i in node]
    return node


def diff_paths(a, b, path="", out=None):
    if out is None:
        out = []
    if type(a) is not type(b):
        out.append("%s: type %s vs %s" % (path or "/", type(a).__name__, type(b).__name__))
        return out
    if isinstance(a, dict):
        for key in sorted(set(a) | set(b)):
            if key not in a:
                out.append("%s/%s: only in the served document" % (path, key))
            elif key not in b:
                out.append("%s/%s: only in the baseline" % (path, key))
            else:
                diff_paths(a[key], b[key], "%s/%s" % (path, key), out)
    elif isinstance(a, list):
        if len(a) != len(b):
            out.append("%s: %d items vs %d" % (path or "/", len(a), len(b)))
        else:
            for index, (x, y) in enumerate(zip(a, b)):
                diff_paths(x, y, "%s/%d" % (path, index), out)
    elif a != b:
        out.append("%s: %r vs %r" % (path or "/", a, b))
    return out


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--served", help="URL of the served OpenAPI document")
    parser.add_argument("--baseline", default=BASELINE)
    args = parser.parse_args()

    failures = []

    doc = load_yaml(args.baseline)
    ops = operations(doc)
    ids = [op[2] for op in ops]

    print("baseline: %s" % os.path.relpath(args.baseline, ROOT))
    print("openapi version: %s" % doc.get("openapi"))
    print("paths: %d  operations: %d" % (len(doc.get("paths") or {}), len(ops)))

    if len(ops) != EXPECTED_OPERATIONS:
        failures.append("expected %d operations, found %d" % (EXPECTED_OPERATIONS, len(ops)))
    if len(set(ids)) != len(ids):
        failures.append("duplicate operationId values: %s" % sorted(
            {i for i in ids if ids.count(i) > 1}))

    contract = load_json(CONTRACT)
    expected_ids = sorted(r["operationId"] for r in contract["routes"])
    if sorted(ids) != expected_ids:
        missing = sorted(set(expected_ids) - set(ids))
        extra = sorted(set(ids) - set(expected_ids))
        failures.append("operationId mismatch. missing=%s extra=%s" % (missing, extra))
    else:
        print("operationIds match the legacy contract (%d)" % len(expected_ids))

    schemas = (doc.get("components") or {}).get("schemas") or {}
    for ref in sorted(collect_refs(doc)):
        if not ref.startswith("#/components/schemas/"):
            continue
        name = ref.split("/")[-1]
        if name not in schemas:
            failures.append("unresolved reference: %s" % ref)
    print("schemas: %d  references resolved" % len(schemas))

    schemes = (doc.get("components") or {}).get("securitySchemes") or {}
    token = schemes.get("TokenAuth") or {}
    if token.get("type") != "apiKey" or token.get("name") != "Authorization":
        failures.append("TokenAuth must be an apiKey in the Authorization header")
    else:
        print("security scheme: TokenAuth (apiKey, Authorization)")

    if args.served:
        print("fetching the served document: %s" % args.served)
        try:
            with urllib.request.urlopen(args.served, timeout=15) as resp:
                served = json.loads(resp.read().decode("utf-8"))
        except Exception as exc:  # noqa: BLE001
            failures.append("could not fetch the served document: %s" % exc)
            served = None
        if served is not None:
            served_ops = operations(served)
            print("served operations: %d" % len(served_ops))
            if len(served_ops) != EXPECTED_OPERATIONS:
                failures.append("the served document has %d operations, expected %d"
                                % (len(served_ops), EXPECTED_OPERATIONS))
            differences = diff_paths(normalize(doc), normalize(served))
            if differences:
                failures.append("the served document drifted from the baseline")
                for line in differences[:40]:
                    print("  %s" % line)
                if len(differences) > 40:
                    print("  ... and %d more" % (len(differences) - 40))
            else:
                print("the served document matches the baseline")

    if failures:
        print("")
        print("openapi check FAILED")
        for failure in failures:
            print("  %s" % failure)
        return 1

    print("")
    print("openapi check passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
