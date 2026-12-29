# Portfolio — Jasser Ramadan

My portfolio site: fifty-seven published works (44 built with Flutter), each with a short description, the stack, a link to the live version and a link to the code. Screenshots come from the apps themselves; design previews are labelled as such.

- **Arabic (default):** https://jasser7.github.io/portfolio/
- **English URL:** https://jasser7.github.io/portfolio/en/ (redirects to the Arabic portfolio above, the canonical version)
- **CV (Arabic page):** https://jasser7.github.io/portfolio/cv/
- **CV (PDF):** https://jasser7.github.io/portfolio/cv.pdf

Static HTML, CSS and a little JavaScript. No framework, no build step, no trackers. The fonts are self-hosted, and the screenshots are WebP.

## Structure

```
index.html          Arabic page (RTL)
en/index.html       English page (LTR)
cv/index.html       Arabic CV page
cv.pdf              CV as a PDF
styles.css          all styling
app.js              scroll reveal, lightbox, mobile menu
assets/fonts/       IBM Plex Sans Arabic (woff2)
assets/shots/       app screenshots, mobile and desktop
assets/og.png       social preview image
```

Published with GitHub Pages from the `main` branch.

## Added 2026-12-25

Fifteen Flutter apps (5 simple, 5 medium, 5 hard) live under `apps/<slug>/` with a working web demo at `apps/<slug>/index.html` and Flutter/Dart source in `apps/<slug>/flutter/`. Card previews for these are labelled design previews (SVG), not screenshots.

## Added 2026-12-26

Ten advanced Flutter apps (#41-50, led by «مساعد ذكي» / smart-assistant) under `apps/<slug>/`, same pattern: working web demo, Flutter source, labelled SVG design previews.
