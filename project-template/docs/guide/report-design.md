# Report design

Read this before planning or building a page. Parts are adapted from Microsoft's skills-for-fabric; see `third-party-notices.md`.

## Plan first

The report builder writes `docs/PAGES.md`, and the user approves it before any page is built. Moving a row in a table is easier than moving a finished visual.

- Start from the page's question in `docs/REQUIREMENTS.md`. Each visual answers part of it. If you can't write that part down, drop the visual.
- Use only measures that exist in the model and passed validation. If one is missing, list it as an open question.
- Never plan a visual, tooltip or drill-through that shows one row per person, or a slicer on a person.
- Ask how small groups should look on the page: hidden, combined, or shown. The test queries leave them out, but measures on a page don't.
- If the audience or the question is unclear, offer two or three concrete page ideas and let the user choose.

## Choose the visual

| The question | Use | Avoid |
|---|---|---|
| How much is it now? | Card, with the period or target beside it | Gauge |
| How does it change over time? | Line chart; column chart for 6 periods or fewer | Smoothed lines, two different axes in one chart |
| Which is highest or lowest? | Bar chart, sorted by value | Unsorted bars, a pie |
| What share is each part? | 100% stacked bar; donut for 5 parts or fewer | Pie with many slices |
| What are the exact numbers? | Table or matrix | A chart with a label on every point |

Bars start at zero. Above 15 groups, filter or group them. Don't put a count and a rate on one axis.

## Lay out the page

Use the page size of the template page. These sizes suit 1280 x 720.

- Everything sits on a grid of 8: `x`, `y`, `width` and `height` are multiples of 8.
- Margins are 24. Leave 16 between related visuals and 24 between groups.
- The title is top left. One to three slicers go to its right, about 160 wide and 56 high, with the style set to Dropdown: a list doesn't fit in that height. With four or more, use a column on the left about 208 wide.
- Keep the title and slicer row free: nothing else starts above its bottom edge.
- The most important visual is top left, below the title.
- At most four cards, and at most eight visuals besides slicers.
- Nothing overlaps or leaves the page. For each pair, check `x + width` and `y + height`.

## Words, color and access

- Titles say what the visual shows, such as "No-show rate by month". **Don't write results in titles, text boxes or alt text.** They go out of date, and they put numbers into Git.
- Alt text names the measure, the grouping and the period.
- Show business names, never `clinic_name` or `Sum of visits`.
- Give a measure the same color on every page. Never rely on color alone: add a label or an icon.
- Contrast is at least 4.5 to 1 for text, and 3 to 1 for bars and lines.
- `tabOrder` follows the reading order: title, slicers, cards, charts, tables.

## Review a page

Claude can't see the page. The user opens each page in Desktop, checks this list and describes what is wrong in words. Don't paste a screenshot of real data into Claude.

- [ ] The title and slicers are fully visible
- [ ] No number or label is cut off or shown as `...`
- [ ] Every chart has bars or lines, and every table has rows
- [ ] No visual shows an error, and nothing overlaps
- [ ] Months are in calendar order, and ranked bars are sorted
- [ ] Each slicer has values, and changing it changes the visuals
- [ ] Totals match the validated numbers
- [ ] Small groups look the way the page plan says
- [ ] With the Tab key, the focus moves in reading order

| What you see | Usual cause |
|---|---|
| The page is missing | Folder name with other characters, or not in `pages.json` |
| Error on a visual | A table, column or measure name that doesn't match the model |
| Empty chart, no error | A field in the wrong slot, or a leftover filter |
| Headers but no rows in a table | A relationship or filter; for a matrix, groups that aren't in `Rows` |
| Bars are there but invisible | Color set without saying which series it is for; use the default color |
| `...` instead of a number | Visual too small for its font |
| A scrollbar in a text box | Text box too low for its font |
| Months in alphabetical order | Missing sort column in the model |

Before saving, clear every slicer and filter selection, or its value goes into Git.
