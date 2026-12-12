# ATS-M1-06 — Companion assistance and regroup continuation

The temporary civilian now supports **Follow / Wait / Help** orders. Keyboard G cycles through orders, H directly requests help; controller X and the Android Companion button cycle through modes. Help directs the civilian to a safe support position beside the radio, without repairing it or changing story state. After the player repairs the radio, the companion returns to Follow. Destruction while helping revokes Help and switches to Regroup, preserving a safe west route. Mode is validated and checkpointed using the existing state envelope.

Navigation monitors movement and, after a stalled interval, switches to the authored west shelter fallback rather than teleporting through blocked geometry. This is route intent, not proof of successful NavigationAgent3D routing. Companion artwork, route connectivity, physics movement and narrow Android touch behavior require a physical Godot playtest. The later campaign will need proper task interaction and help animations, not a passive support waypoint.

Run `test_m1_companion_policy.gd`, `test_m1_group_save.gd`, `test_m1_route_graph.gd`, and scene `--smoke-test`. No engine tests executed in this environment. All changes are confined to the development branch.
