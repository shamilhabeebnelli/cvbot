# cvbot

A Telegram bot that turns a few answers into a CV that applicant tracking systems can read. It is written in moss, so the bot, the PDF writer and the Word writer are all the same language.

Send `/new` and answer the questions, or send `/old` and paste the CV you already have. The bot sends back a PDF and a DOCX of the same CV.

## What the files look like

- One column, plain headings: Summary, Experience, Education, Skills, Projects.
- No tables, no text boxes, no images, no headers or footers.
- Real selectable text, not a picture of text.
- One page when the content fits. The layout steps down a size ladder until it does, and only then allows a second page.

The PDF is written by `cv/pdf.moss`: catalog, page tree, three base 14 Helvetica fonts, one content stream per page, a real cross reference table. The DOCX is written by `cv/docx.moss` and `cv/zip.moss`: a stored entry ZIP assembled byte by byte, with the CRC32 computed in moss.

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

## Running it

You need Node 20 or newer and a checkout of moss that carries the bytes builtins (commit `897a0fa`, branch `bytes`).

```
git clone https://github.com/shamilhabeebnelli/moss.git ../moss
cd ../moss && git checkout 897a0fa1955db951bc80ce09766c89c5bebe0798
cd ../cvbot
BOT_TOKEN=123:abc node ../moss/bin/moss.js bot/main.moss
```

The bot uses the Telegram Bot API, so a token from @BotFather is the only credential. Sessions live in memory, so a restart starts everyone at the greeting.

## Tests

```
node ../moss/bin/moss.js test test
```

42 cases: the CRC32 against known values, the ZIP structure, the PDF objects and cross reference offsets, word wrapping, accent folding, the text parser, the tailoring order, the layout checks, the zip reader and the PDF text extractor, and the whole question flow from the first question to a built file.

`tools/emit.moss` builds the sample CV from `tools/sample.moss` and prints it, which is how the sample files in `samples/` were made.

## Layout

```
bot/    the Telegram bot: polling, delivery, the question flow
cv/     the CV model, the parser, the tailoring, the two writers, the layout checks
test/   the moss test cases
tools/  the sample CV and the emit script
samples/ the sample output
```

## Licence

Fork and use, with the terms in LICENSE. It runs on moss, which is GPL-3.0.
