---
name: aws-deploy
description: Deploy a containerized service to AWS with the database migration as a separate step, a smoke test through the load balancer, and a documented rollback. Use when releasing to ECS Fargate behind an ALB with RDS Postgres.
allowed-tools:
  - Read
  - Grep
  - Glob
  - Create
  - Edit
  - Execute
version: 1.0.0
user-invocable: true
---

# AWS Deploy

## Order of operations

The order is the safety property. Never reorder it.

1. **Preconditions.** Confirm the release tag exists, the AWS account and region are the expected
   ones, and every resource (ECR repo, ECS cluster, ALB, target group, RDS) exists. Print the
   account ID and region and compare them to the task definition.
2. **Build and push the image.** Tag with the git SHA and push. Also push the version tag.
3. **Run the migration as a one-shot ECS task.** It MUST complete before the service update. Wait
   for `STOPPED` with exit code 0. **If it fails, stop. Do not update the service.**
4. **Update the ECS service** to the new task definition revision. Wait for steady state. Confirm
   the deployment is `COMPLETED` and that no task is in a crash loop.
5. **Smoke test through the ALB.** Not against the container directly. The ALB is the thing users
   reach.
6. **Record the image tag and the task definition revision.** That is the rollback target.

## Rollback

- Update the ECS service back to the previous task definition revision, then re-run the smoke test.
- If the migration was additive, the old schema still supports the old task definition.
- If the migration was NOT additive, stop and report. A reverse data migration needs a human
  decision.

## Rules

- Never run a destructive database command against anything but a disposable local database.
- Never put a secret on a command line, and never echo a secret value into the log.
- Confirm account and region before every write. A wrong-region deploy is worse than a failed one.
- The deploy is not done until the ALB smoke test passes. A healthy ECS task behind a broken ALB is
  not a deployment.

## Smoke test checklist

- Liveness endpoint returns 200.
- Readiness endpoint returns 200 and reports the database reachable.
- One public GET route returns 200 with the expected shape.
- The OpenAPI document is served.
- One authenticated round trip succeeds: register, log in, create, read back, delete.
