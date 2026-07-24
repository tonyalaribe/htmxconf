// iA Presenter deck — tab-indented lines appear on slides, plain lines are speaker notes.
// Gag: "JS deleted" counter in slide corner — update the number manually per slide, or bake into the template.

    # JavaScript? In This Economy?
    ## A Love Letter to Tailwind and Modern CSS
    Anthony Alaribe

Hi everyone. Quick show of hands — who here has shipped JavaScript to production this week? Keep your hand up if some of that JavaScript was… a dropdown. Yeah. Thanks for giving me some data points.

---

    # Me
    - Anthony Alaribe
    - CoFounder: apitoolkit.io
    - Twitter: @tonialaribe
    - tonyalaribe.medium.com
    - Youtube: (My name)

I'm Anthony, co-founder of Monoscope — an open source software monitoring observability platform which is HTMX and LLM aware. I build mostly in Haskell, server-rendered with htmx. So full disclosure: I am not a neutral party. I am here to sell you fewer dependencies. But everything I show you today is standard, in-the-browser CSS. No build step required — though I'll show you how Tailwind makes a lot of it nicer.

---

    ## The economy in question
    📦 Average JS shipped per page: **~550KB**
    🥖 Price of bread: also up
    Coincidence? *Probably.*

// gag chart: bundle size vs inflation, two lines going up

We ship half a megabyte of JavaScript, on average, per page. To render text. And a dropdown. Meanwhile — and I'm not saying these are related — everything else also got more expensive. So this talk is a cost-cutting exercise. An austerity program for your bundle.

---

    ## CSS became a programming language.

Here's my actual thesis. While we were all arguing about React versus whatever framework came out this week, CSS quietly became a programming language. It has variables. Typed variables. It has functions. Custom functions, with parameters. It has conditionals. It has state. And I want to show you that most of the things we reflexively reach for JavaScript to do — CSS just… does now.

---

    ## This talk is a love letter. To two teams.
    💌 **The browser engineers** — who shipped all of this
    💌 **Tailwind** — who made us actually *use* it

And this talk is genuinely a love letter, to two groups of people. First, the browser engineering teams — Chrome, WebKit, Firefox, and the Interop project that got them rowing in the same direction. They've been shipping features we begged about for twenty years, at a pace we've never seen. And second, Tailwind — because shipping a feature isn't the same as getting developers to use it. Tailwind is the distribution network. Every new CSS primitive becomes a variant you can type in your markup, usually within weeks. So every example today comes in two spellings: vanilla CSS, for the browser teams — and the Tailwind class, for how you'll actually write it on Monday.

---

    ## The reflex
    ```js
    element.addEventListener('click', () => {
      setState(...)   // and re-render
    })
    ```
    Every UI problem becomes a JS problem.

The problem is a reflex. Something needs to respond to the user? addEventListener. useState. Re-render. And every one of those choices costs you: bundle size, hydration time, a thing that breaks when JS fails to load, and — most expensively — your attention. The pattern of the last five years is that browsers keep shipping, natively, the things our libraries did. We just haven't updated the reflex.

// "JS deleted: 0 bytes" — counter starts here

---

    ## Your page already has a database.
    ### It's called the DOM.
    | You think you need | You already have |
    |---|---|
    | `boolean` state | a checkbox |
    | one-of-N enum | a radio group |
    | an integer | a CSS counter / `@property` |
    | an event listener | `:hover` `:focus` `:checked` |
    | a query / subscription | `:has()` |

So here's the one idea this whole talk hangs on — steal this mental model and the rest follows. Your page already has a database. It's called the DOM. We've been treating the DOM as a render target — something we sync our "real" state into from JavaScript. Flip it. A checkbox IS a boolean. A radio group IS a one-of-N enum, with keyboard handling you'd forget to write yourself. Counters and typed custom properties are integers. Hover, focus, checked — those are your events. And :has() is the query language that lets any element react to any of it. Once you see the DOM as the state store instead of the output, every example that follows is the same move applied again. Watch for it.

---

    # Part 1
    ## The gateway drugs

Let's start with the easy stuff. The gateway drugs. Each of these is a side-by-side: how we did it, and how CSS does it now. The line counts are the joke — but the real pattern to watch is the reframe: in every case, the JavaScript existed to track state the browser was _already tracking_. We just didn't know how to ask for it.

