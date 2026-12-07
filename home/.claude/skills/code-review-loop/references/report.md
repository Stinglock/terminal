# Report (Phase 2)

Open with one line: the number of findings at each severity, the passes run, whether discovery converged, and the baseline test status.

## With the ReportFindings tool

If a `ReportFindings` tool is available, use it: it renders real cards. Make one call with the findings sorted most severe first, and `level` set to the session's effort. It takes up to 32; list any overflow in a short table after it. Fill the fields like this:
- `file`, `line`, `category`
- `short_summary`: `[F-7 HIGH] unchecked upload path`
- `summary`: the problem, then the suggested fix; for performance findings the numbers, for runtime or dependency findings the CVE IDs and first fixed version, and any extra locations from the variant search
- `failure_scenario`: the "breaks when" line
- `severity`: `important` for critical, high and medium; `nit` for low and nit
- `verdict`: `CONFIRMED`, or `PLAUSIBLE` for "likely"

Print the findings once: the cards replace the text version.

## Without it

Markdown cards, most severe first, grouped by file within each severity:

```
---
**F-7** · 🟠 HIGH · security · confirmed
`src/api/upload.py:88` (also `src/api/avatar.py:40`)
**problem** the filename from the request is joined into the save path unchecked
**breaks when** a filename of `../../app/config.py` overwrites app code
**fix** resolve the path, reject anything outside UPLOAD_DIR, add a test
**effort** S
---
```

🔴 critical, 🟠 high, 🟡 medium, 🔵 low, ⚪ the combined nits card. Past about 25 cards, put the remaining low findings in a compact table with their IDs.

Extra lines:
- performance cards: **measured**, with the before number, the spread and the expected gain (`GET /orders: 1.9s median of 5 (±0.1s), 41 queries → 2, est. 0.2s`)
- runtime and dependency cards: **advisory**, with the CVE IDs, the affected range, the first fixed version and a link
- chain cards: **chain**, naming the findings it links

## After the cards

1. **Already done**: safe autofix changes, if that mode was on, so the user can veto them.
2. **Coverage**: files read in full out of the total, and what was skipped and why.
3. **Saved questions.** With AskUserQuestion, up to 4 per call, the ones that change the most first, the rest as a numbered list. Otherwise a numbered list with the assumption made for each.
4. **How to reply**, for example:
   > reply with `approve all high+`, `approve 1,3,7`, `skip 4`, `7: fix it but keep the old function name`, or `fix everything`
