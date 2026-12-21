# Contributing

Thanks for your interest. ci-tracer is maintained by two people; this file describes how we work, and outside contributors follow the same flow.

## Setup

```bash
uv sync
uv run pre-commit install
uv run pytest
```

Docker-based tests are marked `@pytest.mark.docker` and skipped by default. Run them with:

```bash
uv run pytest -m docker
```

## Workflow

1. **Pick or open an issue.** Every change starts from an issue with a goal and a definition of done.
2. **Branch** from `main`: `a/<short-topic>`, `b/<short-topic>`, or `<your-name>/<short-topic>` for outside contributors.
3. **Commit** with [Conventional Commits](https://www.conventionalcommits.org/): `feat:`, `fix:`, `docs:`, `test:`, `refactor:`, `chore:`.
4. **Open a pull request.** `main` is protected: a PR needs one approving review and a green CI (`ci-ok`). We review within 24 hours.
5. **Squash merge.** The branch is deleted automatically.

## Checks that must pass

| Check | Command |
| --- | --- |
| Lint | `uv run ruff check .` |
| Format | `uv run ruff format --check .` |
| Types | `uv run mypy` |
| Tests | `uv run pytest` |

## Contracts

The trace format (`schema/trace-v1.json`), the case format (`schema/case-v1.json`) and the public interfaces between modules are contracts between the two halves of the project. To change one, open an issue with the **sözleşme** (contract) label; both maintainers approve, and the schema and contract tests change in the same PR.

## Decisions

Significant decisions are recorded as ADRs in [`docs/adr/`](docs/adr/). Copy `000-template.md` to start a new one.

## Secrets

Never commit API keys. Use `.env` (git-ignored; see `.env.example`) locally and repository secrets in GitHub Actions.

## Labels

| Label | Meaning |
| --- | --- |
| `owner:A` / `owner:B` | Who owns the issue (systems / ML) |
| `ortak` | Shared work, both maintainers |
| `faz:0` … `faz:4` | Roadmap phase |
| `sözleşme` | Changes a shared contract |
| `run-docker` | On a PR: also run the Docker integration tests |
