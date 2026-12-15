# Little Orbit QA report

**Preview source:** `fb1835f` (includes bridge animation `811b73e` and dockyard layout `6b1ef0e`).
**Engine:** Godot 4.4.1 stable. The Windows x64 export uses the matching official release template and an embedded resource pack.
**Scope:** A rendered Linux cloud session and isolated saves; no Windows host or physical controller verification.

| ID | Steps to reproduce | Expected | Actual | Severity | Status |
| --- | --- | --- | --- | --- | --- |
| BR-01 | Open Bridge → Work on navigation; watch multiple taps, then switch to Watch the stars | Hands follow the visible controls, arms stay attached, elbows stay tucked, body sits in the chair, and resting hands release the keys | Reproduced the original floating-looking hands in the rendered baseline; reviewed the changed bridge in motion. New pose checks sampled 32 animation frames each for stock, Explorer, and Loader builds. The existing cream/brass sprites and bridge art remain in use. | Major | Fixed |
| BR-02 | Open Bridge → Run diagnostics | Pip should visually read as checking the equipment | Rendered and inspected the separate standing pose. It does not yet use the same prop-contact rig as typing. | Polish | Follow-up |
| UI-01 | Open Robot at 1280×720, 1600×900, 1920×1080 | Optics is one line, repair controls and sidebar fit, bottom view/upgrade controls are reachable | Captured real rendered frames at all three window sizes. Optics stayed on one line, the duplicate category label was removed, there was no horizontal sidebar overflow, and the bottom button row fit. The parts list remains vertically scrollable. | Major | Fixed |
| UI-02 | Read the build dimensions in the Robot sidebar | Height and width fit on one readable line | No clipped text, but the longer dimensions line still wraps under this font at all three sizes. | Polish | Follow-up |
| PKG-01 | Launch the standalone preview without the source project open | Boot without an editor; preview saves remain separate | Ran the exported Linux executable to the menu, completed naming setup, switched to the bridge during an uninterrupted one-minute session, verified exactly one payout, and restored the cabin lights without spending credits. The preview used its own save directory. The embedded Windows resource pack also booted headlessly using the Linux engine. | Major | Passed on cloud; Windows launch pending |
| SOAK-01 | Run a seeded 10-minute interaction loop, sampling node counts | No script/runtime failures or unbounded node growth | Not run in this pass. | Minor | Pending |

The headless import/parse check and **634 assertions across 24 suites** passed on the preview source. The virtual display printed its VSync driver warning. No claim is made about native Windows graphics, SmartScreen, controller hardware, or fullscreen behavior. Condition, part purchases, upgrade installation, the hoist, and save handling have existing automated coverage; this was not a full manual play-through of every dockyard button.

## Reproduce the render checks

Run with an actual window under Godot 4.4.1 (not headless), using an isolated application-data profile:

```
godot --path . --windowed --resolution 1280x720 --script res://tools/visual_qa.gd
```

The script switches between the three desktop window sizes and saves rendered dockyard and bridge frames under `work/capture`. The display must be large enough to support 1920×1080. Run `tests/run_checks.py` for the separate import and automated checks.

## Chrome edition

| ID | Steps to reproduce | Expected | Actual | Severity | Status |
| --- | --- | --- | --- | --- | --- |
| WEB-01 | Open the exported game in Chrome; complete naming, enter a task and run one minute of focus; enter Quiet View | The same game opens without an install, the tab title counts down, and the session pays out once | Rendered the existing game. Verified the changing title, the active timer in Quiet View and one payout of two credits. | Major | Passed |
| WEB-02 | Complete a first session; restore cabin lights and immediately reload | Lights and balance survive reload | Reproduced the asynchronous browser-file save losing the repair. Verified the replacement browser journal retained the repair and two-credit balance after an immediate reload. | Major | Fixed |
| WEB-03 | Open the game in a second Chrome tab at the same address | A second tab must not write the same save | The second tab displayed the already-open message while the first game remained active. | Major | Passed |
| WEB-04 | Leave a running game tab hidden through Chrome's background throttling and Memory Saver conditions | On waking, reconcile elapsed time without granting a second reward; explain when browser notifications can be delayed | Timer and tab title were checked with another tab open in the cloud browser. Full Chrome sleep/discard and long-duration throttling were not reproduced. | Minor | Follow-up |

## First Voyage