---

    ## Dark mode, 2019
    ```js
    const saved = localStorage.getItem('theme')
    if (saved === 'dark' ||
        matchMedia('(prefers-color-scheme: dark)').matches)
      document.body.classList.add('dark')
    toggle.addEventListener('click', () => {
      document.body.classList.toggle('dark')
      localStorage.setItem('theme', ...)
    })
    ```

Dark mode. 2019 edition. Read localStorage, check the media query, toggle a class, listen for clicks, write back to localStorage, and don't forget the flash-of-wrong-theme fix in a blocking script tag in the head. We've all written this. Some of us are still maintaining it.

---

    ## Dark mode, now
    ```html
    <body class="scheme-light-dark
                 bg-white dark:bg-neutral-900
                 text-neutral-900 dark:text-white">
    ```
    Under the hood: `color-scheme` + `prefers-color-scheme` / `light-dark()`

Here's the reframe: theme was never _your_ application state. It's a user preference the operating system already tracks and the browser already exposes. All that JavaScript existed to smuggle a fact the browser knew into a place CSS could see — and now CSS can just see it. Three classes: the dark: variant you know, plus scheme-light-dark, which sets color-scheme so native form controls and scrollbars follow along too. No flash, no listener, no localStorage. If you want a manual override toggle, it's one checkbox and a :has() — a checkbox IS the boolean, remember. That's the whole feature.

// JS deleted: ~1.2KB

---

    ## Accordions, the jQuery years
    ```js
    $('.accordion-header').on('click', function () {
      $(this).next('.panel').slideToggle(200)
    })
    ```
    …then reimplemented in React, badly, with `maxHeight` hacks

Accordions. jQuery's slideToggle was honestly great, and then we spent a decade reimplementing it in frameworks with the max-height: 9999px hack, because you couldn't animate to height auto. Everyone in this room has written max-height: 9999px. It's okay. This is a safe space.

---

    ## Accordions, now
    ```html
    <details class="interpolate-size-allow-keywords
                    [&::details-content]:h-0
                    [&::details-content]:transition-all
                    open:[&::details-content]:h-auto">
      <summary class="in-open:**:rotate-90">
        Shipping info <svg>▶</svg>
      </summary>
      <p>…</p>
    </details>
    ```
    The white whale: **animating to `height: auto`** 🐋

The reframe: open-or-closed was never your state to manage. The details element owns it — in the DOM, with keyboard support and semantics for free. Your accordion component was a bookkeeping service for a boolean the browser wanted to keep anyway. And the classes tell the rest of the story: interpolate-size-allow-keywords is the new platform switch that lets you _animate to height auto_ — the white whale, it's real. The open: variant styles the expanded state, in-open: rotates the chevron from inside. Zero JavaScript, smooth animation, every capability right there in the markup.

// JS deleted: ~2KB (or one jQuery: 30KB)

---

    ## Form validation styling
    ```js
    input.addEventListener('blur', () => {
      if (!input.checkValidity())
        input.classList.add('error')
    })
    ```
    vs
    ```html
    <input required type="email"
           class="user-invalid:border-red-500
                  user-valid:border-green-500">
    ```
    Under the hood: `:user-invalid` — matches only *after* interaction

Validation. The reframe: the browser was _already validating_ — required, type=email, pattern, minlength — we just didn't like _when_ it showed. :invalid fires immediately, red borders before the user types, so we rebuilt the whole thing in JS with blur listeners just to add "…but only after they've touched it." :user-invalid IS that. The browser tracks "has the user interacted with this field" as part of the DOM's state, and the variant reads it. The entire reason the JS existed, gone — two utility classes on the input.

---

    # Part 2
    ## CSS can look *sideways* now
    ### `:has()` — the parent selector

Okay. Warm-up over. Part two: the selector we begged for, for twenty years. :has(). The parent selector. CSS could always look down the tree — style children based on parents. It could never look _up_. Now it can, and this is the piece that makes the DOM-as-database model actually work: if checkboxes and inputs are your state, :has() is your query language. Any element, anywhere, can now react to state stored anywhere below it.

---

    ## Highlight the card with the error
    ```js
    form.addEventListener('input', () => {
      card.classList.toggle('has-error',
        !!form.querySelector(':user-invalid'))
    })
    ```
    vs
    ```html
    <div class="has-user-invalid:border-red-500
                has-user-invalid:bg-red-50">
      <input required …>
    </div>
    ```
    Under the hood: `.card:has(:user-invalid)`

