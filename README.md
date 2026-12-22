# Garage Ops

Rails 8 operating platform for an auto garage. Docker-only development environment — Ruby is not required on the host.

## Start development

```sh
bin/setup
```

Builds the application image, starts PostgreSQL, Redis, Puma, Sidekiq, and the Tailwind watcher, prepares the database through the migration-owner role, and exposes the Rails health endpoint at `http://localhost:3000/up`.

## Stack

- Ruby on Rails 8
- PostgreSQL 17
- Redis + Sidekiq
- Tailwind CSS
- Docker Compose

## Status

Bare mirror — core scaffolding, database structure, and Docker orchestration are in place. Business logic is in active development.