| ID | Steps to reproduce | Expected | Actual | Severity | Status |
| --- | --- | --- | --- | --- | --- |
| VOY-01 | Start a focus session from the Ship overview, earn 50 credits through normal completion or several sessions, then restore the engine | The first goal is visible, points to focus, and makes a meaningful repair affordable without changing the economy | The new automated playthrough advanced the real focus clock to the end of a 25-minute session and verified one 50-credit payout and one repair charge. Chrome used a separate post-study test save; the free cabin lights did not charge credits. | Major | Passed |
| VOY-02 | Take the first flight, wait for the signal, log Echo Beacon, then immediately reload | The engine visibly propels the ship, Pip detects a named signal, and logging it survives reload | Clicked through those controls in the compiled Chrome export. Saw thrust and the beacon, then confirmed the logged beacon and repaired ship after immediate reload. No extra credits were granted. | Major | Passed |
| VOY-03 | After Echo Beacon, open passing stations | The voyage points toward an existing exploration screen | Verified the next action opens Passing Stations. Finding a station in range, reaching the required ship level, and fitting a docking sensor remain separate progression requirements. The docking preparation checklist is a follow-up. | Minor | Follow-up |

The voyage uses existing ship and robot art and preserves the cost of studious progression. Existing saved ships can take the first flight without repeating any earned upgrade.

## Pip’s cutaway body motion

| ID | Steps to reproduce | Expected | Actual | Status |
| --- | --- | --- | --- | --- |
| ANIM-01 | From Ship → Overview, zoom in on the damaged engine and let Pip walk across the deck; start focus to send Pip back toward the cradle | Pip’s footfalls match travel, the torso shifts weight, and Pip settles without flicking back to a front-facing pose | In Chrome's isolated damaged-ship save, inspected rendered frames walking in both directions and the settled maintenance stance in the room shown in the report. No game-origin browser console errors. | Fixed |
| ANIM-02 | Walk right and left across the cutaway; pause at the engine; repeat at different window sizes | A stance shoe remains planted during the steady part of each walk; feet stay on the deck while the torso leans into maintenance | Ten new checks passed, including measured sole contact/slip, weight transfer and settling. Captured 67 rendered frames across 1280×720, 1600×900 and 1920×1080. | Passed |

The Godot 4.4.1 import and all 26 suites passed across the full run and the final targeted rerun of the timing-sensitive room-follow check (663 assertions). Chrome was tested with a separate save and the exact exported assets packaged for publication. No check on the owner's signed-in Chrome profile or physical hardware. The bridge and the separate full-screen Engine Bay were not redesigned in this fix.

## Docking readiness

| ID | Scenario | Result |
| --- | --- | --- |
| DOCK-01 | Follow Echo Beacon into Passing Stations before contact | Chrome rendered all five checks and a disabled docking request. Station artwork stays inside its panel instead of crossing behind the controls. All checks and Return to ship fit above the focus bar in the 1363×936 Chrome viewport. |
| DOCK-02 | Enter range with missing requirements, then meet each threshold | The automated voyage test verified that contact updates the page; level and sensor clear independently of hull; and the request enables only after all requirements pass. A successful request charged one fee and the docked state persisted on reload. |
| DOCK-03 | Inspect the label after docking | Follow-up: the arrival screen still shows the saved station identifier instead of its display name. |

Godot 4.4.1 import, launch smoke, and all 26 automated suites passed (670 assertions). Native Linux rendering could not start because the virtual display could not open its X11 socket. The rendered check was in cloud Chrome, not the three native window sizes, the owner's Windows machine, or a physical controller.

The final Chrome build opened the interrupted test session paused, resumed it, and awarded exactly two credits (50 → 52). The checklist reflected the new balance. Restoring cabin lights and immediately reloading preserved both the repair and the 52-credit balance. No game-origin console errors were observed. The private site release uses the same compiled files as the checked preview.

### Named port arrival

| ID | Scenario | Result |
| --- | --- | --- |
| DOCK-03 | Dock at Wayfarer Exchange; reload and reopen Passing Stations | The arrival shows the station name, not its saved identifier. One docking fee reduced the test balance from 350 to 0. The port and fee persisted; no second fee was charged. |
| DOCK-04 | Resolve stored station and planetary port names | Reproduced four failing assertions before the fix. The new checks cover a different live contact after reload, Amethyst Moon, an unfamiliar saved port, and departure. |
| WEB-05 | Focus while docked; reload while running; resume, use Quiet View, finish, restore cabin lights and immediately reload | A live one-minute session resumed from the paused checkpoint, awarded two credits once (0 to 2), and kept the status, balance, and lights after reload. |