Classic task: a field somewhere inside a card is invalid — highlight the whole card. In JS that's event delegation, querying, class toggling, and keeping it in sync. Now read the class out loud: "has user-invalid: border red." A card that _has_ an invalid input. It's declarative, it's always in sync, and there is nothing to keep alive.

// JS deleted: ~0.5KB, but the _concept_ deleted is bigger

---

    ## Rows that know their checkbox
    ```html
    <tbody class="group">
      <tr class="has-checked:bg-blue-50">
        <td><input type="checkbox"></td> …
      </tr>
    </tbody>
    <div class="hidden group-has-checked:flex">
      Delete · Export · Archive
    </div>
    ```

Select-all tables. The row highlights when its own checkbox is checked. The bulk-actions toolbar appears when _any_ row is checked. Look at what the JS version made you build: a selectedIds array, an onChange per row, a derived anySelected — a shadow copy of information the checkboxes already held. The reframe: don't copy state out of the DOM to compute against it. The DOM already knows. group-has-checked just _asks_.

---

    ## 💌 Interlude: why Tailwind deserves the letter
    ### Variants are a *vocabulary* for the platform
    `dark:` `open:` `user-invalid:` `has-checked:` `group-has-*:` `peer-*:` `in-*:` `starting:` `not-*:`

Let me pause the examples and make the Tailwind case properly, because people love to say Tailwind hides CSS from you. I think the opposite is true. Every variant you just saw is a one-to-one mapping onto a platform feature — dark: is prefers-color-scheme, user-invalid: is :user-invalid, has-checked: is :has(:checked). Tailwind didn't abstract the platform; it built a _vocabulary_ for it. And vocabularies are how humans discover things. Nobody reads the CSS selectors spec on a Tuesday. But everyone autocompletes a class name, sees group-has-checked: pop up, and thinks — wait, I can do _that_?

---

    ## The full toolkit
    ```html
    <label class="group">
      <input type="checkbox" class="peer sr-only">
      <span class="peer-checked:bg-green-500
                   peer-checked:translate-x-4 …">
    </label>
    <div class="has-[[data-status=error]]:ring-2">
    ```
    Arbitrary variants: **tomorrow's CSS, today**

Group and peer are the classics — a toggle switch, no JS, readable at a glance. But the escape hatch is the real love-letter material: arbitrary variants. Anything in square brackets becomes a selector. The day a browser ships a new pseudo-class, you can use it in Tailwind that same day — has-[whatever-shipped-this-morning]. You don't wait for a framework release, a plugin, or a build-tool update. Tailwind made the gap between "browser ships it" and "I use it in production" roughly zero. That's the distribution network I mean.

---

    ## And Tailwind keeps up — fast
    - v3.4 → `:has()` support, `*` variant
    - v4.0 → CSS-first config, `@property` under the hood, `starting:`
    - v4.1 → `user-valid:` / `user-invalid:`, text-shadow, masks
    Tailwind v4 config **is** CSS variables — the framework migrated *itself* to the platform

And they keep up. Every one of these platform features landed in Tailwind within a release cycle. The best part: Tailwind v4's entire config system is now just CSS — your theme is CSS variables, the engine leans on @property and color-mix. The utility framework migrated _itself_ onto the platform primitives. That's the healthiest possible relationship between a tool and the web: the tool keeps deleting itself as the platform catches up.

---

    # Part 3
    ## Wait, that's illegal

Part three. This is where we push the DOM-as-database idea until it starts to feel illegal. Everything here is real, and most of it is shipping. The escalation is deliberate: we go from "reasonable component" to "wait, that's a state machine" to, at the end, actual CSS crimes. Each slide shows both spellings: the raw CSS, because these are stylesheet-level constructs and that's where the machinery lives — and the Tailwind side, because the pattern in a Tailwind project is always the same: define the machinery once in your CSS file, apply it from the markup.

---

    ## Tabs. Zero JavaScript.
    ```html
    <div class="group">
      <input type="radio" name="tab" id="t1" checked>
      <input type="radio" name="tab" id="t2">
      <section class="hidden
        group-has-[#t1:checked]:block">…</section>
      <section class="hidden
        group-has-[#t2:checked]:block">…</section>
    </div>
    ```
    Under the hood: `.group:has(#t1:checked) …`
    Radio buttons **are** `useState`.

// live demo slide — actual working tabs in the deck

