// iA Presenter deck — tab-indented lines appear on slides, plain lines are speaker notes.


# JavaScript? In This Economy?
## A Love Letter to Tailwind and the Modern Web
	Anthony Alaribe

Hi everyone. Quick show of hands — who here has shipped JavaScript to production this week? Keep your hand up if some of that JavaScript was a dropdown. Yeah. Thanks for giving me some data points.

---


	- Anthony Alaribe
	- X: tonialaribe
	- Co-founder: monoscope.tech
	 Open source software monitoring
	 that's HTMX and LLM-aware
 


I'm Anthony Alaribe.  I'm a co-founder of Monoscope, an open-source software monitoring platform that, believe it or not, is HTMX-aware. You can ask me what that means later.  But today, we'll be chatting about CSS and JavaScript.



---

/assets/Clipboard 2.png
size: contain
caption: Monoscope
	
Monoscope is a fairly interactive platform, with dashboards and very interactive data exploration experiences. And while building Monoscope, I wanted to prove a point to myself that you could build very complex things with very little code, and with very little JavaScript. 

Which is important even in today's era with LLMs, because LLMs are even more useful when your applications can fit into their context windows.

And that took me down different rabbit holes about what is possible without JavaScript. Monoscope is roughly 40k lines of code in total (backend, frontend, everything). 

---

	## At the end of this talk
	### we will play a multiplayer quiz on a page built with **zero JavaScript** and <400LOC (html, haskell, etc)

At the end of this talk, if there's time, we would play a quiz built with the techniques I'm describing and with no JavaScript and under 400loc in total.

---

## The economy in question
	📦 Average JS shipped per page: **~550KB**
	🥖 Price of bread: also up
	Coincidence? *Probably.*

|      | Price of bread | JS Bundle size |
| :--- | :------------- | :------------- |
| 2015 | 10             | 15             |
| 2020 | 15             | 20             |
| 2025 | 25             | 30             |
chart: line

// gag chart: bundle size vs inflation, two lines going up

Here's a not-so-accurate chart, of JavaScript bundle sizes on webpages against inflation, or the price of bread.
Maybe its a coincidence, but maybe we can solve global inflation by reducing javascript inflation. Who knows. 
 
---

## The problem:
```js
element.addEventListener('click', () => {
  setState(...)   // and re-render
})
```
	Every UI problem becomes a JS problem.

The problem is that JavaScript is a hammer, and in front of it, everything is a nail. So it's really easy to reach for. But then we lose track of other ways to do things. Most of us learned HTML and CSS at the beginning of our web journeys, and never really kept up with the updates in those domains. So we also don't know what is possible.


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

The DOM is more or less a database and a programming environment. JavaScript is very good at navigating that environment. But these days HTML and some CSS are also quite capable. 

Eg if you think of the HTML DOM as a database, you can track state in different places, like checkboxes and radio groups.

With CSS, you can declaratively bind to events in such little code, react to hovers, and form updates and all sorts of things. 

---

## CSS became a programming language
	- **variables** — typed, via `@property`
	- **functions** — `@function`, with parameters & return values
	- **if statements** — `if()`, inline in property values
	- **loops(ish)** — `sibling-index()` / `sibling-count()`

Even going further, CSS together with HTML became a Turing-complete language, while we were not looking.  It has typed variables now, custom functions,  conditionals, and more. And i'm not even exagerating

---

	### Exhibit A: Variables. *Typed* variables.
	```css
	@property --progress {
		 syntax: "<percentage>";
		 inherits: false;
		 initial-value: 0%;
	}
	.bar {
		 width: var(--progress);
	}
	.bar:hover { --progress: 75%; }
	```


Exhibit A, variables. And CSS isn't subtle about it — the keyword is literally var. You declare with @property and read with var(). And @property is what makes it a real typed variable: it has a syntax, an initial value, inheritance rules. Here it's a progress bar whose width is var(--progress). Because the browser knows the variable is a percentage, it can transition the variable itself — you hover, and the bar sweeps smoothly from zero to seventy-five. Without @property it would just snap. That's the payoff of types, same as in any language.

---

## Exhibit B: `if()`. In CSS.
```css
.card {
  padding: if(
    style(--compact: true): 4px;
    style(--progress > 50): 10px;
    else: 16px
  );
}
or
p-[if(style(--compact:true):4px;else:16px)]
```


You can have an if conditional that reacts to other variables or values, or even media queries and states. And you can write it via Tailwind too, though I'm not sure I would recommend it. 

---

## Exhibit C: `@function`. Turing must be proud.
```css
@function --fluid(--min, --max) {
  result: clamp(var(--min),
    4vw + 1rem, var(--max));
}
h1 { font-size: --fluid(1.5rem, 3rem); }
or
<h1 class="text-[--fluid(1.5rem,3rem)]">
```

