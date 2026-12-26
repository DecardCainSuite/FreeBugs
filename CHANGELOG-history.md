# Free Bugs — changelog

Newest first. Each release's notes come from `CHANGELOG.md` at the time it was published.

## Free Bugs 0.2.1

- **Narrower inside Free Hub**: the list and the error text share the width of the window. The second Close button is gone there.

## Free Bugs 0.2.0

- **Chat notice in combat**: the chat line for a new error is held during a fight and shown when it ends.

## Free Bugs 0.1.1

- **Windows in combat**: the error list closes when a fight starts and opens again when it ends.
- **Free Hub**: the error list opens inside the hub window (its Bugs entry showed only the product page), and the minimap button is hidden when the hub keeps a single button.

## Free Bugs 0.1.0

- First version: a very light error catcher. Every Lua error, blocked action (taint) and Lua warning is recorded once with a count, its stack, the first and last time and the session; nothing else changes (the game's own handler still gets the error).
- One window (`/fbugs` or the minimap button): this session, all, and the errors the Free addons caught themselves; the stack in a box you can select and copy for Discord.
- A short chat line for a new error (at most one every 10 seconds), can be turned off.
