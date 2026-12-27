# Tidepool

A shared habit tracker for small groups

**This repository is a temporary test of a project set-up. Its content is invented, nobody uses it, and it will be deleted.**

Tidepool is made up: a list of habits that a small group shares. The app, the API and the plan are only as large as the
checks need to have something to look at. What is tried here is everything around them:

- whether CI runs from the first push on, and says the right thing when something is wrong;
- whether the images build, start and pass their scans, and the whole local stack comes up from nothing;
- whether the scenarios of a milestone run on Windows, Linux and macOS, in three browsers at seven sizes.

Nothing is published or deployed from here, and nothing in it is a secret.

This file is the one place that says how to run, build, test, configure and deploy the project. How the work is organised is in
[`CLAUDE.md`](CLAUDE.md), the plan in [`research/plan/`](research/plan/), and where the work stands in [`research/PROGRESS.md`](research/PROGRESS.md).
Whoever changes one of the facts below changes this file in the same slice.

## Contents

- [Quick start](#quick-start)
- [Prerequisites](#prerequisites)
- [Repository layout](#repository-layout)
- [Stack](#stack)
- [Scripts](#scripts)
- [Testing](#testing)
- [Environment variables](#environment-variables)
- [Services and ports](#services-and-ports)
- [Observability](#observability)
- [Deployment](#deployment)
- [CI](#ci)
- [Upgrades](#upgrades)
- [Troubleshooting](#troubleshooting)
- [Conventions](#conventions)

## Quick start

```bash
node infra/docker/stack.mjs    # writes .env, builds, starts, waits, and shows the addresses
```

## Prerequisites

| Tool                | Version                   | Why                                                       |
| ------------------- | ------------------------- | --------------------------------------------------------- |
| Git                 | any supported release     |                                                           |
| Node.js             | 26                        | The delivery tools in `research/`                         |
| pnpm                | 12.14.0, through corepack | The packages of `frontend/`                               |
| uv                  | 0.13.1                    | Python 3.14 and the packages of `backend/`                |
| Docker with Compose | 5.6 or newer              | The local stack, the tests against Postgres, the pictures |

uv brings Python by itself. `corepack enable pnpm` brings the package manager; newer Node needs `npm install --global corepack` first.

## Repository layout

The reasons are in [ADR 0001](docs/adr/0001-repository-layout.md). Every project stands alone in its own folder, and the root holds none.

| Path                           | Holds                                                                                     |
| ------------------------------ | ----------------------------------------------------------------------------------------- |
| `frontend/`                    | The web app                                                                               |
| `backend/`                     | The API, a uv workspace                                                                   |
| `infra/`                       | The images, the local stack, the telemetry stack                                          |
| `compose.yaml`                 | The local stack                                                                           |
| `docs/`                        | Decision records, architecture, design, runbooks, the data map, what is new               |
| `research/`                    | The research, the plan, the ledger, the delivery records and their tools, the review page |
| `.claude/`                     | Agent definitions and project skills                                                      |
| `CLAUDE.md`, `CHANGELOG.md`    | The working rules, the changes for developers                                             |
| `.editorconfig`                | How editors save                                                                          |
| `.gitattributes`, `.gitignore` | How git stores line ends, what stays out of git                                           |
| `.vscode/`                     | Settings and extensions of the editor                                                     |
| `.env.example`                 | Every variable                                                                            |

## Stack

The reasons, and what was not chosen, are in the stack's record in [`docs/adr/`](docs/adr/README.md).

| Layer            | Choice                                                           | Pinned in                                          |
| ---------------- | ---------------------------------------------------------------- | -------------------------------------------------- |
| Web app          | React 19, Vite 8, Tailwind CSS 4, TypeScript 6                   | `frontend/package.json`, `frontend/pnpm-lock.yaml` |
| API              | FastAPI, SQLAlchemy, Alembic on Python 3.14                      | `backend/uv.lock`, `backend/.python-version`       |
| Services         | Postgres 18, Valkey 9, an S3 store, Keycloak 26                  | `compose.yaml`                                     |
| Tests and checks | Vitest, Playwright, axe, ESLint, Prettier; pytest, Ruff, pyright | the two lockfiles                                  |

## Scripts

| Where       | Command                                                                      | What it does                                                 |
| ----------- | ---------------------------------------------------------------------------- | ------------------------------------------------------------ |
| root        | `node research/delivery/tools/verify.mjs --list-steps --slice S-001 --check` | Shows which checks a slice would run                         |
| root        | `node research/plan/build-roadmap.mjs --strict`                              | Checks the plan and builds its readable files                |
| `frontend/` | `pnpm dev`, `pnpm build`, `pnpm preview`                                     | The app while developing, its build, and the build served    |
| `frontend/` | `pnpm typecheck`, `pnpm lint`, `pnpm format:check`, `pnpm format`            | The static checks; the last one formats the whole repository |
| `frontend/` | `pnpm test`, `pnpm test:coverage`, `pnpm test:e2e`, `pnpm test:visual`       | The tests                                                    |
| `frontend/` | `pnpm gen:api`                                                               | Makes the API's types from its document                      |
| `backend/`  | `uv run ruff check`, `uv run ruff format`, `uv run pyright`, `uv run pytest` | The checks and tests                                         |
| root        | `node infra/docker/stack.mjs`                                                | Starts the local stack                                       |

## Testing

| Kind                                | Command            | Where                           | Needs                            |
| ----------------------------------- | ------------------ | ------------------------------- | -------------------------------- |
| Unit, component, guards             | `pnpm test`        | `frontend/tests/`               |                                  |
| Browser, milestones                 | `pnpm test:e2e`    | `frontend/e2e/`                 | `pnpm exec playwright install`   |
| Pictures                            | `pnpm test:visual` | `frontend/e2e/*.visual.spec.ts` | Docker                           |
| Unit, contract, integration, guards | `uv run pytest`    | `backend/tests/`                | Docker for the integration tests |

A slice runs the tests of what it changed; the milestone runs all of them, with the coverage gate from `research/delivery/delivery.config.json`. Which change needs which kind of test is in
[`CLAUDE.md`](CLAUDE.md#testing), and which checks run when is in [its next section](CLAUDE.md#verification).

## Environment variables

`.env.example` lists every variable with a comment. Copy it to `.env`, and fill in the values marked `CHANGE_ME`.
Secrets live in `.env`, which git ignores, and in the deployment's secret store, nowhere else. Whatever reaches a user's device is public.

| Variable                             | Used by        | Default                | What it does                    |
| ------------------------------------ | -------------- | ---------------------- | ------------------------------- |
| `*_PASSWORD`, `*_KEY`, `*_KEY_ID`    | `compose.yaml` | made by `init-env.mjs` | The secrets of the local stack  |
| `*_HOST_PORT`, `*_MEMORY`, `*_IMAGE` | `compose.yaml` | in `.env.example`      | Ports, memory limits and images |
| `DATABASE_URL`, `VALKEY_URL`         | `backend/`     | none                   | The database and the cache      |
| `IDLE_CONNECTION_SECONDS`            | `backend/`     | `75`                   | Keeps an idle connection open   |
| `VITE_SUPPORT_ADDRESS`               | `frontend/`    | `help@example.com`     | What support answers to         |

## Services and ports

| Service      | Address                                        | Started by              |
| ------------ | ---------------------------------------------- | ----------------------- |
| Web app      | `http://localhost:8080` (`WEB_HOST_PORT`)      | profile `app`           |
| API          | `http://localhost:8000` (`API_HOST_PORT`)      | profile `app`           |
| Sign-in      | `http://localhost:8180` (`KEYCLOAK_HOST_PORT`) | profile `auth`          |
| Mail catcher | `http://localhost:8025` (`MAIL_HOST_PORT`)     | profile `core`          |
| Grafana      | `http://localhost:3000` (`GRAFANA_HOST_PORT`)  | profile `observability` |

The others are in [`infra/docker/README.md`](infra/docker/README.md).

## Observability

Off until somebody looks: [`infra/observability/README.md`](infra/observability/README.md) says how to start Grafana. The runbooks are in [`docs/runbooks/`](docs/runbooks/README.md).

## Deployment

Nothing is deployed, and nothing will be. The steps of a release are in [`docs/runbooks/release.md`](docs/runbooks/release.md).

## CI

`ci.yml` runs on every push and pull request, and `ci-gate` is its one result. `e2e-matrix.yml` is started by hand for a milestone. A public repository pays nothing for the runners.

## Upgrades

Everything the project builds on is pinned: runtimes, packages, and whatever else it uses, such as images. An update is a change of its own and is read before it is taken; a major goes in alone, so that a
regression points to one change. New releases wait a few days before they are taken, because a compromised release is usually found in its first days; security fixes do not wait.

| Pin        | Where                                                                              |
| ---------- | ---------------------------------------------------------------------------------- |
| Node       | `frontend/.nvmrc`, `infra/docker/web.Dockerfile`, `.github/ci.config.json`         |
| Python, uv | `backend/.python-version`, `backend/pyproject.toml`, `infra/docker/api.Dockerfile` |
| Images     | `compose.yaml`, `infra/`, `frontend/playwright.Dockerfile`                         |
| Actions    | `.github/workflows/`                                                               |

No bot is installed.

## Troubleshooting

One entry a problem: what one sees, why, what to do.

## Conventions

- [`CLAUDE.md`](CLAUDE.md): workflow, definition of done, test tiers, commits. Nested files hold the rules of each part.
- [`docs/adr/`](docs/adr/README.md): why the architecture is as it is.
- [`research/delivery/`](research/delivery/README.md): briefs, reports and milestone records.
- [`CHANGELOG.md`](CHANGELOG.md) for developers, [`docs/whats-new.md`](docs/whats-new.md) for users.
