# Audio and cinematics

**Status:** Planned production direction for the shared Windows PC and Android game. No recordings, mixes, cinematics, or device measurements exist yet.

## 1. Emotional and technical direction

Begin with recognizable life: shutters, cups, conversation, a radio, footsteps, and traffic. After the attack, their absence matters as much as the impact. Preserve quiet intervals and civilian reactions. Avoid an uninterrupted barrage or celebratory combat music.

Use in-engine scenes that lead into playable consequences. Most cinematics target 20–60 seconds; the opening attack may reach roughly 90 seconds. These are pacing estimates. Camera shake, flashes, motion blur, and intense impact effects have independent reduced-intensity options. Critical information appears in text and visible environmental cues as well as sound.

## 2. Chapter 1 sequence package

| Sequence | Authored presentation | Gameplay handoff |
| --- | --- | --- |
| Morning phone call | Mira's voice; Ayan's ordinary repair gestures; warm street ambience | Shop conversation completed; movement returns where it stopped |
| First attack | Siren; distant missile trails and impact; power loss; nearby dust and window damage | Ayan safely inside damaged shop; courtyard escape route available |
| Courtyard transition | Short character reaction; neighbors regroup; debris settles | Existing help decision remains optional and readable |
| Shelter arrival | Noise falls away; interrupted call: “I'm on the—” | Chapter 1 completed; shelter checkpoint and notebook context saved |

Storyboard essential actions before detailed animation. Each shot records framing, duration range, dialogue IDs, environment-state change, effects budget, skip result, and control-restoration position. No player death checks, supply depletion, departure clocks, or mandatory button prompts run while control is withheld.

## 3. Skip, pause, and checkpoint contract

A cinematic has a persistent event ID and an explicit final state. Watching to completion and skipping must commit the same story flags, environment state, inventory changes if any, objective, character placement, and checkpoint. Decorative effects are not authoritative story logic.

On skip, stop temporary sounds, camera animation, particles, and scheduled transient events; apply the final state once; display a concise localized recap; then restore the correct input mode. Resume from a safe camera and collision-valid position. Restarting from the checkpoint must not award an item twice or replay the destructive state change.

Pausing freezes sequence time and gameplay timers, suspends corresponding audio, and restores the same moment on resume. Android background/resume follows the agreed pause behavior. If interrupted during the sequence, reload from its previous safe checkpoint or its committed final checkpoint, never a partially applied middle state. Validate skip at the opening, middle, and last beat, plus pause/resume and repeated reload.

## 4. Sound production and bounded playback

Keep editable sessions, clean masters, scripts, and permissions under `assets_source/audio/`; place reviewed playback files under `game/assets/audio/`. Start with short mono WAV effects and evaluated compressed dialogue/music. Godot supports WAV, Ogg Vorbis, and MP3 with different size and playback costs; compare imports on the chosen Android hardware before fixing encoding settings. [A1]

Proposed buses are Master, Dialogue, Effects, Ambience, Music, and UI. Expose useful volume controls; gently reduce competing sound during important dialogue. Confirm routing after renaming buses: Godot players identify their destination by bus name. Monitor the master mix to avoid clipping. [A2]

Initial unmeasured ceilings are **16 simultaneous sound voices on Android and 32 on PC**, with up to **two foreground dialogue voices**, **four ambient layers**, and **two overlapping impact events** inside those totals. Reserve capacity for critical dialogue/UI. Cull or replace distant low-priority sounds first. Effects have maximum duration, repeat interval, distance range, and per-event concurrency limits. Check looping tails, scene exit, skip, and checkpoint reload for orphaned audio.

No ultra-loud jump is required for spectacle. Provide a reduced dynamic-range mix and an option to reduce the brief muffled/ringing treatment. Important warnings remain clear on a phone speaker, headphones, or with audio muted and captions enabled.

## 5. Dialogue, captions, and provenance

Use stable dialogue keys, speaker labels, subtitle timing, contextual translator notes, and separate localized text from recorded filenames. Include captions for meaningful non-speech events such as a siren or distant collapse. Allow scalable subtitles and opaque backgrounds; do not encode meaning only in color. Check longer translated text and touch-safe placement. Language availability is a release decision, not a claim of completed translation.

Track every recording, music cue, sound library contribution, font, and cinematic visual in [ASSET_REGISTER.csv](ASSET_REGISTER.csv). Original planned work still needs a named creator and documented rights before release. Third-party additions require their source URL, author, license version, attribution, permitted modifications/distribution, and retained permission evidence. Record voice performer permission and any restrictions. Do not use real-war recordings as placeholder ambience.

## 6. Review gate

Approve the sequence only after both platform builds demonstrate equivalent final state, readable captions, clean input restoration, bounded effects, no clipped mix, no double-triggered event, correct pause/background handling, and measured peak memory/frame time during the busiest shot. First verify a graybox sequence; expensive final animation follows that proof.

## Primary references

Checked 8 December 2026; import settings remain subject to the pinned Godot version.

- [A1 — Godot: Importing audio samples](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_audio_samples.html).
- [A2 — Godot: Audio buses](https://docs.godotengine.org/en/stable/tutorials/audio/audio_buses.html).
