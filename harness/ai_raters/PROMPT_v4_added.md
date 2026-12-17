# Labelling task (AI rater)

You are one of several independent AI raters in an empirical software engineering study. Read the file
`harness/ai_raters/rows_v4_added.jsonl` in full (367 lines, one JSON object per line). Do not read any other file
in this repository: other files contain earlier labels, tool scores and verdicts, and seeing them would
invalidate your ratings.

Each row shows the ORIGINAL element that a test locator matched on an older release of a web application,
and the element that a self-healing tool RETURNED on the newer release after the locator stopped matching.
The tool is not named.

For every row give:

1. `label`, one of:
   - `same`: a test step that clicked or typed into the original would do the same thing on the returned element.
   - `different`: the returned element does something else (another action, another record or item, another
     field, or a menu that only contains the action).
   - `unclear`: the HTML is not enough to decide. Say why in the note.
   Reworded labels with the same action are `same`. A child element of the right control (for example the
   text inside the right link) is `same`. The same kind of control for a different item (another theme,
   another photo) is `different`.
2. `kind`, your best reading of what changed between releases, one of:
   `attribute_renamed`, `label_reworded`, `moved`, `removed`, `component_replaced`, `content_changed`, `other`.
3. `note`: at most 12 words, no commas.

Judge each row on its own from the HTML shown. Do not guess which tool produced it. Label all 367 rows;
do not skip, sample or summarise.

## Output format

Your final message must be exactly one fenced code block containing CSV with this header and one line per
row, in row order, 367 data lines:

```
row,label,kind,note
n001,same,attribute_renamed,same input new test id
```
