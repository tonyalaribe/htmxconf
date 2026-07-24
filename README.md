# cssquiz — a zero-JS Kahoot clone

Conference demo: the latest CSS (2026) + htmx 4 SSE replace what used to
need piles of JavaScript. **No hand-written JS anywhere.**

## Files

- `app/Main.hs` — the whole server: Servant + Lucid + SSE broadcast (in-memory, single room)
- `deck.md` — the presentation: slides and questions. Blocks split on `---`;
  a block with `- [ ]` / `- [x]` lines is a question (`- [x]` = correct,
  optional `time: N` line)
- `static/style.css` — the star of the show; every block labelled with the
  CSS feature it demos

## Run

```sh
make run          # or: cabal run htmxconf
```

- Host/projector: http://localhost:8787 — advances slides, reveals answers
- Players: http://localhost:8787/play — join with a nickname, answer on their phones

Every state change is broadcast over SSE as freshly rendered HTML; htmx 4's
`hx-sse` extension swaps it in. Best viewed in Chrome (a few features —
`if()`, `@function`, typed `attr()` — are Chromium-first; see style.css).

## CSS features demoed

`if()` · `@function` (`--shade`, `--share`) · typed `attr()` · `:has()`
(selection + quantity queries) · container style queries (`--phase`) ·
`@property` + `counter()` score odometer · animated conic pie timer ·
`sibling-index()` stagger · `@starting-style` entrances · view transitions
(FLIP leaderboard + stage slide keyframes) · anchor positioning (% badges,
carousel buttons) · CSS carousel (`::scroll-button`, `::scroll-marker`) ·
scroll-driven animations (`scroll()` deck progress, `view()` row reveal) ·
invoker commands (`commandfor`/`command` dialog) · `shape()` notched tiles ·
`::details-content` + `interpolate-size` accordion · `reading-flow` ·
`text-box` trim · `field-sizing: content`