THen we have functions which can evaluate complex expressions and return a result. 

And once again, can use them directly in Tailwind.

---

### Exhibit D: Loops (or loopish…)
```
.card {
  --progress: calc((sibling-index() - 1) / (sibling-count() - 1));
  background-color: oklch(65% 0.35 calc(var(--progress) * 360deg));
}
```

And what I think is still missing is proper loops, but you could always apply CSS to an entire list of elements. So now we have the functions sibling index and sibling count, which when combined with conditionals, let you properly perform different actions on each element of the list. Pretty much why you would want a for loop.

---
And if you're still not convinced that CSS is a Turing-complete programming language, here's a logic gate implementation in just CSS.


/assets/logic_gates_Area.mp4
size: contain
	source: lyra.horse
---

And she didn't stop there. These are logic gates, built in CSS.

/assets/Area.mp4
size: contain

Same author. She took C code, compiled it to x86, and then reimplemented the x86 binary in CSS.
---
## Supported x86 Instructions
	Source: https://lyra.horse
/assets/Clipboard 1.png
size: contain

That's an instruction set, implemented in a stylesheet. And the reason I'm showing you the crimes is that they work as an existence proof. If CSS can emulate a CPU, how much more your b2b saas?

---

## This talk is a love letter to:
	💌 **The web standards engineers**
	💌 **Tailwind CSS folks**
The more I lean into this way of problem solving, the more I appreciate the care of the people working on the web standards, and also the tailwind css folks.

Tailwind made it so css could be used inline, and hence actually be more useful as a sort of domain specific language for the dom, with locality of behavior.

---
## Let's explore some js to css possibilities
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
    
Let's start with the easy stuff. Dark mode, 2019 edition. You read localStorage, check the media query, toggle a class, listen for clicks, write back to localStorage, and you can't forget the blocking script tag in the head that fixes the flash of the wrong theme. We've all written this. Some of us are still maintaining it.

---
## Dark mode, 2019 vs now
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
```html
<body class="scheme-light-dark bg-white dark:bg-black text-black dark:text-white"></body>
```
    
But now, especially with tailwind, you can get it with almost no code. 

---

## Want a darkmode toggle? checkbox==boolean
```html
<input type="checkbox" id="dark-toggle" class="hidden">
<label class="btn" for="dark-toggle">Toggle</label>
```
```html
<body class="has-[#dark:checked]:scheme-dark "></body>
```

pretty easily

---

## Accordions, the jQuery years
```html
<div class="accordion">
  <h3 class="accordion-header">Shipping info</h3>
  <div class="panel" style="display:none">…</div>
  <h3 class="accordion-header">Returns</h3>
  <div class="panel" style="display:none">…</div>
</div>
```
```js
$('.accordion-header').on('click', function () {
  $('.panel').not($(this).next()).slideUp(200)
  $(this).next('.panel').slideToggle(200)
})
```

But in jQuery's defense, it really was not much code.

---

## Accordions, now
```html
<details name="faq" open>
  <summary>Shipping info</summary> <p>…</p>
</details>
<details name="faq">
  <summary>Returns</summary> <p>…</p>
</details>
```
But now you can have details and summary elements, give them the same name, and you have an accordion.

---

## Form validation styling
```html
<input type="email" id="email">
```
```js
const input = document.querySelector('#email')
input.addEventListener('blur', () => {
  input.classList.toggle('error',
    !input.checkValidity())
})
```
	vs
```html
<input required type="email"
       class="user-invalid:border-red-500
              user-valid:border-green-500">
```
	Especially with `group-has-*`
 
But now, again, just some tailwind classes and you can do anything. especially combined with the tailwind group-has classes.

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

with has-* here, we can impact parent elements who might not be direct children.

---

## Select row
```html
<div class="hidden group-has-checked:flex">
  Delete · Export · Archive
</div>
<tbody class="group">
  <tr class="has-checked:bg-blue-50">
    <td><input type="checkbox"></td> …
  </tr>
</tbody>
```

/assets/checkbox group.mp4
size: contain


Select-all tables. The row highlights when its own checkbox is checked, and the bulk-actions toolbar shows up when any row is checked. It's worth looking at what the JavaScript version made you build here: a selectedIds array, an onChange handler on every row, a derived anySelected flag. That's a shadow copy of information the checkboxes were already holding. The DOM already knows which rows are selected. group-has-checked just asks it.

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


