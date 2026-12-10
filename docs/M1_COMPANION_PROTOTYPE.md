# M1-06 early companion/navigation integration

A temporary civilian companion controller lives in `game/src/companions/m1_companion.gd`. The companion has a NavigationAgent3D that uses the phase-specific generated NavigationRegion3D surface. In `ordinary` both routes exist; during `disrupted`/`aftermath`, an invalid east-route intention becomes west-route regroup. Navigation failure stops movement instead of teleporting or changing story state.

Controls: `G` (keyboard), controller X, or `WAIT/FOLLOW` on Android touch to toggle wait and follow. The companion's cylinder-like character is **temporary test art**, not the final companion model. A pure policy module and eight planned headless assertions guard route fallback. Position, companion membership, decisions, and wait/follow intentions are **not yet saved**: on checkpoint reload the prototype companion returns to follow mode. These are required for ATS-M1-04/M1-06 acceptance.

Verification required: Godot parser, navigation polygons, indoor doorway test, real Windows input, Android touch, frame time, phase switch with blocked route, and load/reload. A baked NavigationMesh plus real in-game navigation remains future work. No CI triggered.

## Follow-up verification additions

The M0 scene smoke now checks that the navigation region is initialized, the companion can select the ordinary east route, destruction forces the west-route regroup decision, and wait/follow commands work. Ordinary-area leader position can also choose the open east corridor. These assertions are authored but have not run in Godot; source revision alone cannot prove navigation or movement. The production tracker marks ATS-M1-06 **In progress**, not Accepted.