Source: `5628d64`. Godot 4.4.1 import and 26 headless suites passed (676 assertions). Visually checked in a rendered 1363 × 936 cloud Chrome viewport, not on Windows, native desktop window sizes, or a physical controller. The station navigation button still advertises the live contact fee while already docked; keep this separate from the arrival identity fix.

### Docked navigation

| ID | Scenario | Result |
| --- | --- | --- |
| DOCK-05 | Approach Wayfarer Exchange, dock, hover the top navigation, reload, and undock | The fee quote becomes **Docked**; the hover tooltip names the current port. One 350-credit charge survived reload. Undocking restored the live contact quote. |
| WEB-06 | Resume a one-minute focus checkpoint, dock while it is running, then restore lights and immediately reload | The countdown continued through docking. Saw one payment (0 → 2 credits, +1 XP). The balance, port, and free cabin-light repair persisted on reload. |

Source: `715779b`. Two assertions reproduced the missing docked navigation before the fix. Godot 4.4.1 import and 26 suites passed (679 assertions). Visually checked the compiled build at 1363 × 936 in cloud Chrome with a synthetic save. Native Xvfb could not open its local socket; native layout sizes, Windows, and controller hardware were not verified.

### Starter repair with the focus bar hidden

| ID | Scenario | Result |
| --- | --- | --- |
| WEB-07 | Begin from a blank test save, name a task, finish a minute of focus in the Shop | The previous build paid once but only pointed back to the hidden focus bar. Two automated assertions reproduced the missing action. |
| WEB-08 | Open the fixed build with that earned repair pending, finish another minute in the Shop, then install the lights and immediately reload | No repair button during focus; afterward the Shop offered **Restore cabin lights (free)**. Saw exactly one payout (2 → 4 credits, 1 → 2 XP). The button returned to the ship, and both the four-credit balance and lit cabin survived reload. |

Source: `f37951c`. Godot 4.4.1 isolated launch, import and all 26 headless suites passed (684 assertions). Visually checked the exact compiled export in rendered cloud Chrome at 1363 × 936. Neither Windows nor a physical controller nor the three specified native window sizes were tested. The browser run used a synthetic save on the local preview origin, not the owner's live save.

### Engine patch quote

| ID | Scenario | Result |
| --- | --- | --- |
| SHOP-01 | Open Shop at 90% engine condition, patch, then reload immediately | Previous Chrome build advertised +25% despite the 100% cap. The fixed build quoted 100% for 10 credits. Clicking deducted 10, disabled the completed patch, and left the overhaul distinct. The 100% condition and balance survived reload. |
| WEB-09 | Resume a one-minute focus checkpoint, then browse the Shop until the timer completes | Exactly one payout (50 → 52 credits, 0 → 1 XP). The paid engine patch took the balance to 42, and the resulting balance and XP persisted after reload. The free cabin-light action remained available. |

Source: `29b0914`. Godot 4.4.1 import, isolated launch smoke and 26 headless suites passed (687 assertions). Rendered the exact compiled build in cloud Chrome at 1363 × 936 with an isolated synthetic checkpoint. The separate Engine Bay label shares the tested quote helper; its panel was not manually checked. Native viewport sizes, Windows hardware and a physical controller were not verified.

### Dockyard parts navigation

| ID | Scenario | Result |
| --- | --- | --- |
| SHOP-02 | Scroll the Engine list, open Robot upgrades, select Arms, scroll again, then return to Ship upgrades | Previous Chrome build carried scroll position into the new category and hid the robot tabs. The fixed build exposed each new category's controls. Ordinary refresh preserves position while browsing the same list. |
| WEB-10 | Resume a one-minute focus checkpoint, switch upgrade categories, install free cabin lights, then reload | Exactly one payout (50 → 52 credits and 0 → 1 XP). The lights remained online and the balance and XP remained unchanged after reload. |

Source: `cfad593`. Godot 4.4.1 import and isolated launch smoke passed, as did all 26 headless suites (691 assertions). Reproduced and visually checked the fixed flow in cloud Chrome at 1363 × 936 with an isolated save. Native layout sizes, Windows hardware, and a physical controller were not verified.

### Robot upgrade dimensions

| ID | Scenario | Result |
| --- | --- | --- |
| SHOP-03 | Open Robot → Arms, raise the hoist, and preview Heavy salvage arms | Previous Chrome build showed the part name but removed dimensions. The corrected build showed 1.00× stock height and 1.29× stock width immediately, without charging for the preview. |
| SHOP-04 | Install the arms while racked, lower Pip, restore free cabin lights, and reload | One 45-credit charge. The label changed from preview to equipped; the installed arms, 257 credits, 101 XP, and lit cabin survived reload. |
| WEB-11 | Resume a paused one-minute checkpoint and use the hoist while focus runs | Saw one focus payout (300 to 302 credits; 100 to 101 XP), before the upgrade charge. |

