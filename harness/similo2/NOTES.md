# similo2 — the Similo authors' own code as a healer

Runs the original `WidgetLocator` code (Nass et al., replication package `github.com/michelnass/Similo2`) inside this
harness, with the same CLI shape as `harness/similo.js`. Extraction and scoring are the authors' methods, compiled
from their unmodified sources. Everything below was read from the code or observed in the smoke test.

## Provenance

- Clone: `~/.cache/releasepair/similo2/Similo2`, commit `743ddede7df92814ddc3fb7f96e09bdb508e285a`. The repository has no licence file, so
  nothing of theirs is copied into `harness/`: sources, `javascript.js` and `json-simple-1.1.1.jar` are referenced by path
  (`env.sh`), and compiled classes go to `~/.cache/releasepair/similo2/build/`.
- `build.sh` refuses to build if the clone is not at that commit or if the three files below differ from the commit.
  It writes the hashes to `~/.cache/releasepair/similo2/build/PROVENANCE.txt`.

| file (under `WidgetLocator/`) | sha256 |
|---|---|
| `widgetlocator/Locator.java` | `1ead8246e97a9bdc6890eeda371ab141ed72a9c018ff948fdcefcc656d627db0` |
| `widgetlocator/WidgetLocator.java` | `51a1ca6cb27e6026a216c4d932927fdfde95b826298782c476e52229418098ad` |
| `javascript.js` | `a2031d4394747e3da8054141455d0e7928a2f772e2f1dfee73a9403e707d0000` |
| `bin/json-simple-1.1.1.jar` | `108045c9675ebf6d6ec4d8dcc331693f9b944ac7c87de52dccff2c55e8dfa6f1` |

## Build and run

```
harness/similo2/build.sh
harness/similo2/run.sh <scenarios.json> <A> <B> <out.json> [login.json]
```

- Login file can also be given as env `LOGIN` (same JSON as `similo.js`: `path,userSel,passSel,user,pass`).
- Env overrides (`env.sh`): `JAVA_HOME` (default `/opt/homebrew/opt/openjdk@21`), `SIMILO2_REPO`, `SIMILO2_SRC`,
  `SIMILO2_BUILD`, `SIMILO2_COMMIT`, `CHROMEDRIVER`. Runtime: `SIMILO2_WAIT_MS` (settle time after page load, default
  4500 as in `similo.js`), `SIMILO2_WINDOW` (default `1280,900`).
- Toolchain used: JDK 21.0.13, Maven 3.10.3 (dependency resolution only), Selenium 4.25.0 (same version as
  `harness/harness/pom.xml`), Chrome and chromedriver 159.0.8154.60. Selenium logs "Unable to find CDP implementation
  matching 159"; that is a warning about DevTools bindings, which are not used.
- `run.sh` starts the JVM in `~/.cache/releasepair/similo2/build/work/`, because the authors' code reads `javascript.js`, `apps/` and
  `bin/drivers/chromedriver.exe` relative to the current directory. `build.sh` creates that directory with a symlink to
  the clone's `javascript.js`, an empty `apps/`, and a symlink named `chromedriver.exe` to the real chromedriver.

## What the runner does per scenario

1. Two headless Chrome sessions, one for A and one for B (separate cookie jars, like the two contexts in `similo.js`).
   Optional sign-in on each. A page is loaded once per side and reused for consecutive scenarios with the same `page`.