Tabs. You think you need a selectedTab variable. Reframe: a radio group IS a one-of-N state machine the browser already maintains — exactly one selected, selecting one deselects the others, arrow-key navigation included, which is the part your JS version forgot. The DOM is the store, :has() is the subscription. When I click, no JavaScript runs. The browser _is_ the framework.

---

    ## Typed variables: `@property`
    ```css
    @property --count {
      syntax: "<integer>";
      initial-value: 0;
    }
    @keyframes count-up { to { --count: 1847; } }
    .stat::after { content: counter(num);
                   counter-reset: num var(--count); }
    ```
    Apply it: `<div class="stat animate-[count-up_2s_forwards]">`

@property gives CSS variables _types_. And once a variable has a type, the browser can animate it. This snippet animates a number counting up from zero to 1,847 — the classic dashboard stat counter — with no JavaScript, no requestAnimationFrame, no library. The variable interpolates because the browser knows it's an integer.

// JS deleted: countup.js, ~4KB

---

    ## `if()`. In CSS. I'm serious.
    ```css
    .card {
      padding: if(
        style(--compact: true): 4px;
        else: 16px
      );
    }
    ```
    vs `padding: compact ? 4 : 16` in JSX
    Tailwind, if you dare:
    `p-[if(style(--compact:true):4px;else:16px)]`

This one causes physical reactions. if(). In a property value. Inline conditionals on custom properties, media queries, or supports checks. That's the ternary you've been writing in JSX to compute a style — except it lives in the stylesheet, responds instantly, and never re-renders anything. And yes — because Tailwind arbitrary values are just CSS, you can put an if() inside a p-[...]. Should you? That's between you and your code reviewer.

---

    ## `@function`. I'm still serious.
    ```css
    @function --fluid(--min, --max) {
      result: clamp(var(--min),
        4vw + 1rem, var(--max));
    }
    h1 { font-size: --fluid(1.5rem, 3rem); }
    ```
    Or from markup: `class="text-[--fluid(1.5rem,3rem)]"`

And @function. User-defined CSS functions. Parameters, defaults, a return value. That fluid-typography helper you wrote in SCSS, or in a JS-in-CSS theme file — it's now just… CSS. Write it once, call it anywhere — including from a Tailwind arbitrary value, right in the markup. Define the machinery in your stylesheet, apply it from your classes. No tooling shipped.

---

    ## Scroll-driven animations
    ```css
    .progress {
      animation: grow linear;
      animation-timeline: scroll();
    }
    @keyframes grow {
      from { scale: 0 1; } to { scale: 1 1; }
    }
    ```
    Tailwind: `class="animate-grow [animation-timeline:scroll()]"`
    RIP: scroll listeners, IntersectionObserver soup, rAF throttling

Reading-progress bars. Parallax. Reveal-on-scroll. The JS version is a scroll listener, throttled with requestAnimationFrame, doing math on getBoundingClientRect. The CSS version: your animation's timeline _is_ the scroll position. It runs off the main thread, so it's smoother than your JS version ever was. That one hurts a little.

---

    ## Popovers & anchors
    ```html
    <button popovertarget="menu">Menu ▾</button>
    <div id="menu" popover>…</div>
    ```
    ```html
    <div id="menu" popover
         class="[position-anchor:--btn] [top:anchor(bottom)]
                transition-opacity starting:opacity-0">
    ```
    **Dependency deleted: floating-ui / Popper.js**

Tooltips and dropdowns. The popover attribute gives you open/close, light-dismiss — click outside to close — the top layer so no z-index wars, and focus handling. Anchor positioning pins it to the button — here as Tailwind arbitrary properties — and starting: gives you the entry fade, because @starting-style finally lets you transition from display:none. That's Popper.js. That's floating-ui. An entire dependency category, deleted.

// JS deleted: ~15KB. Counter is getting silly now.

---

    ## How far does this go? Crimes.
    ### 🎮 **CSS Clicker** — a full incremental game. Zero JS.
    - checkboxes & radios → the save state
    - counters + `@property` → the numbers engine
    - `:has()` + siblings → the game logic
    lyra.horse/css-clicker · "CSS Clicker Training", Lyra Rebane, 39C3

// hat-tip slide — this talk's content inspiration. QR to the game if possible.

So how far does this mental model actually go? All the way to crimes. This is CSS Clicker, by Lyra Rebane — a complete incremental clicker game, shops, upgrades, achievements, running entirely in CSS. No JavaScript, no server. The save state is checkboxes. The economy is counters. The game logic is :has() and sibling selectors. Her 39C3 talk, "CSS Clicker Training", is the content inspiration for this one, and I genuinely recommend it. And here's why it matters for you: it's the existence proof. If CSS can run a _video game_, it can run your dropdown. You are not going to hit the ceiling on a settings panel.

