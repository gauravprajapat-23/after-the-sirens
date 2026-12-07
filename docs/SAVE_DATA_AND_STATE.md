# Save Data and State

**Status:** Proposed contract; storage, migrations, and interruption behavior require implementation and validation.  
**Scope:** Identical offline campaign semantics on Windows PC and Android.  
**Related:** [Technical architecture](TECHNICAL_ARCHITECTURE.md), [Game design](After_the_Sirens_Game_Design.md).

## 1. Persistent and transient state

The campaign snapshot is authoritative. Save logical state, then reconstruct scene presentation. Do not serialize live nodes, script instances, navigation paths, platform handles, or absolute device paths.

| Persistent state | Required contents |
| --- | --- |
| Progress | Chapter, quest stages, objective IDs, completed interactions, accepted promises and outcomes |
| World | District variant, changed entity IDs, claimed supplies, repaired devices, safe checkpoint anchor |
| Player | Health, energy, condition, inventory, protected documents, validated placement |
| Group | Companion IDs, actual travel service, assigned loads, rendezvous, waiting/following intent |
| Journey | Planning blocks, active sequence time remaining, booked departure, known fallback arrangements |
| Evidence | Source, destination, original observed/sent time or unknown, received time, confidence, supersession |
| Story | Reunion facts, dialogue memories, pending/completed cinematic transitions, housing and education arrangements |
| Consistency | State revision, applied transaction IDs, generated supply outcomes or deterministic seed/counter |

Transient state includes camera interpolation, particles, footsteps, decorative debris motion, UI hover, touch contact IDs, movement velocity, and current navigation queries. Settings live separately: accessibility choices survive checkpoint rollback; graphics and input preferences remain device-specific.

Logical location includes a stable district and safe anchor. An optional validated transform may refine placement, but a missing or unsafe transform falls back to the anchor. Never load a player inside newly collapsed geometry. Companion recovery follows the saved travel group, not a default list that silently reunites separated characters.

## 2. Versioned portable envelope

Use UTF-8 JSON with an explicitly validated envelope. Godot supplies JSON parsing and serialization; a successful parse is not application-level validation, and its number parsing needs deliberate type/range checks.[S1]

| Field | Contract |
| --- | --- |
| `format_id` | Fixed identifier for this game's saves |
| `schema_version` | Small validated positive integer; independent of engine version |
| `content_version`, `build_id` | Content compatibility and diagnostic identifiers |
| `campaign_id`, `slot_id` | Opaque strings; never file paths supplied by the save |
| `generation`, `state_revision` | Bounded nonnegative integer counters |
| `saved_at_utc` | Informational timestamp; never controls gameplay deadlines |
| `checkpoint_id` | Stable recovery point in the content registry |
| `payload_json` | Exact serialized domain payload, stored as a JSON string |
| `payload_sha256` | Digest of the UTF-8 bytes of that decoded payload string |

Keeping the serialized payload explicit avoids hashing a differently reordered object after parsing. The digest detects accidental corruption; it is not an authenticity or anti-cheat guarantee. Validate envelope fields separately. IDs are strings, vectors use named finite numeric components, and integer fields require exact integral values within documented ranges.

Apply size/depth limits, allowed fields, valid enums, inventory bounds, and content-registry checks before creating state. Check envelope metadata against the payload and expected slot/generation filename. Save data cannot choose resource paths or instantiate objects. Missing critical IDs need a migration or an explained incompatibility result. Reject unknown newer schemas without overwriting them. A portable schema supports shared validation fixtures; automatic account synchronization and a user-facing transfer feature are not implied.

## 3. Consistent transactions and duplicate protection

Every consequential interaction has a stable operation ID tied to its campaign occurrence. Validate its prerequisites and expected revision, then commit resource cost, world change, quest result, and receipt together. Repeating a completed operation returns its recorded result. A conflicting option for the same resolved decision is rejected. Repeated touch input or a duplicated animation callback cannot grant a second reward.

Capture snapshots only between complete transactions. Cinematic start and completion are explicit transactions: a saved pending transition resumes at its safe beginning; a completed transition resumes at its handoff. Watching and skipping use the same completion operation. Active deadlines restore their saved remaining duration, with no elapsed real-world time charged while the application was closed.

Housing, community membership, and Mira's education destination remain separate fields. Ending presentation derives from these facts rather than replacing them with a single ending label.

## 4. Storage and recovery protocol

Store generations beneath `user://saves/`; Godot identifies `user://` as the location for persistent writable application data.[S2] Use one serialized writer. It receives an immutable snapshot and cannot inspect a changing scene tree.

1. Allocate a unique generation filename in the same slot directory; never overwrite the last valid generation.
2. Write a temporary envelope, check errors, flush/close, then reopen and validate its payload and schema.
3. Rename it to its final generation filename and check the result. Only a validated final file counts as saved.
4. Retain at least three recent valid generations plus a protected chapter-start recovery. Prune older files only after the new final file is validated.
5. On load, inspect final generations from newest to oldest. Ignore unfinished temporary files; report fallback to an older valid save. A damaged optional index cannot hide the recoverable generations.

Godot documents buffer flushing through FileAccess and renaming through DirAccess.[S3][S4] This design intends crash-safe publication but does not assume those APIs guarantee atomic replacement or physical power-loss durability across all filesystems. Preserving complete generations and testing interrupted operations are required. Disk-full or write failure must show an unsaved-progress notice while keeping previous saves intact.

## 5. Interruptions, migration, and validation gates

Save at chapter boundaries, before irreversible choices, after important committed outcomes, and periodically during stable play. The pre-choice recovery and post-choice result must remain separate recoverable generations. Android background suspension requests a best-effort save, but cannot be the only save trigger: Godot warns that a suspended mobile application can be killed.[S5] Stop active timers and clear held inputs on suspension; resume in a paused, readable state. Handle Android Back through the game's pause/navigation policy rather than accidental immediate exit.[S5]

Migrations transform validated copies one schema step at a time, preserve source generations, and produce a new verified generation. Keep fixtures from each supported version. Device graphics settings do not alter campaign migration or outcomes.

Required checks on both exported platforms: termination during each write stage; truncated/corrupt newest generation; storage exhaustion; duplicate choices; repeated cinematic skip; reload in each destruction state; missing optional supplies; companion regrouping after route divergence; pause during an active deadline; unknown newer schema; and shared Windows/Android fixture equivalence. These are planned acceptance checks, not completed test results.

## Official sources

Reviewed 8 December 2026; verify API details against the engine patch locked in M0.

- [S1 — JSON](https://docs.godotengine.org/en/stable/classes/class_json.html)
- [S2 — File paths and persistent user data](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html)
- [S3 — FileAccess](https://docs.godotengine.org/en/stable/classes/class_fileaccess.html)
- [S4 — DirAccess](https://docs.godotengine.org/en/stable/classes/class_diraccess.html)
- [S5 — Handling quit requests](https://docs.godotengine.org/en/stable/tutorials/inputs/handling_quit_requests.html)
