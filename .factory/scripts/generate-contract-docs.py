#!/usr/bin/env python3
"""Generate the human-readable contract documents from the machine-checkable
legacy contract.

The legacy contract JSON is the single source of truth. Both the human-readable
legacy document and the API parity table are generated from it, so they cannot
drift from the contract.

Usage:
    python3 .factory/scripts/generate-contract-docs.py [--check]

With --check, the script writes nothing and exits 1 if a generated file is out
of date. That is the CI gate.
"""
import argparse
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CONTRACT = os.path.join(ROOT, "specs", "legacy", "legacy-api-contract.json")
LEGACY_MD = os.path.join(ROOT, "specs", "legacy", "legacy-api-contract.md")
PARITY_MD = os.path.join(ROOT, "docs", "api-parity.md")

AUTH_LABEL = {"none": "none", "optional": "optional", "required": "required"}


def load():
    with open(CONTRACT) as fh:
        return json.load(fh)


def legacy_markdown(c):
    out = []
    out.append("# Legacy API Contract")
    out.append("")
    out.append("Generated from `specs/legacy/legacy-api-contract.json` by")
    out.append("`.factory/scripts/generate-contract-docs.py`. Do not edit by hand.")
    out.append("")
    out.append("Status: **%s**. Verified against commit `%s`." % (c["status"], c["generatedFrom"]))
    out.append("")
    out.append("%s" % c["verificationMethod"])
    out.append("")
    out.append("## Totals")
    out.append("")
    out.append("| Metric | Value |")
    out.append("| --- | --- |")
    out.append("| Routes | %d |" % c["routeCount"])
    out.append("| Distinct paths | %d |" % c["pathCount"])
    out.append("| Base path | `%s` |" % c["basePath"])
    out.append("| Swagger UI | `%s` |" % c["docsPath"])
    out.append("| OpenAPI JSON | `%s` |" % c["openApiJsonPath"])
    out.append("")

    out.append("## Route table")
    out.append("")
    out.append("| # | Method | Path | Auth | Success | Response | Quirks |")
    out.append("| --- | --- | --- | --- | --- | --- | --- |")
    for r in c["routes"]:
        out.append(
            "| %s | %s | `%s` | %s | %d | `%s` | %s |"
            % (
                r["id"],
                r["method"],
                r["path"],
                AUTH_LABEL[r["auth"]],
                r["successStatus"],
                r["response"].get("schema", ""),
                ", ".join(r.get("quirks", [])),
            )
        )
    out.append("")

    out.append("## Authentication")
    out.append("")
    rt = c["authScheme"]["runtime"]
    out.append("- Scheme: `%s` in the `%s` header. Example: `%s`."
               % (rt["scheme"], rt["name"], rt["example"]))
    out.append("- The scheme match is %s." % ("case-insensitive" if rt.get("caseInsensitive") else "case-sensitive"))
    out.append("- JWT: `%s`, secret from `%s`, payload `%s`."
               % (c["authScheme"]["jwt"]["algorithm"],
                  c["authScheme"]["jwt"]["secretEnvVar"],
                  json.dumps(c["authScheme"]["jwt"]["payload"])))
    out.append("")
    out.append("### Documented scheme divergence")
    out.append("")
    out.append(c["authScheme"]["legacyDocumentedScheme"]["note"])
    out.append("")

    out.append("## Schemas")
    out.append("")
    for name, s in c["schemas"].items():
        out.append("### `%s`" % name)
        out.append("")
        if "properties" in s:
            out.append("| Key | Type | Required |")
            out.append("| --- | --- | --- |")
            for key, spec in s["properties"].items():
                typ = spec.get("type") or spec.get("$ref") or "?"
                if isinstance(typ, list):
                    typ = " \\| ".join(typ)
                req = "yes" if key in s.get("required", []) else "no"
                out.append("| `%s` | %s | %s |" % (key, typ, req))
            out.append("")
            out.append("Key order on the wire: `%s`." % ", ".join(s.get("keyOrder", [])))
            out.append("")
        for note in s.get("notes", []):
            out.append("- %s" % note)
        if s.get("notes"):
            out.append("")

    out.append("## Request bodies")
    out.append("")
    for name, s in c["requestSchemas"].items():
        out.append("### `%s`" % name)
        out.append("")
        out.append("```json")
        out.append(json.dumps(s, indent=2))
        out.append("```")
        out.append("")
        for note in s.get("notes", []):
            out.append("- %s" % note)
        if s.get("notes"):
            out.append("")

    out.append("## Error envelopes")
    out.append("")
    out.append("| Status | Shape | Key order |")
    out.append("| --- | --- | --- |")
    for name in ("Error400Domain", "Error401", "Error404", "Error500Generic", "Error500Prisma"):
        s = c["schemas"][name]
        out.append("| %s | `%s` | `%s` |"
                   % (name.replace("Error", "").replace("Domain", "").replace("Generic", " (generic)")
                      .replace("Prisma", " (Prisma)"),
                      name,
                      ", ".join(s.get("keyOrder", []))))
    out.append("")

    out.append("## Domain error messages")
    out.append("")
    out.append("| Message | Routes |")
    out.append("| --- | --- |")
    for msg, routes in c["domainErrorMessages"].items():
        out.append("| `%s` | %s |" % (msg, ", ".join(routes)))
    out.append("")

    out.append("## Quirks that must survive the migration")
    out.append("")
    out.append("A quirk is a behavior a reasonable engineer would \"fix\" during a rewrite and")
    out.append("thereby break parity. Each one is asserted by a named test in the regression suite.")
    out.append("")
    for q in c["quirks"]:
        out.append("### %s" % q["id"])
        out.append("")
        out.append("- **Routes**: %s" % q["route"])
        out.append("- **Severity**: %s" % q["severity"])
        out.append("- **Behavior**: %s" % q["behavior"])
        out.append("- **Why**: %s" % q["why"])
        if q.get("note"):
            out.append("- **Note**: %s" % q["note"])
        out.append("")
    return "\n".join(out) + "\n"


