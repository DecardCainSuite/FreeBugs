# Free Bugs — changelog

Newest first. Each release's notes come from `CHANGELOG.md` at the time it was published.

## Free Bugs 0.3.1

- **New icon**: the whole Free suite has new icons, one object per addon in the same colours, easier to tell apart in the AddOns list and in Free Hub.

## Free Bugs 0.3.0

- **Works beside BugJar**: BugJar keeps the game's Lua errors for itself, so Free Bugs received none of them, only blocked actions and warnings. It now gets them from BugJar, including those of the session that came before it loaded. Beside another catcher that shares nothing, the window says so.
- **The window opens again**: one error written differently by a Free addon stopped the list halfway. Inside Free Hub, the window was then drawn over the product page.
- **Errors the Free addons caught**: all their journals are read (Free Auction, Free Bars, Free BiS, Free Guild, Free Rank and Free Unit Frames were empty or missing their text), and the same error is listed once with its count.
- **More blocked actions**: those of macros, and the ones the game only reports with "Interface action failed because of an AddOn".
- **Secret values**: an error whose text the game hides is recorded instead of being lost.
- **The right addon**: an error raised in the game's own files is listed under the addon that caused it.
- An empty session says how many errors the other two lists hold. During a flood of errors the list repaints at most five times a second.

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
