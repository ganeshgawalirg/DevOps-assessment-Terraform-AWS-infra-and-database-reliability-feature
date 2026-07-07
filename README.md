# DevOps Assessment: Terraform + Database Reliability

AWS infrastructure (ALB -> ECS Fargate -> RDS) written in Terraform, plus a local
Postgres setup with seed data, query optimization and backup/restore scripts.

Nothing here needs a real AWS account. Terraform is set up for plan-only review,
and all database work runs locally through Docker Compose.

## Repo layout

```
infra/
  modules/
    network/        vpc, subnets, igw, nat, route tables
    ecs/            alb, ecs cluster, task definition, service, iam
    rds/            db subnet group, security group, postgres instance
  envs/
    dev/            small sizing, retention 1 day, deletion protection off
    prod/           bigger sizing, multi-az, retention 14 days, deletion protection on
db/
  migrations/       schema + indexes
  seed/             seed data (~5000 bookings)
scripts/
  backup.sh         timestamped pg_dump
  restore.sh        restore into a fresh database
docker-compose.yml  local postgres 16
.github/workflows/  terraform checks + plan on PRs
```

## Part 1 & 2: Terraform

Traffic flow: Internet -> ALB (public subnets) -> ECS Fargate tasks (private subnets) -> RDS (private subnets).

Security groups chain into each other, so there is no CIDR-based access anywhere
in the path:

- ALB SG: allows 80 from the internet
- ECS SG: allows the container port only from the ALB SG
- RDS SG: allows 5432 only from the ECS SG

RDS is `publicly_accessible = false` and sits in private subnets, so the only way
in is through the ECS tasks. The container is a plain nginx image as a placeholder.

### Running it

```bash
cd infra/envs/dev        # or infra/envs/prod

terraform init
terraform fmt -check -recursive ../..
terraform validate
terraform plan -refresh=false
```

No AWS credentials needed. The provider block has `skip_credentials_validation`
etc. so init/validate/plan work offline. Those flags are only for this
assessment, they would be removed for a real deployment.

State is local for the same reason. Each env has the S3 backend config commented
out in `backend.tf` (same bucket, different key per env) which is what I would
enable for real use.

### dev vs prod

| Setting             | dev         | prod         |
|---------------------|-------------|--------------|
| ECS task            | 256 / 512   | 512 / 1024   |
| Desired count       | 1           | 2            |
| RDS instance        | db.t3.micro | db.t3.medium |
| Storage             | 20 GB       | 100 GB       |
| Multi-AZ            | no          | yes          |
| Backup retention    | 1 day       | 14 days      |
| Deletion protection | off         | on           |
| Final snapshot      | skipped     | taken        |

## Part 3: GitHub Actions

`.github/workflows/terraform.yml` runs on PRs that touch `infra/`. It runs
fmt, init, validate and `plan -refresh=false` for both envs (matrix), uploads
the plan as an artifact and posts the plan output as a PR comment.

## Part 4 & 5: Local database

```bash
docker compose up -d
```

First start runs the migrations and seed automatically (mounted into
`/docker-entrypoint-initdb.d`). Wait a few seconds for the seed to finish, then:

```bash
docker compose exec db psql -U hotel -d hotels -c "SELECT count(*) FROM hotel_bookings;"
docker compose exec db psql -U hotel -d hotels -c "SELECT count(*) FROM booking_events;"
```

Expect ~5000 bookings and ~9000 events, spread over 8 cities, 4 orgs and 5 statuses.

Connection details: host `localhost:5433` (5433 to avoid clashing with a local
postgres), db `hotels`, user `hotel`, password `hotel123`.

### Query optimization

The query being optimized:

```sql
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi'
  AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;
```

Index added (in `db/migrations/002_indexes.sql`):

```sql
CREATE INDEX idx_bookings_city_created_at ON hotel_bookings (city, created_at);
```

Why this one: the query filters on `city` with equality and `created_at` with a
range. A composite index with the equality column first lets Postgres jump
straight to the `delhi` slice, then walk only the last 30 days inside it. With
the columns the other way around it would have to scan every city in the date
range and filter. `org_id`, `status` and `amount` are aggregation columns, they
don't help the lookup, so I left them out of the index. (If this exact report
ran constantly, an `INCLUDE (org_id, status, amount)` covering index would allow
index-only scans, but that felt like overkill here.)

I also added `booking_events (booking_id)` since events are always fetched per
booking and FKs don't get indexed automatically.

Verify it is used:

```bash
docker compose exec db psql -U hotel -d hotels -c "
EXPLAIN ANALYZE
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi'
  AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;"
```

The plan should show an Index Scan on `idx_bookings_city_created_at` instead of
a Seq Scan. On the seeded data this runs in under a millisecond.

## Part 6: Backup and restore

```bash
./scripts/backup.sh
```

Creates `backups/hotels_<timestamp>.sql.gz` via `pg_dump`.

```bash
./scripts/restore.sh                     # newest backup
./scripts/restore.sh backups/<file>      # specific backup
```

Restore drops and recreates a separate `hotels_restore` database inside the same
container and loads the dump there, so the original `hotels` db is never touched.

### Verifying the restore

The script prints row counts from the restored db at the end. To check by hand:

```bash
# counts should match between the two databases
docker compose exec db psql -U hotel -d hotels -c "SELECT count(*) FROM hotel_bookings;"
docker compose exec db psql -U hotel -d hotels_restore -c "SELECT count(*) FROM hotel_bookings;"

# spot-check actual data, not just counts
docker compose exec db psql -U hotel -d hotels_restore -c \
  "SELECT city, count(*) FROM hotel_bookings GROUP BY city ORDER BY city;"
```

A stronger check: run `backup.sh`, delete some rows from `hotels`, run
`restore.sh`, and confirm `hotels_restore` still has the original counts.

## Teardown

```bash
docker compose down -v   # -v also removes the data volume
```
