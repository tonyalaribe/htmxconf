# CSS killed my JavaScript

### A Kahoot clone with **0 lines of JS**

htmx 4 (SSE) + markdown + 2026 CSS. This very quiz is the demo.

---

## What's running right now

- Every screen you see is server-rendered HTML streamed over **SSE**
- Selection, countdowns, animations, score odometers: **pure CSS**
- The whole app: one Haskell file, one CSS file, this markdown file

Let's see if you know the CSS that makes it possible…

---

## Which CSS feature styles the *selected* answer tile and dims the others — with zero event handlers?

- [ ] :checked ~ * with sibling combinators
- [x] :has()
- [ ] element.classList.toggle
- [ ] @scope (:selected)

time: 20

---

## The countdown bar gets its duration straight from a `data-secs` HTML attribute. How?

- [ ] var(--data-secs)
- [ ] attr(data-secs) — attr() has done this since CSS2
- [x] attr(data-secs type(<number>))
- [ ] calc(attr(data-secs))

time: 20

---

## Interlude: the score odometer

Your score counts up smoothly. Recipe: `@property` registers `--num` as an
`<integer>`, `transition: --num 1.6s` interpolates it, and `counter()` prints
it into `::after`. No `requestAnimationFrame` was harmed.

---

## Pop quiz on that: why does the odometer need `@property` at all?

- [ ] It doesn't — custom properties transition by default
- [x] Unregistered custom properties are just strings, so they can't interpolate
- [ ] @property enables GPU acceleration for variables
- [ ] counter() only accepts registered properties

time: 20

---

## Real conditionals shipped in CSS in 2025. What's the syntax?

- [x] background: if(style(--state: correct): green; else: red)
- [ ] @if style(--state: correct) { background: green }
- [ ] background: cond(style(--state: correct), green, red)
- [ ] Still a Sass-only fantasy

time: 20

---

## Which of these is a *real* CSS feature in 2026?

- [ ] @mixin — Sass finally merged upstream
- [ ] @import npm
- [ ] type-checked units: @strict <length>
- [x] @function --shade(--c <color>) returns <color>

time: 15

---

## The leaderboard rows slide to their new positions on every update. That's…

- [ ] Framer Motion
- [ ] transition: top — the rows are absolutely positioned
- [x] view-transition-name + htmx swaps
- [ ] jQuery.animate (respect your elders)

time: 20

---

# That's the talk

The browser caught up. Delete some JavaScript.
