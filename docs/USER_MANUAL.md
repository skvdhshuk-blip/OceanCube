# Ocean Cube - Player Manual

Ocean Cube is a small ocean that lives on your desktop: a glass cube of water you can turn with the mouse.
A fishing boat floats on top and fishes for you while you work. Underneath, a coral reef slides past when the
boat sails somewhere. It is a relaxed idle game: look at it, rotate it, send the boat somewhere new, check what it caught.

> This manual describes the game as it is today (an early version). Things that are not in the game yet are listed in
> [section 10](#10-what-is-not-in-the-game-yet).

---

## 1. Starting the game

- Double click **`Run_OceanCube.bat`**. The cube appears in the bottom-right corner of your main monitor.
- If nothing appears, run `Run_OceanCube.bat console` from a terminal: it shows the error messages.
- `Run_OceanCube.bat reset` deletes your saved settings (position, hold, boat position...) and starts fresh.
- The first start of a fresh copy imports the project once, which takes a moment.

The window is **transparent**: only the cube is visible and clickable. Everywhere else your normal desktop
and windows work as usual, the clicks go through to them.

---

## 2. Controls at a glance

| What you want | What you do |
|---|---|
| Turn the cube | Hold the **left mouse button** on the cube and drag (let go while moving to make it keep spinning) |
| Open the Boat panel | **Double click** the cube (or right click > *Boat Status*) |
| Select a fish | **Left click** a fish (it glows; click empty water to deselect) |
| Move the cube on the desktop | Hold the **middle mouse button** and drag |
| Make the cube bigger / smaller | **Mouse wheel** over the cube (250 - 1024 px) |
| Zoom the camera in / out | **Ctrl + mouse wheel** |
| Menu | **Right click** |
| Debug overlay (FPS, fish info) | **F3** |
| Shader debug views (for developers) | **F4** |

The cube keeps its position, size, zoom and rotation the next time you start it.

---

## 3. The right-click menu

| Entry | What it does |
|---|---|
| Boat Status | Opens the Boat panel (same as a double click) |
| Reset Rotation | Turns the cube back to the default view |
| Always on Top | Keeps the cube above your other windows (on by default) |
| Low Power Mode | Lowers the frame rate to 15 FPS to save battery and CPU |
| Debug Overlay | Shows FPS, window info and the click region (F3) |
| Wireframe | Shows the 3D meshes as lines (for developers) |
| Quit | Saves and closes the game |

A double click does **not** reset the rotation any more; use the menu entry for that.

---

## 4. The Boat panel

Double click the cube to open it. It opens as its **own small window next to the cube** (on the left, or on the right if
there is no room) and is not part of the cube.

**What it shows**

| Area | Content |
|---|---|
| Left: *Boat Properties* | Name, type, durability, **speed in knots (live)**, storage capacity, fuel, fishing gear |
| Middle | A 3D picture of your boat (drag to turn it, mouse wheel to zoom, double click to reset the view) and the **fishing status** ("waiting for a bite", "fish is biting"...) plus how long ago the last catch was |
| Right top: *Location* | A small live **sea chart** of the reef around the boat (see section 6) |
| Right bottom: *Catch Information* | **Fish held** (weight against capacity), **fish count** (hover for the number per species) and your **rarest catch** |

Level, durability, fuel, gear and area names are display values for now; they do not change yet.

**The window bar and the corner**

- **Drag the bar** at the top to move the panel anywhere on your desktop. It is an **independent widget**: it stays where you
  put it, even when you move the cube, and it remembers its place the next time you start the game.
- **Double click the bar** puts it back next to the cube (at its normal size).
- **Drag the grip** in the bottom corner (the one away from the cube) to make the panel bigger or smaller. The layout keeps its proportions.
- **X** (top right) closes it. Double clicking the cube again also closes it.

---

## 5. Fishing

You do not have to do anything. The boat fishes by itself, **both while it sails and while it is anchored**.

1. A hook hangs in the water under the rod.
2. After a random wait (about 6 - 20 seconds) the **nearest fish** swims to the hook.
3. The fish bites and is reeled in to the boat. The hook then goes back into the water.
4. The catch goes to the **hold** (counted per species and by weight) and to the **deck**, where the last 8 fish lie in a pile.
5. A caught fish is replaced after a while by another one that **swims in from the edge** of the ocean.

The fish you catch are real fish that were swimming in the cube, so the number of fish in the water is only
temporarily lower. There are three kinds today: tropical fish (a school), reef fish (swim around alone) and striped
fish (like to visit rocks and coral; they count as a rarer catch).

**Selecting fish:** left click a fish to see its name and state in the debug overlay (F3) and a glow in the water.

**Saving:** your hold is saved automatically. Close the game and open it again: the fish are still on board.
There is no limit yet on how many fish the hold takes, and nothing to sell yet.

---

## 6. Sailing and the sea chart

The boat always stays in the **middle of the cube**. When it sails, the **sea floor, rocks, coral and kelp slide past
underneath** and the fish are carried along with the water. When the boat stops, the world stops with it.

The world is endless and always the same (it is generated from a fixed seed): the reef repeats every 32 units, a unit is
a quarter of the cube's width.

### Choosing where to go

1. Open the Boat panel and **double click the small chart** in the *Location* card.
2. The big **Sea Chart** opens as a second window next to the boat panel.
3. **Left click** the place you want to go to. A flag marks the destination, a dashed line shows the route, and a tag tells you the distance and the estimated time.
4. The boat steers around exposed reefs and shallow rock. Small yellow dots show turns. Clicking land places the flag in nearby safe water.
5. The boat slows down near the flag and drops anchor. Click a new destination at any time to replace the route.

### On the chart

| Item | Meaning |
|---|---|
| Arrow with a pulsing ring | Your boat, pointing the way it sails. The chart is centered on the boat and **north is up** |
| Color of the sea | Dark blue = deep, turquoise = shallower, pale aqua = shallowest, brown = land |
| Gray dots | Rocks |
| Red and pink dots | Red and pink coral |
| Yellow flag and dashed line | Your destination and route |
| Faint grid | One square is the width of the cube |

(Kelp and the fish are not drawn on the chart.)

### Chart controls

| Action | Input |
|---|---|
| Sail to a point | **Left click** on the chart |
| Stop the boat (it brakes and anchors) | **Right click** on the chart or press **Drop anchor** |
| Zoom the chart | **Mouse wheel** |
| Move / resize / close | Same bar, grip and X as the Boat panel (the chart also remembers its place) |

The bottom line of the chart says **SAILING**, **ANCHORING** or **AT ANCHOR**, how far it still is, and the speed in knots.
Closing the Boat panel closes the chart too.

The boat's position is saved, so after a restart it is still where you left it (and a trip that was under way continues).

---

## 7. Where things are stored

| What | Where |
|---|---|
| Settings, window place, hold, boat position, widget places | `%APPDATA%\Godot\app_userdata\Ocean Cube\settings.cfg` |
| Log files (for bug reports) | `%APPDATA%\Godot\app_userdata\Ocean Cube\logs\godot.log` |

To start completely fresh, close the game and delete `settings.cfg` (or start with `Run_OceanCube.bat reset`).

---

## 8. Performance and battery

| Mode | Frame rate | When |
|---|---|---|
| Interactive | 60 FPS | while you drag, scroll or zoom, and for 5 s afterwards |
| Ambient | 30 FPS | normal idle |
| Low power | 15 FPS | when you switch it on in the menu |
| Minimized | 5 FPS, nothing is drawn | window minimized |

The big window sizes and the Sea Chart cost the most. If your fan spins up, use *Low Power Mode* or make the cube smaller with the mouse wheel.

---

## 9. Troubleshooting

| Problem | What to try |
|---|---|
| The cube does not appear | Start with `Run_OceanCube.bat console` and read the messages. Check that Godot is found (set `GODOT_DIR` if you moved it) |
| The cube is off-screen after changing monitors | `Run_OceanCube.bat reset` |
| I cannot click through the window | Only the area outside the cube is click-through. Press F3 to see the clickable region |
| The cube is behind other windows | Right click > *Always on Top* |
| A panel window disappeared | Double click the cube to open the Boat panel again; double click its bar to bring it back next to the cube |
| Everything feels slow | Right click > *Low Power Mode*, or make the cube smaller |
| The boat does not move | It only sails after you pick a destination on the Sea Chart (at the start it is at anchor) |

The **Esc** key does not close the panels (they are windows that never take the keyboard focus, so that they cannot steal
it from your work). Use the X button or double click the cube.

---

## 10. What is not in the game yet

- Selling fish, money, upgrades (the numbers in the Boat panel such as level and fuel are for show).
- A limit for the hold, fuel use, weather.
- Land, harbours or other places to find on the chart; only the reef biome exists.
- Sound.
- A real boat model (the boat is built from simple shapes for now).
- Playing while the game is closed (no offline progress).

---

## 11. Credits

Built with Godot 4. Fonts: Barlow Condensed and Roboto Condensed (SIL Open Font License), icons from Lucide.
Details are in `assets/ui/boat/README.md`.
