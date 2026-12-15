# Little Orbit preview

**North star:** Real focus sessions help restore Pip and a damaged ship, then let them travel farther into space. The game should ask for attention before or after a session, never during it. No penalties for missed days or forced breaks. Quiet View, cabin lights, saving goals and feedback are all optional.

## Visual direction

Use the existing workshop reference: cream, weathered robot panels; navy and graphite machinery; brass edges; warm practical work lights; restrained cyan instrument light. New objects and interfaces should read as part of that same detailed pixel-art world. Preserve Pip's existing modular sprites. In animation, check hands against the actual prop, body against the chair or floor, and transitions at normal playback speed. Automated pose tests back up, but don't replace, visual playtests.

## What to protect

- Start a real task quickly. Let the countdown keep working when the player changes views or minimizes.
- Pay each completed session exactly once. Keep player saves local, recoverable and isolated from test runs.
- Make each repair visible and meaningful. Don't turn every study session into a required shopping trip.
- Make builds easy to open. A private Windows x64 preview should run without a Godot install or source patches.

## What to build next

1. Test whether a first-time player can launch, name a task and get the first visible repair unassisted. Fix any friction that shows up.
2. Keep the next meaningful restoration visible after focus. Explain what will change aboard the ship, and let the player choose or defer it.
3. Try an optional quiet break or return-to-focus flow only if it improves day-to-day study use. Never start a second timer without the player.
4. Develop the first short flight milestone from existing repairs. Defer multiplayer and large planet-building systems until the core loop is enjoyable.

## Building a preview

Use the official Godot 4.4.1 editor binary and matching export templates. From a verified commit:

```powershell
python tools/build_preview.py --godot <godot-binary> --templates <template-folder> --out <output-folder>
```

The default build is a single Windows x64 executable; `--platform linux` builds a Linux smoke-test equivalent. The source checkout's normal save stays untouched. Preview updates keep using the separate **Little Orbit Preview** save folder. Record which revision was built and which platform was actually tested before sharing it.

## Chrome edition

Chrome is the primary delivery path. Export with official Godot 4.4.1 and the matching `web_nothreads_release.zip` and `web_nothreads_debug.zip` files next to each other:

```
python tools/build_web.py --godot <godot-binary> --template <web_nothreads_release.zip> --out <empty-directory>
```

This packages the existing Godot game as a static site, using compressed engine bytes and bounded resource chunks rather than changing the art or mechanics. Commit only source to GitHub. Deploy through the separate owner-private site. Do not include accounts, local profiles, browser save data, credentials, or generated preview binaries in source commits.

After Echo Beacon, Passing Stations lists what is ready and what still needs work before docking. Keep the fee and requirements in the existing balance data; do not move station preparation into the focus timer.

Keep the game tab open to study. The tab title shows focus progress; Chrome may defer repainting or audio when it suspends tabs. Closing a tab ends that running instance, and a pending focus timer reopens paused from its last checkpoint. Browser saves are tied to the current profile and site, separate from desktop saves. Re-test a completed session and an immediate reload after installing a repair before each browser release.

The docked screen resolves the saved port name rather than the current sensor contact. The top navigation shows Docked until departure, with the current port in its tooltip. Next QA priority: play from first launch through the cabin-light repair without instructions, then check for any obstacles to starting a second focus session.

The release check now covers a fresh start, a second focus session while a repair is deferred, and installing free cabin lights from the Shop with the focus bar hidden. Next, give the orbital dockyard's repair pricing and controls a longer playtest; keep the optional first-voyage path separate from study.

The dockyard now shows the engine condition a patch buys, with the same price and unlock rules as before. Continue the dockyard playtest with part previews, equip controls and Pip's hoist before expanding the economy.

Category changes return the parts sidebar to the top. Refreshes within one category keep the current browse position.

The robot workshop now distinguishes preview dimensions from equipped dimensions. The Chrome regression covers the hoist and one arm purchase, then a reload. Other part categories and a longer seeded interaction soak are still useful follow-up checks.

The Fit ship control only appears with ship upgrades. The robot angle buttons remain available in every robot category; the rendered playtest covered Back and a switch to Paint. Continue with the remaining part categories and the longer interaction soak.

The dockyard highlights the active robot category. Clicking that category again keeps the preview; switching categories resets it to the equipped design. A longer soak and smaller-window navigation remain separate checks.

The dockyard quotes Pip's capped condition after each service before spending credits, using the same calculation as purchase. Keep service optional and the hoist gate unchanged.

Robot service now shows how many credits each unavailable option is short. An isolated rendered playtest covered the exact oil price unlocking on a focus payout. The wider dockyard soak and native layout targets remain open.
