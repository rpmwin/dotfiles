---
name: browser
description: Token-lean browser work with Claude in Chrome, Playwright or preview tools. Use before any web page work: reading page text, clicking, screenshots, canvas or Flutter apps.
---

# Browser automation

Screenshots are the most expensive way to see a page. Go cheapest first and stop at the first step that works.

## Rules

- For sites where the owner is signed in, MUST use Claude in Chrome (the owner's real profile). MUST NOT fall back to the T3 preview pane. If the Chrome tools are not reachable, MUST say so.
- MUST group navigate, click, type and screenshot steps in one `browser_batch`.
- MUST NOT screenshot after every action. Screenshot only to locate an element or check an outcome.
- SHOULD click by `ref` from `find` or `read_page`, not by coordinates from a screenshot.
- MUST NOT open `chrome://` pages; the extension refuses them.

## Steps

Reading a page, cheapest first:
1. `get_page_text` for plain text.
2. `javascript_tool` returning only what is needed, for example `document.body.innerText.slice(0, 3000)` or a `.map()` over specific selectors.
3. `find` with a precise query, or `read_page` with `filter: "interactive"` and a small `depth` or `max_chars`.
4. A screenshot with `scale: 0.5`, or `zoom` on a region. Full scale only to read fine print.

Canvas apps (Flutter web: `flt-glass-pane` or `flutter-view`, no `innerText`):
- Try enabling semantics: click `flt-semantics-placeholder`, then read the `flt-semantics` aria-labels.
- If content is still missing, check `read_network_requests` for the JSON API behind the page before falling back to scaled screenshots.
