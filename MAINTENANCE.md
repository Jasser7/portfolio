# Maintenance notes

This site is plain static HTML, CSS and JavaScript on GitHub Pages. No build step.

## How the app count is kept in sync

When a published app gets a card, these move together in `index.html` and `en/index.html`:

- hero lede and the stats block (apps published, of them in Flutter)
- section heading
- meta description, `og:description`, `twitter:description` (Arabic page writes the number as a word, e.g. «واحد وعشرين»; English page writes "Twenty-one")
- the Arabic JSON-LD `ItemList` (`numberOfItems` and each `ListItem` position) — it must stay valid JSON
- both copies of the marquee
- two real screenshots in `assets/shots/`, named `shot-<slug>-m.webp` (390 wide phone) and `shot-<slug>-d.webp` (desktop)

## House rules for the pages

- Arabic page RTL, English page LTR
- Arabic numerals on the Arabic page, Western numerals on the English page, figures wrapped in `.num`
- the phone number appears only inside the WhatsApp link, never as visible text
- the CV file is `cv.pdf`

## Direction

- As of 21 December the site stops growing by small apps: the portfolio already carries 21, and the next effort goes into «محفوظ» and into making existing apps deeper rather than adding more counters and trackers.
- حاسبة السعرات (#20) and متابع مياه (#21) were the last small apps added.
- الروشتة (roshtha-ai) is off the site until it opens on his phone; the card, the marquee entries and the screenshots are kept so it can go back quickly. Do not show it as available before that.

## Open items

- BoneScan, DentaScan and Roshtha load Firebase from gstatic.com (external scripts)
- aqary-real-estate-crm and arabity-demo are live but not listed on this site yet
