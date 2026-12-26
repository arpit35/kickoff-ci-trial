# 0002: Stack

- **Status:** accepted
- **Date:** 2026-12-26
- **Decided by:** the set-up; the content is invented
- **Slice:** the kickoff

## Context

A web app and an API that a test of the set-up can build, start and check.

## Decision

| Layer                            | Choice                                | Version                |
| -------------------------------- | ------------------------------------- | ---------------------- |
| Runtime of the app and the tools | Node                                  | 26 (long-term support) |
| Web app                          | React, Vite, Tailwind CSS, TypeScript | 19, 8, 4, 6            |
| API                              | Python, FastAPI, SQLAlchemy, Alembic  | 3.14, 0.168, 2.1, 1.20 |
| Data                             | Postgres, Valkey, S3                  | 18, 9, any             |
| Browser tests                    | Playwright                            | 1.64.1                 |

The exact versions are in the lockfiles.

## Consequences

An update of one of them is a change of its own.