Source: `59e7c3b`. Godot 4.4.1 import, isolated launch smoke, and 26 headless suites passed (693 assertions). Verified the compiled build in cloud Chrome at 1363 × 936 with a synthetic save. Native window sizes, Windows, storage eviction, and physical controller hardware were not checked.

### Ship framing in the dockyard

| ID | Scenario | Result |
| --- | --- | --- |
| SHOP-05 | In the Shop, zoom in on the ship, reset its framing, then switch to Robot upgrades and rotate to Back | In the previous build, Fit view remained visible under Pip but acted on the hidden ship. The fixed build shows **Fit ship** only in ship categories. It resets the ship framing; Back still turns Pip, including after switching to Paint. |
| WEB-12 | Resume a one-minute focus checkpoint; browse Ship and Robot; restore free cabin lights and reload | One payout (300 → 302 credits, 100 → 101 XP). Both balances and the lit cabin survived reload. |

Source: `1052d06`. Reproduced two failures in the robot service suite before the fix. Godot 4.4.1 import, isolated launch smoke, and all 26 headless suites passed (696 assertions). Visually checked the exact compiled web build in cloud Chrome at 1363 × 936, with a synthetic save. Windows, native target resolutions, physical controller input and storage eviction were not checked.

### Selected robot tabs

| ID | Scenario | Result |
| --- | --- | --- |
| SHOP-06 | Open Robot → Arms, preview Heavy salvage arms, click Arms again, then switch to Paint | Arms stayed highlighted and the heavy arms and candidate dimensions remained visible without spending. Paint became the only selected tab and restored the equipped design. The three automated checks failed before the fix. |
| WEB-13 | Resume the isolated one-minute focus checkpoint, browse the robot, restore the free lights and reload | Exactly one payout (300 → 302 credits, 100 → 101 XP). The lit cabin, credits and XP survived reload. No game-origin console errors. |

Source: `d65bfba`. Godot 4.4.1 import, isolated launch smoke and all 26 headless suites passed (699 assertions). Visually checked the compiled Web export in cloud Chrome at 1363 × 936. Native layout sizes, Windows hardware, and physical controller input were not tested.

### Quote Pip's service result before purchase

| ID | Scenario | Result |
| --- | --- | --- |
| SHOP-07 | Open Robot at 90% condition and hoist Pip | Previously the buttons showed only prices. Both now quote 100%, so the 8-credit oil service is visibly cheaper than the 30-credit frame repair for the same result. The 60% test checks that the options differ when they should. |
| WEB-14 | Resume a checkpoint, oil joints in the dockyard, restore cabin lights and reload | One completed focus payout (50 to 52 credits, 0 to 1 XP). Oil charged exactly 8 credits and reached 100%; both paid service buttons then disabled. The 44-credit balance, 1 XP, 100% condition and cabin lights persisted after reload. |

Source: a12da46. Godot 4.4.1 import and isolated launch passed; all 26 headless suites passed (703 assertions). Verified the actual compiled export in rendered cloud Chrome at 1363 × 936 using a synthetic save with 14 seconds remaining in a one-minute focus session. Native layout sizes, Windows and physical controller were not verified.

### Robot care affordability

| ID | Scenario | Result |
| --- | --- | --- |
| SHOP-08 | Hoist Pip at 90% condition with six credits | The prior rendered build accepted the oil button click and then refused the purchase. The corrected build marks both buttons unavailable and shows shortfalls of 2 and 24 credits. |
| WEB-15 | Resume a one-minute focus checkpoint with 14 seconds left, then visit robot service | A single payout increased credits from 6 to 8 and XP from 0 to 1 without leaving the dockyard. Oil enabled and frame repair stayed unavailable, 22 credits short. Oil charged exactly 8 and brought Pip to 100%. After installing free cabin lights and reloading, the 0-credit balance, 1 XP, 100% robot condition, and cabin lights persisted. |

Source: `15d8c31`. Godot 4.4.1 import and headless launch smoke passed, along with all 26 suites (705 assertions). Verified actual compiled Web output in rendered cloud Chrome at 1363 × 936 using a synthetic save, with no game-origin console errors observed. Native layout targets, Windows hardware and a physical controller were not verified.
