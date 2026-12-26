# Juragan Desa

A satirical Indonesian village farming game for Roblox: plant, sell, climb the ranks, cheat, get raided.

- **Where the project is and what is next:** [STATUS.md](STATUS.md)
- **Direction, gates and definition of done:** [docs/v2/plan/MASTER_PLAN.md](docs/v2/plan/MASTER_PLAN.md)
- **All docs:** [docs/README.md](docs/README.md)
- **Working in this repo:** [CONTRIBUTING.md](CONTRIBUTING.md) for people, [AGENTS.md](AGENTS.md) for AI agents

## Run it

First time on a machine: follow [docs/SETUP.md](docs/SETUP.md). After that:

```bash
rojo serve
```

In Studio: Plugins → Rojo → **Connect**, then **Play**. Edits in `src/` sync live. On Windows, `dev.bat` starts
Rojo and opens `JuraganDesa.rbxl` in one go.

## Check it

```bash
lune run tests/run.luau
```
```bash
selene src
```

Add `-- <name>` to the first command to run only the matching tests. Manual cases are in
[docs/v2/qa/PLAYTEST_CASES.md](docs/v2/qa/PLAYTEST_CASES.md).

## Admin panel

Press **P** or **F2** in game. It opens only for the UserIds in `src/server/Live/Admins.luau`, checked on the server.
Overrides go through `LiveConfig`, so they survive a restart and reach every server; the stores are
`LiveConfig_v1_Studio` in Studio and `LiveConfig_v1` live. Details: [TECH.md](docs/v2/plan/TECH.md) §4 and §5.

## Layout

| Folder | What is in it |
|---|---|
| `src/server`, `src/client`, `src/shared` | The game. Balance and content are tables in `src/shared/Config` |
| `tests` | Lune specs; the runner is `tests/run.luau` |
| `tools` | Icon and audio pipelines (Python), Studio scripts (`tools/studio`) |
| `assets` | Blender sources, exports, audio sources |
| `docs` | Plans, tech reference, testing, archive |
