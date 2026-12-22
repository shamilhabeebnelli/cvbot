# cvbot

A Telegram bot that turns a few answers into a CV that applicant tracking systems can read. It is written in moss, so the bot, the PDF writer and the Word writer are all the same language.

Send `/new` and answer the questions, or send `/old` and paste the CV you already have. The bot sends back a PDF and a DOCX of the same CV.

## What the files look like

- One column, plain headings: Summary, Experience, Education, Skills, Projects.
- No tables, no text boxes, no images, no headers or footers.
- Real selectable text, not a picture of text.
- One page when the content fits. The layout steps down a size ladder until it does, and only then allows a second page.

The PDF is written by `cv/pdf.moss`: catalog, page tree, three Helvetica base fonts for Latin text, Noto Sans Malayalam embedded as a Type0 composite font for everything else, one content stream per page, a real cross reference table. The DOCX is written by `cv/docx.moss` and `cv/zip.moss`: a stored entry ZIP assembled byte by byte, with the CRC32 computed in moss.

## Malayalam and other scripts

A CV can be written in Malayalam, in English, or in both at once, including inside one line.

- `fonts/NotoSansMalayalam-Regular.ttf` is embedded whole, not subsetted, with its own metadata intact. It is under the SIL Open Font License, and the licence is next to it in `fonts/`.
- The font goes in as a Type0 font with `/Encoding /Identity-H`, a CIDFontType2 descendant, `/CIDToGIDMap /Identity`, a `/W` widths array taken from the font's own `hmtx` table, a `FontDescriptor` with the font file, and a `/ToUnicode` CMap. The text stays real, selectable, extractable text.
- Line breaking measures Malayalam with the font's own advances, never with a character count, because one visible letter can be several code points.
- The pre-base vowel signs (െ േ ൈ) and the first half of the two-part signs (ൊ ോ ൌ) are moved in front of their consonant cluster at drawing time, and the two-part signs are split into their two glyphs, so the page reads the way a Malayalam reader expects.
- Every Malayalam line is wrapped in a marked content span whose `/ActualText` is the line in its original logical order, so extraction gives back the characters in the order they were typed even though the glyphs are drawn in visual order.
- The font stream is written as hex text, so the whole PDF is plain ASCII. That is why the bot can send it down the same text path it always used.

What it does not do: there is no GSUB or GPOS pass, so consonant conjuncts are not joined into single ligatures. ക്ക, ച്ച, ന്റ, ഞ്ച and the rest are drawn as consonant, visible virama, consonant. It is legible and it extracts correctly, but a shaper would draw them as one joined letter. Reph and the other above-base substitutions are not applied either. The DOCX is unaffected: Word does its own shaping.

## Commands

| Command | What it does |
| --- | --- |
| `/new` | build a CV from the questions |
| `/old` | rebuild the CV you already have |
| `/skip` | leave this question out |
| `/done` | finish the list you are on |
| `/finish` | build the CV now |
| `/cancel` | start again |
| `/help` | the short version |

A job line takes three parts separated by bars: `Sales Executive | Metro Electronics | Mar 2021 - Present`. Bullets go in one message, one line per point.

## Tailoring to a job

Paste a job description, or send the job link, before the build. The bot:

- puts the skills the description names first, ordered by where the description names them;
- tells you which of your skills it matched;
- tells you which words the description uses that your CV does not.

It never writes a claim into the CV that you did not give it. The gap list is advice for you, not text for the file.

## Reading a CV you already have

Send the file and the bot rebuilds it. It reads:

- a Word file (.docx): the archive is opened part by part, the document part is inflated and the paragraph markup is turned back into lines;
- plain text (.txt, .md, .csv);
- a PDF whose text is stored as plain strings in the content streams.

A PDF that draws its text through subset fonts with hex encoded strings does not come out yet: the extractor has no font map step, so it finds no text and says so instead of guessing. The answer there is to paste the text, which costs nothing and gives the same result.

## Scanned CVs and photographs

A CV that is a scan, or a photo taken with a phone, still becomes an ATS CV. When a PDF has no text layer, or a JPEG or PNG arrives, `cv/ocr.moss` rasterises it and reads it with tesseract, then hands the text to the same rebuild path as any other file.

