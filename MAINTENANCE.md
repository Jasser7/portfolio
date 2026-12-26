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

- As of 21 December the site stops growing by small apps: the portfolio already carries 25, and the next effort goes into «محفوظ» and into making existing apps deeper rather than adding more counters and trackers. Listing an app that is already published and verified is not a new small app.
- حاسبة السعرات (#20) and متابع مياه (#21) were the last small apps added.
- الروشتة (roshtha-ai) went back on the site on 21 December as #22, after it was verified opening on his phone and in a fresh Android Chrome profile. Its card, marquee entry and screenshots come from that verified build.
- عقاري (aqary-real-estate-crm) went on as #23 on 21 December, after it was opened on its live URL at phone and desktop width. Its screenshots are real captures of the live build.
- عربيتي (arabity-demo) went on as #24 on 21 December, after its live build was opened at phone and desktop width. Its own account screen says the account is optional: without one the app runs locally, with one the data syncs across devices and web reminders are delivered. The card says that; it does not claim the app is device-only.
- فتحي العقارية (fathy-real-estate) went on as #25 on 21 December, after its live page was opened at phone and desktop width: 17 images with none broken, 3 forms, a WhatsApp line and two model-viewer AR tours. Its screenshots are real captures of the live page.

## Open items

- BoneScan and DentaScan write each scan's result (class probabilities and confidence, never the image) to Firestore in the Firebase project `jasser-medical-apps`, under an anonymous uid. Their cards say so. The Firebase SDK files are served from each app's own `vendor/` folder, not gstatic; the only gstatic requests are Flutter's canvaskit engine and its fonts.
- dentascan-ai `lib/main.dart:24` had the Arabic title «بونزكان» in the source. Fixed on 21 December (commit 36fe519); the deployed build already read دنتاسكان and the page title DentaScan AI, so no rebuild was needed.

- 2026-12-25: 15 Flutter apps added (#26-40: 5 simple, 5 medium, 5 hard) at Jasser request, each with web demo in `apps/<slug>/`, Flutter source in `apps/<slug>/flutter/`, and labelled SVG design previews in `assets/shots/shot-<slug>-{m,d}.svg`. Count is now 40.
- 2026-12-26: 10 advanced Flutter apps added (#41-50, first «مساعد ذكي» smart-assistant) at Jasser request, same demo/source/labelled-preview pattern. Count is now 50 (37 Flutter). Hero copy rewritten in a confident professional tone (AR+EN).
