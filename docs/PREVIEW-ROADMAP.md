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
