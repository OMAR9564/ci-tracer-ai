# ci-tracer

> **Status: early development (pre-alpha).** Nothing here is ready to install yet. Follow the [milestones](../../milestones) to see where we are.

**ci-tracer finds and fixes failing tests in Python projects with an AI agent.** Every step the agent takes is recorded and can be replayed exactly, and the agent runs on a small model distilled from a large one, so it works on a laptop, offline, for free.

## Why

- **Coding agents are hard to debug.** LLMs are not deterministic, so a failure you saw once may never happen again. ci-tracer records every model call and tool call, and replays a run byte for byte without calling the model.
- **Big models cost money for simple jobs.** Fixing a broken test rarely needs a frontier model. ci-tracer distills a large teacher model's behaviour into a small local model and measures how close it gets.

## How you will use it (planned)

```bash
pip install ci-tracer
ci-tracer init        # adds a [tool.ci-tracer] section to pyproject.toml
ci-tracer run         # runs your tests; if any fail, the agent proposes a fix
```

One core, four entry points:

| Entry point | Command | When it runs |
| --- | --- | --- |
| CLI | `ci-tracer run` | On demand |
| pytest plugin | `pytest --fix` | After a failing test run |
| Git hook | `ci-tracer hook install` | Before `git push` |
| GitHub Action | `uses: OMAR9564/ci-tracer-ai@v1` | When CI fails; opens a pull request, never merges |

The agent only reads files, applies patches and runs your test command. It never edits test files and always shows the diff before changing anything.

## Roadmap

| Milestone | Goal |
| --- | --- |
| M0 · Temel | Repo, CI, shared data contracts |
| M1 · Hata fabrikası | 1,000+ verified bug cases from 20+ open-source repos |
| M2 · Ajan + kayıt | Agent + recorder; teacher model baseline |
| M3 · Damıtma + replay | Exact replay, failure minimization, distilled small model |
| M4 · Yayın v0.1 | PyPI release, all four entry points, Trace Viewer, benchmark |

## Development

Requires Python 3.11+ and [uv](https://docs.astral.sh/uv/).

```bash
git clone https://github.com/OMAR9564/ci-tracer-ai.git
cd ci-tracer-ai
uv sync
uv run pre-commit install
uv run pytest
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the workflow.

## License

[Apache-2.0](LICENSE)
