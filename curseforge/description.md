# Free Bugs — CurseForge

## Fields

- **Project name:** Free Bugs
- **Summary:** A very light error catcher: every Lua error and blocked action, counted, with its stack, one click to copy.
- **Main category:** Development Tools
- **Extra categories:** Miscellaneous
- **Logo:** `images/FreeBugs-logo-400.png`

## Gallery (title — description)

1. `images/fbugs_1.png` — **Free Bugs** — A very light error catcher: every Lua error, recorded once, with its count and its stack.
2. `images/fbugs_2.png` — **Blocked actions too** — When the game refuses an addon's action, you know which addon and which function.
3. `images/fbugs_3.png` — **Nothing is lost** — Errors are kept from one session to the next: first time, last time, count.
4. `images/fbugs_4.png` — **One quiet line** — A short chat line when a new error happens, at most one every ten seconds.

The pictures are drawn outside the game by running the addon's own code, with the game's icons and made-up characters: see `curseforge/shots/README.md`.

---

## Description (paste into the Markdown editor)

# Free Bugs

A very light error catcher for WoW Forever.

- Every **Lua error**, **blocked action** (taint) and **Lua warning**, recorded once with a count, its stack, when it first and last happened and in which session.
- One small window: **this session**, **all**, and the errors the **Free addons caught themselves** (they never reach the game's error window).
- The stack in a box you can **select and copy** for a bug report.
- A short chat line when a new error happens (can be turned off), and the count on the minimap button.
- Nothing else changes: the game (or another catcher) still gets each error.

`/fbugs` opens it, `/fbugs test` makes a test error.

Part of the **Free suite**: works alone, no other addon needed.
