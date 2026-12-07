# Project charter

**Project:** After the Sirens  
**Revision:** Pre-production 1.1, 8 December 2026  
**Status:** Production direction; implementation and performance unverified.

## 1. Owner requirements and current scope

The owner requested an ordinary civilian protagonist, an invaded fictional homeland, visible attacks and city destruction, automatic story scenes, a difficult survival journey, and escape into another country. The owner has Blender and Godot available and explicitly selected **Windows PC and Android together**.

The original [game design](After_the_Sirens_Game_Design.md) is preserved byte-for-byte as the creative reference. This charter records subsequent production choices. It supersedes that document only where platform priority and opening pacing are explicitly refined below. It does not convert proposed mechanics into completed features.

The game is a single-player offline campaign. The first full-game scope is eight authored chapters with local route choices, a small recurring cast, and three principal epilogue scenes with compatible consequence overlays. The estimated eight-to-ten-hour campaign is a design target to revise using playtests.

The initial playable deliverable is Chapter 1 in a connected neighborhood. A seamless country, multiplayer, server accounts, live-service economy, and unlimited dynamic building destruction are outside this production baseline. Additions require an explicit scope decision and measured impact on both platforms.

## 2. Simultaneous platform contract

| Area | Windows PC | Android | Shared requirement |
| --- | --- | --- | --- |
| Inputs | Keyboard/mouse and gamepad | Touch and supported gamepads | Named gameplay actions and equivalent interaction results |
| Layout | Resizable presentation and PC navigation | Landscape layout, safe areas, scalable touch UI | Same mission information, readability, and accessibility controls |
| Graphics | Initial 1080p/60 fps target | Initial roughly 720p internal/30 fps target | Provisional targets until reference hardware is measured |
| Story and simulation | Full supported chapter content | Same supported chapter content | Identical meaningful routes, choices, and companions |
| Persistence | Local saves and controlled desktop interruption | Local saves, focus loss, suspension, and process interruption | Versioned state and consistent recovery behavior |
| Release proof | Native exported Windows build | Exported APK installed on physical Android devices | Editor or headless success alone does not close a gate |

The first Android reference set must include the intended minimum device and a second GPU family. Windows needs a named minimum-reference PC and a better-performing comparison machine. Record actual model, OS, GPU, RAM, resolution, driver or firmware, and thermal conditions. No device minimum or store compatibility promise is established by this document.

Provisional renderer choice: Godot Mobile on both platforms. The official renderer guide describes Mobile as suitable for mobile and desktop; renderer support and actual performance still depend on hardware. Optional Windows Forward+ enhancement is a later experiment after the shared baseline passes, not a dependency for gameplay. A Compatibility variant is a separate measured decision if the selected Android floor requires it. [Source: Godot renderer overview](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html).

## 3. What realistic means for this game

Realism is a consistent set of observable rules: believable body proportions, grounded movement, physically coherent scale, materials with appropriate wear, understandable human reactions, and stable consequences. Visual fidelity should serve recognition and readability.

Ayan remains a repair worker. Fatigue, limited carrying capacity, practical skills, and social cooperation define his abilities. Large attacks are authored events with readable hazards and a safe transition back to control. Destruction changes routes, collisions, navigation, and civilian locations together.

The civilian route is the main experience. Armed activity affects access and urgency; progression does not depend on accumulating military weapons or increasing enemy health. Companions contribute to survival and recover safely from navigation faults.

Every district needs ordinary-life details, quiet interactions, and identifiable landmarks as well as danger. High texture resolution cannot substitute for convincing scale, movement, lighting, sound, and a readable objective.

## 4. Refined Chapter 1 pacing

The original first-twelve-minute table is a compressed storyboard, not the final duration sheet. For production, move shelter arrival and the closing phone call to the end of the complete chapter:

| Target time | Production beat |
| --- | --- |
| 0–5 minutes | Ordinary morning, shop, familiar repair, breakfast, Mira call |
| 5–6 minutes | First attack cinematic and safe handoff |
| 6–12 minutes | Initial escape route and neighbor decision |
| 12–22 minutes | Second traversal leg, changed street, alternative route and companion interaction |
| 22–30 minutes | Shelter arrival, intake dialogue, recovery, closing interrupted call |
| Up to 35 minutes | Exploration and optional conversation within the same journey |

These are playtest hypotheses. They do not create a hidden twelve-minute deadline, mandatory waiting, or extra scavenging solely to extend runtime. The critical path must remain clear and the optional branch must have a visible consequence.

## 5. Narrative and systemic constraints

- Mira's bus destination is confirmed in Chapter 2; her arrival is confirmed in Halden and reunion occurs in Chapter 4.
- The two Chapter 3 transport routes converge in Halden. Toma's onward availability does not assume the player used his first bus.
- Toma's daughter lives in Sorel; his own journey receives a payoff.
- Reports store observed/sent time separately from received time. Unknown evidence age is displayed honestly.
- Only accepted commitments create promise consequences.
- Essential paths have understandable recovery arrangements, with persistent time, condition, or opportunity costs.
- Significant world-state changes and story choices must survive save/load exactly once.
- Watching, skipping, replaying, or reloading an attack scene must reach a consistent valid world state.
- The ending model keeps Mira's education destination separate from Ayan's housing/community arrangement.

## 6. Decisions still requiring evidence

M0 must lock the exact Godot build, matching export templates, Blender build, asset exporter, Android build tools, and named hardware. Tool candidates are documented in [Tools and plugins](TOOLS_AND_CHATGPT_PLUGINS.md). Installation and compatibility checks have not been performed.

The release language set, final voice approach, target audience classification, commercial model, distribution channels, final download size, and licensing of original project work remain owner decisions. English is the current writing language; localization-ready text IDs and representative Hindi glyph tests can inform a later language decision without promising a complete translation.

No delivery date is promised before the first technical and art prototypes establish production throughput. The [production plan](PRODUCTION_PLAN.md) defines evidence needed to advance.
