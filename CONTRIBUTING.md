# Working on After the Sirens

Read the [project charter](docs/PROJECT_CHARTER.md), [architecture](docs/TECHNICAL_ARCHITECTURE.md), and relevant milestone before changing game content. The original concept is a reference; current production refinements are recorded in the charter and decision register.

## Small, reviewable changes

Use focused branches such as `feat/player-controller`, `art/neral-street-kit`, or `fix/checkpoint-recovery`. Keep each change tied to a task ID and state which platforms were checked. A Windows-only check does not close an Android acceptance item.

Implementation reports should state the behavior changed, reason, tests actually run, exported builds actually produced, and remaining risks. Mark unexecuted checks as Not run. Documents and task tables cannot substitute for game or device evidence.

## Source and asset layout

- `docs/` contains reference and production decisions.
- `assets_source/` is the future location of editable Blender, painting, and audio masters.
- `game/` is the future Godot project root, with reproducible runtime exports.
- `builds/` and `exports/` are local generated output destinations and are ignored.

Do not create duplicate definitions of mission outcomes or persistent world state. Follow the ownership boundaries in the architecture document. Prefer small scripts and explicit data over a single campaign script containing every system.

## Binary assets and Git LFS

The repository's attributes assign production binary assets to Git LFS. The two tiny, original M0 fixture files have explicit path exceptions in `.gitattributes` and are ordinary Git blobs; see ADR-013 in [Decisions and risks](docs/DECISIONS_AND_RISKS.md). This exception does not validate LFS transfer. Before the first LFS-managed binary commit:

1. Install and initialize Git LFS in the authoring environment.
2. Confirm `git lfs version` and the attributes for a representative file.
3. Commit and transfer one approved sample asset.
4. Clone into a clean location, materialize LFS objects, and import it into the pinned engine.
5. Confirm future CI checkouts request LFS materialization before running imports or exports.

The sample's materialized bytes must match the recorded asset hash. An LFS pointer is not a runnable model or texture. Check account storage and transfer arrangements before adding large collections. See [GitHub's LFS documentation](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-git-large-file-storage).

## Asset records and public repository

Every accepted external asset needs a source URL, author/provider, license evidence, modification notes, and an explicit record of whether its source files can be placed in this public repository. A right to use an asset inside a game does not itself establish the project decision to publish its editable source. Keep restricted masters outside public Git and document how authorized builds obtain them.

Planned original assets remain marked planned until created and reviewed. Complete the [asset register](docs/ASSET_REGISTER.csv) as work progresses; do not invent a completed license or author record.

## Generated files and private configuration

Keep engine caches, build outputs, signing keys, machine paths, credentials, and local environment secrets out of commits. Track required source metadata, scene/resource files, and Godot import settings that make clean imports reproducible. Store public export settings separately from signing credentials.

## Before a pull request

Review the actual diff. Check relative documentation links, task status, source attribution, and any new asset records. For implementation, run the relevant targeted checks and both platform gates required by the milestone. Broaden testing only when the change or release gate calls for it.

No executable CI workflow is part of the initial documentation package. Add and verify workflows during toolchain implementation, using the frozen engine version and matching export templates.
