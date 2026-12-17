---
name: pr-remediation
description: Drive a PR to a mergeable, green-CI state autonomously - resolve every review thread, fix findings, run tests, verify CI, and report back.
---

Take the PR (from `args`, or the PR on the current branch if none given) and drive it to a mergeable, green-CI state. Loop until done, don't stop after a first pass.

## 1. Scope the work
- `gh pr view` (add `--json number,title,baseRefName,headRefName` as needed) to identify the PR.
- Pull ALL unresolved review threads, human and bot, via `gh api graphql` (REST doesn't expose thread resolution status). Build a checklist before touching anything.
- Only fix what's actually in scope for the threads/findings. If you spot an unrelated bug while in there, list it in the final report instead of fixing it - don't do "while I'm here" changes.

## 2. Branch hygiene first
- Check if the branch is stale vs the base branch (usually master/main). If so, merge base into the branch and re-run schema/type checks before doing anything else - stale branches have been the root cause of CI failures here before, and debugging a stale-branch failure as if it were a real bug wastes time.

## 3. Fix each thread
- Implement the fix.
- Add a regression test that fails before the fix and passes after, where the codebase's test setup makes that practical.
- Run the project's actual test suite and static analysis (phpunit/pest, phpstan, eslint, whatever the repo uses) after each fix - don't batch multiple untested changes together. A prior "safe simplification" that wasn't re-tested broke 3 tests in CI; verify, don't assume.

## 4. Commit and push
- Commit in logical units. Message body follows this repo/user's normal commit style - no filler, no `Co-Authored-By: Claude` trailer.
- Push.

## 5. Reply and resolve
- Reply to each thread in terse, lowercase, Slack-style prose - dropped apostrophes, no corporate phrasing, no exclamation marks. Never use the phrase "good catch" or similar filler praise.
- Explicitly mark each thread resolved via the API (not just replied to) - a past run fixed the underlying bugs but forgot this step.
- Re-query GitHub afterward to confirm resolution status. Don't trust your own memory of what you did - verify against the actual API response.

## 6. CI
- Poll Buildkite (or `gh` checks) until the build reaches a terminal state.
- If something fails, determine whether it's caused by your changes or pre-existing on the base branch. Fix yours. Report pre-existing failures separately - don't try to fix unrelated breakage as part of this loop.

## 7. Stop conditions
Keep going autonomously through all of the above. Only stop and ask if:
- a fix requires a product/business decision, not just an engineering one
- a secret or credential is involved
- you'd need to force-push over someone else's work

## 8. Final report
Give a checklist, not a narrative: threads total / resolved / remaining, tests added, commits made, CI status - each claim paired with the command or query you used to verify it. Mark anything you couldn't verify as UNVERIFIED rather than assuming it worked.
