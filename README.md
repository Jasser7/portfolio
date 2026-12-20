# Jasser Ramadan — portfolio

A single-page portfolio, hand-built in HTML, CSS and JavaScript. No framework, no build
step, no fonts fetched from a third party: it loads in one request and works offline.

- **Two languages, one page.** Arabic (RTL) and English (LTR) from the same markup;
  the toggle rewrites the text, the `lang`/`dir` attributes and the page title, and
  remembers the choice.
- **Real text for search engines.** Every project description and heading is in the
  HTML, with canonical, Open Graph, Twitter card, JSON-LD `Person` schema, sitemap
  and robots.txt.
- **The CV.** The approved CV is served as a PDF (`assets/Jasser-Ramadan-CV.pdf`).
  `cv/` renders the same CV in Arabic and English as a print-ready A4 page: the
  browser's own PDF engine turns it into a text PDF with the fonts embedded
  (Print → Save as PDF), one page in each language.
- **Mobile first.** One column under 720px, two at 720, three at 1000; sticky header,
  reduced-motion support, skip link, visible focus.

## Structure

```
index.html            the page
styles.css            design tokens, layout, print rules
app.js                the language switch
cv/index.html         the bilingual CV, print-ready
assets/fonts/         IBM Plex Sans Arabic (regular, semibold, bold)
assets/og.png         social preview image
assets/favicon.svg    icon
assets/Jasser-Ramadan-CV.pdf
robots.txt, sitemap.xml
```

## Local preview

```
python3 -m http.server 8000
# then open http://localhost:8000/
```

## Deploy

Static files: publish the repository root with GitHub Pages (branch `main`, `/`).
`.nojekyll` is included so the `assets/` folder is served as-is.