2. On A: authors' `getLocators()` extracts every candidate element. The scenario's element is found with
   `getElementById` / `querySelector`; its XPath is computed with the authors' `getXPath()`; the extracted `Locator`
   with that `xpath` becomes the target (the rule in the authors' `getLocatorForElement()`).
3. On B: authors' `getLocators()` extracts the candidates.
4. Authors' `similo(target, candidates)` scores every candidate and returns the best one.
5. The returned candidate is re-located in B's DOM by its XPath to read `outerHTML` and the harness fingerprint
   (`capture.js` via `executeScript`, the same call as `RunReal.java`).

## Output record

Same core fields as `similo.js` (`id, page, locator, status, before_fp, before_html, healed, after_fp, after_html,
similo_score, similo_second, candidates`; HTML truncated to 1500 characters), plus:

- `before_xpath`, `after_xpath` — authors' `getXPath()` of the element; `after_tag`; `after_text` (innerText, else value, else placeholder, 200 chars).
- `similo_target`, `similo_best` — the 14 property values the authors' code stored for the target and the returned candidate, plus `x,y,width,height`.
- `similo_score` — score of the returned candidate; `similo_second` — score of the second entry in the authors' sorted list.
- `similo_best_unpruned`, `similo_second_unpruned`, `similo_ties_at_best` — authors' `calcSimilarityScore()` called
  directly on every candidate. `similo()` skips a candidate whose maximum attainable score is not above the best so
  far and leaves its score at 0, so `similo_second` can understate the true runner-up; the unpruned values do not have that gap.
- `locator_still_matches_on_B`, `same_as_locator_on_B` — whether the original locator still finds an element on B and whether it is the returned one.
- `status`: `ok`, `not_found_on_A`, `error`, or `target_not_extracted_by_similo` (the element exists on A but is not in
  the authors' extracted list: tag outside their set, hidden, or integer width/height of 0; `healed` is false). All 260
  scenarios in the 21 `scenarios_*.json` files present on 2026-12-16 have tags inside the authors' set.
- No threshold: as in the authors' code, the top candidate is always returned, so `healed` is true whenever B has at least one candidate.

## Adaptations

No source file of the authors is patched. Every deviation from running their program as shipped:

1. **Constructor arguments `{"1","0"}`.** The only constructor runs the authors' experiment (`locateWebElements()`).
   With first index 1 and end index 0 the app loop runs zero times; the constructor still starts one default
   (visible) ChromeDriver and quits it immediately. Needs `apps/` to exist and `bin/drivers/chromedriver.exe` to be a
   working driver, hence the work directory. Cannot change a score. Consequence: a Chrome window flashes at start-up,
   and the runner will not start on a machine with no display.
2. **Reflection on private members**: field `webDriver` (set to the runner's A or B session before each
   `getLocators()` call); methods `similo`, `calcSimilarityScore`, `loadTextFile`; read-only access to `LOCATORS` and
   `elementsToExtract`. No value is changed other than `webDriver`. Cannot change a score.
3. **Browser driver**: Selenium 4.25.0 from Maven Central and Chrome 159 instead of the bundled
   `selenium-server-4.4.0.jar`; headless, window 1280x900. Not scoring code, but geometry (x, y, width, height) comes from the
   browser, so scores are specific to this browser/window like any run.
4. **Target selection without `getAllLocatorsForElement()`.** The authors' `getLocatorForElement()` picks the entry of
   `getLocators()` whose `xpath` equals the target XPath and then adds `ide`, `robula`, `montoto` values. The runner
   does the same pick itself and skips the second step (ROBULA+ enumerates attribute power sets and can run for
   minutes). Those three keys are not in `LOCATORS`, so no score changes. The XPath is lower-cased before comparison
   because the authors' `addMetadata()` stores all values lower-cased.
5. **One extraction per page per side**, reused for all scenarios on that page (the authors re-extract A for each
   target and extract B once). Same page state, so no score change unless the page mutates between scenarios.
6. **Fresh document-order copy of the candidate list for each `similo()` call.** `similo()` sorts its argument in
   place; the authors reuse one list, so their tie order depends on earlier targets. Can change which candidate is
   returned only when two candidates tie within 0.001; never changes a score. `similo_ties_at_best` flags those cases.
7. **Start URLs and ground truth** come from the scenarios file instead of the authors' hard-coded Wayback URLs and
   `apps/*/N.properties`; waits are 4.5 s instead of 20 s / 10 s. The authors' XPath/ID/IDE/ROBULA+/Montoto baseline loops are not run.
8. **Re-locating the returned element** for `after_html`/`after_fp` is runner code (authors' `getXPath()` compared
   lower-cased over the authors' tag set). Reporting only.

## Differences between the authors' code and `harness/similo.js`

Weights are identical (1.5 for tag, id, name, visible text, neighbour text; 0.5 for the other nine). The rest:

| aspect | authors (`WidgetLocator.java`, `javascript.js`) | `harness/similo.js` |
|---|---|---|
| Candidate tags | `input,textarea,button,select,a,h1,h2,h3,h4,h5,li,span,div,p,th,tr,td,label,svg` | adds `h6`, `img`; has no `tr` |
| Visibility filter | `visibility != hidden` and rect height != 0; then width and height truncated to int must be > 0 | width > 0 and height > 0 (float); `visibility` not hidden, `display` not none |
| **Location** | Weight 0.5 and function `max(100 - int(dist), 0)/100` exist, but no code ever stores a `location` value, so the term is always 0 and is not counted in the max score. Reachable maximum is 11.5 of 12. | Active: `0.5 * max(0, 1 - d/100)` on page coordinates |
| Area | `int(w)*int(h)`; similarity `(max - abs(diff)) * 100 / max` in integer arithmetic (= min/max floored to 0.01) | `min/max` of float areas |
| Shape | `int(w)*100/int(h)` (integer), same integer similarity | `min/max` of float `w/h` |
| String similarity (class, href, alt, xpath, idxpath, visible text) | values lower-cased at extraction; 0 if either empty; Levenshtein on strings with all non-alphanumeric characters removed, divided by the longer original length, integer percent (floored to 0.01) | case-sensitive, raw strings cut to 200 chars, `1 - lev/maxlen`, no flooring |
| Visible text | `textContent` only if trimmed length is 3..50 and it has no newline or tab; otherwise `value`; otherwise `placeholder`; lower-cased | `innerText`, else `value`, else `placeholder`; first 200 chars; any length |
| Neighbour text: who is a neighbour | other extracted candidates whose box intersects the element's box grown by 50 px, neighbour height <= 100; none at all if the element is taller than 100 px or wider than 600 px | any visible candidate with text <= 60 chars within 50 px, the element itself included; no size limits; first 60 distinct words |
| Neighbour text: similarity | sum of lengths of target words that equal, or are a prefix/suffix of (or have as prefix/suffix), a candidate word, divided by the larger total word-character count, capped at 1 | exact common words / larger word count |
| class / name / href / alt source | DOM properties `className`, `name`, `href`, `alt` (so `href` is the absolute URL including host and port, and SVG `className` is not a string and is dropped) | attributes via `getAttribute` (raw `href`) |
| idxpath | anchors at the nearest ancestor whose id is the first with that id: `//*[@id='x']/...` | anchors at the nearest ancestor with any id: `//*[@id="x"]/...` |
| xpath for SVG nodes | `*[local-name() = "svg"][n]` | `svg[n]` |
| is_button | `button`; `input` of type button/submit/reset; `a` whose class contains `btn` | same, but `a` matches `/btn|button/i` |
| Coordinates | x = rect.left (no scrollX), y = rect.top + scrollY, truncated to int | x + scrollX, y + scrollY, float |
| Selection | 20 threads, max-score pruning, sort on `int(score*1000)`; ties within 0.001 keep list order; always returns the first | first candidate in document order with the strictly highest score |
| Threshold | none | none |

Observed in the smoke test, following from the `href` row: with A and B on different ports the `href` similarity of an
unchanged link is below 1 (the port digits differ).

## Environment differences from `similo.js` runs

- Headless Chrome with `--window-size=1280,900` gives a 1280x757 viewport (printed as `VIEWPORT` at start); `similo.js`
  uses a 1280x900 Playwright viewport. `SIMILO2_WINDOW=1280,1043` gave 1280x900 on this machine.
- Browser is the installed Chrome 159 rather than Playwright's bundled Chromium.

## Smoke test (2026-12-16)

Two static pages served on 127.0.0.1:3911 (old) and :3912 (new); ids of a button, an input and a link changed, the
button and link also changed position, a banner was added. Result: all three returned the intended element
(scores 6.635, 7.935, 6.775; runner-up 5.035, 5.21, 5.36; 12 candidates), a fourth scenario with a non-existent id gave
`not_found_on_A`, fingerprints captured on both sides. Not tested: a real application pair, and the login path.
