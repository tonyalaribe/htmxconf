# JavaScript? In This Economy?
### A Love Letter to Tailwind and Modern CSS
**Anthony Alaribe · 25 minutes · light-hearted, demo-heavy**

Format: every segment is a **side-by-side** — "how we did it in 2015 (JS)" vs "how CSS does it today" — escalating from *"okay, neat"* to *"wait, that's illegal."* Recurring gag: a running "JavaScript deleted" byte-counter in the slide corner that ticks up after each example.

---

## Story arc (Story Circle mapped to 25 min)

### 1. Introduction — the status quo (2 min)
- Who I am, what I build (APItoolkit/Monoscope, Haskell + htmx person — "I have a vested interest in not writing JavaScript").
- The economy joke: we ship 500KB of JS to render a dropdown. Bundle sizes vs. inflation chart (gag chart).
- Thesis: **while we weren't looking, CSS became a programming language.** It has selectors that look sideways, variables, functions, conditionals, scroll-driven animation, even state.

### 2. Problem statement (2 min)
- Everything interactive reflexively becomes a JS problem: `addEventListener`, `useState`, a re-render.
- Cost: bundle size, hydration, breakage when JS fails, complexity, and *your time*.
- "What if the platform already does this?" — the pattern of the last 5 years: browsers quietly shipping what libraries did.

### 3. Exploration — the gateway drugs (4 min)
Warm-up side-by-sides, one slide each. Old JS left, modern CSS right:
- **Dark mode toggle**: `classList.toggle('dark')` + localStorage vs `light-dark()` + `color-scheme` (and one checkbox).
- **Accordion / disclosure**: jQuery slideToggle vs `<details>` + `interpolate-size: allow-keywords` for the animated open.
- **Smooth scroll + scrollspy**: scroll listeners vs `scroll-behavior: smooth` and `scroll-margin`.
- **Input validation styling**: onblur handlers vs `:user-invalid` / `:user-valid`.

### 4. Experimentation — CSS looks *sideways and upward* now (5 min)
The big unlock: **`:has()`** — the parent selector we begged for since 2003.
- **Form with an error anywhere → highlight the whole card**: `form:has(:user-invalid)` vs the JS version (event delegation, state tracking).
- **"Select all" row styling, table row highlight when its checkbox is checked**.
- The Tailwind angle: **`group-has-*` / `peer-has-*`** — `:has()` logic without leaving your markup:
  ```html
  <label class="group"><input type="checkbox" class="peer sr-only">
    <span class="peer-checked:bg-green-500 ...">
  ```
- Point to make: Tailwind isn't hiding CSS from you — it made these primitives *ergonomic*, so you actually reach for them. `has-[:checked]:ring-2` reads like the sentence you'd say out loud.

### 5. Solution — CSS is Turing-adjacent: state, logic, functions (6 min)
The "wait, that's illegal" section. Escalate:
- **Checkbox/radio as state machine**: tabs with zero JS (`:checked` + `:has()` on a shared ancestor). This *is* `useState` — the DOM is the store.
- **`@property`**: typed variables, animatable counters (animate a number counting up, no JS).
- **`if()`**: `padding: if(style(--compact: true): 4px; else: 16px);` — inline conditionals in property values, side-by-side with the ternary-in-JSX it replaces.
- **`@function`**: custom CSS functions with parameters and defaults — write `--fluid-size(1rem, 2rem)` once, reuse everywhere. Side-by-side with the JS/SCSS helper it replaces.
- **Scroll-driven animations** (`animation-timeline: scroll()`): progress bars, parallax, reveal-on-scroll — vs the IntersectionObserver + rAF soup.
- **Anchor positioning + popover attribute**: tooltips/dropdowns — vs Popper.js (floating-ui), an entire dependency deleted.

### 6. Challenges — the honest slide (2 min)
- Browser support reality check: `:has()` is everywhere; `if()`/`@function` are Chrome-first (progressive enhancement or `@supports`).
- Debuggability: no `console.log` in CSS (yet — `sin()`, `cos()` exist, give it time).
- Accessibility: checkbox-hack tabs need care (roles, focus, keyboard) — sometimes 5 lines of JS is *more* accessible than 50 of clever CSS. Know when to stop.
- The rule of thumb: **state that belongs to the UI → CSS; state that belongs to the data → JS/server.**

### 7. Apply knowledge — the grand demo (3 min)
- **Live demo: a Kahoot-style multiplayer quiz where the client ships zero JavaScript.** Answers submit via forms, live updates via SSE, all the interactivity — timers, selected-answer highlighting, podium animation — is modern CSS (`:has()`, `@property` counters, scroll/keyframe timelines).
- Let the audience play it on their phones. (This is the memorable moment; budget buffer time here.)

### 8. Results & insights (1.5 min)
- Recap the deleted-JS counter total (the gag pays off).
- Real takeaway: default to the platform first; reach for JS when CSS genuinely can't.
- CSS is no longer "the styling language" — it's the UI-state language.
- CTA slide: link/QR to the demo + example repo. "Go home and delete some JavaScript. It's the economy."

**Q&A buffer: ~2–3 min** (or cut Exploration to 3 min if strict 25).

---

## Timing budget
| Segment | Min |
|---|---|
| Intro + problem | 4 |
| Gateway drugs | 4 |
| `:has()` + Tailwind `group-has-*` | 5 |
| if()/`@function`/state machines/scroll | 6 |
| Honest slide | 2 |
| Kahoot demo | 3 |
| Close | 1.5 |

## Production notes
- Every side-by-side: JS version *visibly longer* — lines-of-code is the visual joke.
- Live-toggleable demos in the deck itself (the deck can be HTML — the medium is the message).
- Light theme for projector safety; huge code font, ≤10 lines per slide.
- Rehearse the demo offline fallback (video capture) in case the venue Wi-Fi dies.

## Next step
Say the word and I'll turn this into iA Presenter slides (`slides.md`) with speaker notes.