- A PDF with no text layer is drawn to PNG at 300 dpi with poppler's `pdftoppm`, up to 5 pages, and stops after 60 seconds.
- A photo goes straight to tesseract, at the resolution Telegram keeps.
- The page is read with the English model first, page segmentation 3; when that comes back short the same page is read again with segmentation 6 and the longer reading wins. This matters: a shadowed photo lost half its text under segmentation 3 while still reporting 92 percent confidence.
- Malayalam is not read automatically: a pure Malayalam scan falls to the English model and comes back poor. The Malayalam model is in `cv/ocr.moss` as `read_image(path, "mal", "3", budget)` and is tested directly, but no automatic pass uses it yet, because on a dense Latin page it doubled the time.
- Nothing is guessed. The bot refuses with a plain reason when the mean word confidence is under 60, when fewer than 25 words come back, or when there is no text at all. It says what to do instead: a sharper photo, the text pasted in a message, or /new.

Measured on a 1-page CV: a text PDF 0.5 s, a scan 5.2 s, a photographed page 2.5 s, a blank page refused in 2.1 s, a Malayalam scan 5.4 s. Expect about twice that on a small shared container.

## Running it

You need Node 20 or newer and a checkout of moss that carries the bytes builtins, the `run` builtin and gives test cases a host with file access (commit `baffd84`).

```
git clone https://github.com/shamilhabeebnelli/moss.git ../moss
cd ../moss && git checkout baffd84
cd ../cvbot
BOT_TOKEN=123:abc node ../moss/bin/moss.js bot/main.moss
```

The image pulls moss as a tarball at a pinned commit, so no registry and no git are needed: an `ARG MOSS_SHA`, one `wget | tar` into `/app/moss`, an `apk` layer for tesseract and poppler, the app files, and `CMD ["node", "/app/moss/bin/moss.js", "bot/main.moss"]`. Bumping moss means changing that one sha. moss also builds a toolchain image on GHCR; cvbot does not use it yet. The app stays at `/app/cvbot` and not at `/app`, on purpose: `bot/chat.moss` imports `../../moss/lib/telegram.moss`, which only resolves when the app sits beside the toolchain's `/app/moss`. Do not tidy that back to `COPY . .`. The OCR packages add 67 MB installed and 28 MB to download on top of the base image: `tesseract-ocr`, `tesseract-ocr-data-eng` (22 MB of it), `tesseract-ocr-data-mal` (5.7 MB) and `poppler-utils`, sharing cairo, freetype, tiff and libpng with each other.

The bot uses the Telegram Bot API, so a token from @BotFather is the only credential. Sessions live in a file, and so does the update offset, so a restart neither loses the answers nor takes the same document twice.

## Tests

```
node ../moss/bin/moss.js test test
```

76 cases: the CRC32 against known values, the ZIP structure, the PDF objects and cross reference offsets, word wrapping, accent folding, the text parser, the tailoring order, the layout checks, the zip reader and the PDF text extractor, a character map that points outside Unicode, the Malayalam font, the glyph reordering and the round trip of a Malayalam CV through the reader, the update book that keeps one document to one acknowledgement, a scanned PDF, a photographed page, a blank page and a Malayalam scan through OCR, and the whole question flow from the first question to a built file.

Every fixture in `test/fixtures` is synthetic: invented names and contact details, made by us, so no real person's CV is in this public repository. Do not add a real document here for any reason.

The OCR cases need `tesseract-ocr`, `tesseract-ocr-data-eng`, `tesseract-ocr-data-mal` and `poppler-utils`; CI installs them.

`tools/emit.moss` builds the sample CV from `tools/sample.moss` and prints it, which is how the sample files in `samples/` were made.

## Layout

```
bot/    the Telegram bot: polling, delivery, the question flow
cv/     the CV model, the parser, the tailoring, the two writers, the layout checks
fonts/  the embedded Malayalam font and its licence
test/   the moss test cases
tools/  the sample CV and the emit script
samples/ the sample output
```

## Licence

Fork and use, with the terms in LICENSE. It runs on moss, which is GPL-3.0.