Tabs. You'd think tabs need a selectedTab variable somewhere. But a radio group already is that: exactly one selected at a time, picking one deselects the rest, and you get arrow-key navigation included, which is the part the JavaScript version usually forgets. The radios are the store, :has() is the subscription. When I click these, no JavaScript runs at all. And keep this one in mind, because it's exactly the mechanism the quiz answers will use later.

// JS deleted: ~3KB (or a tabs component: 12KB). Counter: 9KB

---

#### 💌 why Tailwind deserves flowers
## Variants are a native *vocabulary*
	`dark:` `open:` `user-invalid:` `has-checked:` `group-has-*:` `peer-*:` `in-*:` `starting:` `not-*:` `data-*:`

Let me pause the examples for a second and make the Tailwind argument properly, because people love to say Tailwind hides CSS from you, and I think it's the opposite. Every variant you've seen today maps one-to-one onto a platform feature. dark: is prefers-color-scheme. user-invalid: is the :user-invalid pseudo-class. has-checked: is :has(:checked). Tailwind didn't abstract the platform, it gave the platform a vocabulary. And vocabulary is how people discover things. Nobody sits down and reads the selectors spec on a Tuesday, but everyone autocompletes a class name, sees group-has-checked pop up, and goes, wait, I can do that? If you've wondered why nobody noticed CSS getting this good, I think that's the answer. The discovery needed autocomplete.

---

### 🎮 **CSS Clicker** — a full incremental game. Zero JS.
 - checkboxes & radios → the save state
 - counters + `@property` → the numbers engine
 - `:has()` + siblings → the game logic
 lyra.horse/css-clicker · "CSS Clicker Training", Lyra Rebane, 39C3

// hat-tip slide — this talk's content inspiration. QR to the game if possible.

So how far can you actually push this mental model? Well. This is CSS Clicker, by Lyra Rebane. It's a complete incremental clicker game, with shops and upgrades and achievements, running entirely in CSS. No JavaScript, no server. The save state is checkboxes, the numbers are counters, the game logic is :has() and sibling selectors. Her talk at 39C3, CSS Clicker Training, is where a lot of the inspiration for this talk came from, and I really recommend watching it.

---

/assets/download.mp4
size: contain


---

## Fine print
	- `:has()`, popover, `@property` → **everywhere** ✅
	- `if()`, `@function` → Chrome-first 
	- No `console.log` in CSS *yet
	- **Sometimes 5 lines of JS beats 50 lines of clever CSS**

On browser support: :has(), popovers, @property are green across the board, you can use them today. if() and @function are Chrome-first for now, so wrap them in @supports and treat them as progressive enhancement. On debugging: there's no console.log in CSS, although we do have trigonometry now, so give it time. And on accessibility: those zero-JS tabs still need you to think about roles and keyboard behavior, and sometimes five lines of honest JavaScript really are more accessible than fifty lines of clever CSS. Part of using this stuff well is knowing when to stop.

---

## The rule of thumb
### UI state → CSS
### Data state → JS / server

So my rule of thumb. If the state belongs to the interface — open, selected, hovered, scrolled, valid — the DOM already stores it, and CSS can own it now. If the state belongs to the data — the cart, the user, the money — that's JavaScript's job, or better, the server's. And honestly, a lot of the JavaScript we ship is UI state wearing a JavaScript costume. CSS Clicker breaks this rule on purpose, by the way — the game data lives in checkboxes too, that's exactly what makes it a crime — but breaking it is what shows you where the line really is. Anyway. Time to keep the promise from the beginning of the talk.

---

## Live Demo/Quiz
	~400 lines total (haskell + html code + 0 javascript)

Alright, phones out, scan the QR code. This is the quiz I promised you: Kahoot-style, multiplayer, live. Answers are plain form posts, the live updates are server-sent events, and everything you're about to see on your phone — the countdown timer, your answer lighting up, the animations, the podium — is the CSS from the last twenty minutes. The page itself ships no JavaScript. [Run 2–3 questions. Enjoy the chaos.]

    
---

## Go delete some JavaScript!
### Thank you!
	
	Anthony Alaribe
	X: @tonialaribe 

// Counter reveal: "JS deleted today: ~74KB. You're welcome." — big number on this slide.

So here's the takeaway. Default to the platform first, and reach for JavaScript when CSS genuinely can't do it — that boundary has moved a lot further than most of us noticed. CSS isn't just the styling language anymore, it's the language for UI state. And that counter in the corner? Over the course of this talk we deleted about 74 kilobytes of JavaScript together. You're welcome. If you send two thank-you notes this week, send one to the browser engineers who shipped all of this, and one to the Tailwind folks for putting it at our fingertips. And then go home, open your codebase, find a dropdown, and delete some JavaScript. It's the economy. Thank you!