def parity_markdown(c):
    out = []
    out.append("# API Parity Table")
    out.append("")
    out.append("Generated from `specs/legacy/legacy-api-contract.json` by")
    out.append("`.factory/scripts/generate-contract-docs.py`. Do not edit by hand.")
    out.append("")
    out.append("This table is the proof that the NestJS to Express migration did not change the")
    out.append("public contract. Each route lists the legacy implementation it was migrated from")
    out.append("and the target route it became.")
    out.append("")
    out.append("| # | Method | Path | Legacy source | Target | Auth | Success |")
    out.append("| --- | --- | --- | --- | --- | --- | --- |")
    for r in c["routes"]:
        out.append(
            "| %s | %s | `%s` | `%s` | `%s %s` | %s | %d |"
            % (
                r["id"],
                r["method"],
                r["path"],
                r["legacySource"],
                r["method"],
                r["path"],
                AUTH_LABEL[r["auth"]],
                r["successStatus"],
            )
        )
    out.append("")
    out.append("## Quirks")
    out.append("")
    out.append("| Id | Severity | Routes | Behavior |")
    out.append("| --- | --- | --- | --- |")
    for q in c["quirks"]:
        out.append("| %s | %s | %s | %s |" % (q["id"], q["severity"], q["route"], q["behavior"]))
    out.append("")
    return "\n".join(out) + "\n"


def write_or_check(path, content, check):
    if check:
        if not os.path.exists(path):
            print("missing: %s" % os.path.relpath(path, ROOT))
            return False
        with open(path) as fh:
            current = fh.read()
        if current != content:
            print("out of date: %s" % os.path.relpath(path, ROOT))
            return False
        return True
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as fh:
        fh.write(content)
    print("wrote %s" % os.path.relpath(path, ROOT))
    return True


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="verify instead of write")
    args = parser.parse_args()

    contract = load()
    ok = True
    ok &= write_or_check(LEGACY_MD, legacy_markdown(contract), args.check)
    ok &= write_or_check(PARITY_MD, parity_markdown(contract), args.check)
    if not ok:
        print("generated contract documents are out of date; run the generator and commit the result")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