---

    # Part 4
    ## Okay, but.
    ### The honest slide

Okay. But. This is the honest slide, because I want you to still trust me in Q&A.

---

    ## The fine print
    - `:has()`, popover, `@property` → **everywhere** ✅
    - `if()`, `@function` → Chrome-first 🚧 (`@supports` is your friend)
    - No `console.log` in CSS *(yet — we have `sin()` and `cos()`, give it time)*
    - Checkbox-hack tabs need ARIA & keyboard care
    - **Sometimes 5 lines of JS beat 50 lines of clever CSS**

Support check: :has(), popovers, @property — green across the board, use them today. if() and @function are Chrome-first as of now; wrap them in @supports and treat them as progressive enhancement. Debugging: there is no console.log in CSS — although we do have trigonometry now, so give it time. And accessibility: those zero-JS tabs need roles and keyboard behavior thought through — sometimes five lines of honest JavaScript are more accessible than fifty lines of clever CSS. Know when to stop.

---

    ## The rule of thumb
    ### UI state → CSS
    ### Data state → JS / server

My rule of thumb. If the state belongs to the _interface_ — open, selected, hovered, scrolled, valid — the DOM already stores it and CSS owns it now. If the state belongs to the _data_ — the cart, the user, the money — that's JavaScript's job, or better, the server's. Most of the JavaScript we ship is UI state wearing a JavaScript costume. CSS Clicker deliberately breaks this rule — the _game data_ lives in checkboxes too, that's the crime — but it breaks it to prove where the line really is. Let me show you what it looks like to keep the rule.

---

    # Part 5
    ## Let's play a game
    ### 🎮 quiz.example.com  ← your phone, now

// LIVE DEMO: the zero-JS Kahoot clone. QR code on screen. Have video fallback ready.

So let's test the thesis properly. Everyone, phones out — scan the QR code. This is a Kahoot-style multiplayer quiz. Live questions, countdown timers, answer highlighting, a podium at the end. The page you're on ships **zero JavaScript**. Answers are plain form posts, live updates are server-sent events, and every piece of interactivity you're seeing — the timer, the selected-answer state, the animations — is the CSS we just talked about. [Run 2–3 questions. Enjoy the chaos.]

---

    ## What you just played
    - Countdown timer → `@property` + animation
    - Selected answer → `:has(:checked)`
    - Podium reveal → keyframes + `animation-delay`
    - Live updates → SSE (the server's job)
    - Client-side JavaScript → **0 bytes**

Everything you just did — that was forms, SSE, and modern CSS. The timer is an animated @property. Your selected answer lighting up is :has(:checked) — a radio group, because your answer IS a one-of-four enum. The podium is keyframes. And notice the division of labor: everything about the _interface_ lived in the DOM and CSS; everything about the _data_ — scores, questions, who's winning — lived on the server. That's the rule of thumb, running live, with your phones as the proof. The only "logic" downloaded to your phone was a stylesheet.

---

    ## The bill
    ### JavaScript deleted today: **~52KB**
    *(plus one framework, emotionally)*

Let's total the counter. Fifty-two kilobytes of JavaScript deleted across these examples — plus, emotionally, one framework. In this economy, that's real money. It's also real hydration time, real battery, and real bugs that no longer exist.

---

    ## Go home and delete some JavaScript
    ### CSS isn't the styling language anymore.
    ### It's the UI-state language.
    🔗 **anthonyalaribe.com/css-talk** — slides, demos, quiz source
    🎮 lyra.horse/css-clicker — go play the crime
    @tonyalaribe

Here's the takeaway. Default to the platform first. Reach for JavaScript when CSS genuinely can't — and that boundary moved _way_ further than most of us have noticed. CSS isn't the styling language anymore; it's the UI-state language. Two thank-you notes to send: one to the browser engineers who shipped all of this, and one to Tailwind for putting it at our fingertips. So go home, open your codebase, find a dropdown, and delete some JavaScript. It's the economy. Thank you!

// Q&A — likely questions: browser support specifics, testing CSS logic, "isn't this just the checkbox hack again" (answer: yes, but accessible primitives + :has() make it structural now, not a hack), htmx follow-ups.
