# Site: doot.amree.dev

Five static pages in `web/`, built from the approved mockups ([canvas](https://claude.ai/artifact/5GRZGnFBFaxmUeouSRyCui); research and reasons in [research/WEBSITE.md](research/WEBSITE.md)). Plain HTML and one stylesheet: no framework, no JavaScript, no web fonts. The file you edit is the file that ships, except the generated part of `shortcuts.html`.

```
web/
  index.html      Home: hero, three steps, three screenshot rows, views, keys, privacy band, "Free."
  shortcuts.html  → /shortcuts; the tables are generated from ShortcutMap.swift
  privacy.html    → /privacy  (wording reviewed in docs/reviews/appstore.md)
  support.html    → /support
  404.html        served for any unknown path (not_found_handling)
  style.css       every page; light and dark by prefers-color-scheme
  img/            icon.svg and the screenshots (light-*, dark-*, *-phone)
  favicon.png
  _headers        HSTS and a strict CSP: no scripts, no inline styles, no forms, images from self only
```

The header and footer are repeated in each page; change all five together. Everything on the site must be true of the shipped app: when a feature changes, the page changes in the same commit.

## Rules the CSP sets

`script-src 'none'` and `style-src 'self'`: no `<script>`, no `style=""` attributes, no `<style>` blocks. Put every style in `style.css`. `img-src 'self'`: images are served from `web/img/`. `form-action 'none'`: no forms, so no waitlist; before launch the page shows a non-clickable "Coming soon to the Mac App Store" pill. At launch it becomes a link to the App Store listing.

## Local preview

```sh
cd web && python3 -m http.server 8000     # http://localhost:8000/privacy.html
```

The Python server does not apply `_headers` and serves pages only with `.html`; Cloudflare serves `/privacy` too (`html_handling: auto-trailing-slash`). For dark mode, switch the Mac's appearance or use the browser's rendering emulation.

## Screenshots

The images are the raw window captures in `docs/appstore/src/` (made by `scripts/store-shots.drive`), resized and recompressed:

```sh
scripts/site-images.sh     # needs pngquant (brew install pngquant)
```

It writes, for light and dark, the full window (1600 wide for the hero, 1200 for the rows) and a `-phone` crop at 800 wide that shows only the part that matters, so the text stays readable on a phone. Each `<picture>` picks light or dark with `prefers-color-scheme` and the crop below 600 px. Total about 620 KB (budget 1.5 MB). sips alone made PNGs five times larger, and its AVIF drops the transparent window corners, hence pngquant.

## Regenerating the shortcuts page

```sh
python3 scripts/shortcuts-page.py          # rewrite the tables between the shortcuts: comments
python3 scripts/shortcuts-page.py --check  # exit 1 if web/shortcuts.html is stale
```

`make site` runs the first before deploying. `ShortcutMapPageTests` (DootCore, part of `make test`) reads `web/shortcuts.html` back and compares every group, key and action with `ShortcutMap.groups(capture: "⌥Space")`, so a stale page, or a change to the map that the script misreads, fails the tests. The page shows the default capture shortcut, `⌥Space`, and "This window" reads "The shortcuts window".

## Deploy: Cloudflare Workers (static assets)

```sh
make site      # regenerates shortcuts.html, then npx wrangler deploy (reads wrangler.jsonc)
```

The same setup as WorkedEnough: a Worker with only static assets (`assets.directory: web`), no Worker script. Wrangler must be signed in once per machine (`npx wrangler login`).

## Custom domain (first deploy, a person does this)

1. `npx wrangler login` with the account that holds the amree.dev zone.
2. `make site`. The `routes` entry (`doot.amree.dev`, `custom_domain: true`) makes Cloudflare create the DNS record and certificate for doot.amree.dev on the first deploy. If it reports the hostname is taken, delete any existing `doot` DNS record on the zone and deploy again.
3. Optionally turn off the workers.dev URL in the dashboard (Workers → doot → Settings → Domains & Routes), as on WorkedEnough.
4. Check, before pasting URLs into App Store Connect:

```sh
for p in / /shortcuts /privacy /support /nope; do curl -sI "https://doot.amree.dev$p" | head -1; done
curl -sI https://doot.amree.dev/ | grep -i content-security-policy
```

Expect 200 for the four pages, 404 for `/nope`, and the CSP from `_headers`. Support mail goes to `support@amree.dev` (Cloudflare Email Routing on amree.dev); the site never shows a personal address.

## Notes

- No analytics, no cookies, no third-party requests: that is why there is no consent banner. Adding any script means adding a banner.
- Register the extensionless URLs (`/privacy`, `/support`) with Apple.
- Shortcuts page: the mockup puts Tasks at the top of the right column; the page uses CSS columns, which keep the map's order and balance the two columns by height.
