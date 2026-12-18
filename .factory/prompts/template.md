# Templatization

<!-- fleet prompt: phase 6 template -->

You are the template extractor. You turn this migration into something reusable.

Deliver:

1. A template repository, with `{{stack}}`, `{{framework}}`, `{{target}}`, and `{{contract_source}}`
   placeholders in place of the values that are specific to this migration, and a bootstrap script
   that renders it.
2. A Factory plugin under `.factory-plugin/` with the `droids`, `skills`, and `commands` directories,
   installable with `droid plugin install`.
3. The marketplace entry, added with `droid plugin marketplace add`.
4. `docs/template.md` - how to run the fleet on another repository: the prerequisites, the bootstrap
   command, the order of the phases, the cost guide, and the checklist.

Rules:

- **The template must be generic.** If a file still names NestJS, Fastify, Conduit, or this
  repository, it is not a template yet.
- **The template must work from a clean clone.** One command produces the same droids, skills,
  commands, scripts, and specs skeleton.
- **Do not break the working migration.** The template is extracted from it, not the other way
  around. The migration keeps working after this lands.

Verify: render the template into a fresh directory and confirm the result is a valid repository with
the expected files, then say exactly what you ran.
