---
name: review-menu
description: "Review chooser: when the user asks for a review without saying which kind (\"review this\", \"can you review it\", \"do a review\"), ask which review to run before starting any review skill. Skip it when they already named one: deep, full, high or feature review → /code-review-loop; a PR, branch or diff → /code-review; a /command they typed."
---

# Review menu

The user asked for a review without saying which one. Ask, then run the one they pick.

1. **Pick the recommendation.** Run `git status --short` and `git log --oneline @{u}..HEAD 2>/dev/null | head -5`.
   - uncommitted changes or unpushed commits → recommend `/code-review`
   - a clean tree → recommend `/code-review-loop` (the feature option, when shown and the branch has commits past its base)
2. **Ask** with one AskUserQuestion call: `header: "Review"`, `question: "Which review should I run?"`, single select, the recommended option first with " (Recommended)" on its label, each option with its preview:

   - only if `cat ~/.config/code-review-loop/scope 2>/dev/null` prints `feature`: label `/code-review-loop feature`, description "~5-10x tokens · deep loop over your branch's changes and the code around them; report first", and run it as `code-review-loop` with args `feature`
     preview:
     ```
     /code-review-loop — feature mode (default here)
     scope:   your branch vs the default branch,
              plus callers, callees and their tests
     passes:  7 lenses + adversarial, each finding
              put through a disprove step
     covers:  bugs, security, perf, tests, rules,
              in your lines; old code only where
              your change makes it worse
     edits:   only after you approve the cards
     pushes:  no
     tokens:  ~5-10x a /code-review
     ```
   - label `/code-review-loop` (`/code-review-loop whole repo` when the feature option is shown, run with args `whole repo`), description "~20-50x tokens · deep audit of the whole repo; report first, fixes only what you approve"
     preview:
     ```
     /code-review-loop — deep / full / high review
     scope:   whole repo or app
     passes:  7 lenses + adversarial, each finding
              put through a disprove step
     covers:  bugs, security + live CVEs, perf
              (measured), tests, project rules
     edits:   only after you approve the cards
     pushes:  no
     time:    long; suggests an effort level first
     tokens:  ~20-50x a /code-review; grows with repo
              size and effort (xhigh ≈ 2x high)
     ```
   - label `/code-review`, description "~1x tokens (base) · bugs in your current changes, a PR or a branch; report only"
     preview:
     ```
     /code-review — the change in front of you
     scope:   current diff, or a PR / branch / path
     covers:  correctness bugs, verified findings
     edits:   no (add --fix to apply them)
     pushes:  no
     time:    minutes
     tokens:  1x (the base); ~2-3x at high/max
     levels:  low … max; `ultra` = cloud, billed
     ```
   - only if `~/.claude/skills/project-review/` exists (it is not on every machine): label `/project-review`, description "~10-20x tokens · hands-off: fixes, docs and plan synced, then commits, pushes and deploys"
     preview:
     ```
     /project-review — hands-off project pass
     scope:   whole project + docs, plan, website,
              GitHub
     covers:  tests, flows, code read, drift
     edits:   yes, without asking
     pushes:  YES — commits, pushes, deploys,
              publishes releases
     time:    long
     tokens:  ~10-20x; more if it runs the emulator
     ```
   - label `/security-review`, description "~1x tokens · security check of your branch against the default branch"
     preview:
     ```
     /security-review — security of your changes
     scope:   branch diff vs origin's default
     covers:  injection, auth, data exposure
     edits:   no
     pushes:  no
     time:    minutes
     tokens:  ~1x
     ```

   Token figures are rough, relative to a `/code-review` of a typical diff, and scale with the size of what is reviewed.

   The tool adds "Other" itself: free text there can name `/simplify` (clean up changed code, applies fixes), `/code-review ultra` (cloud, billed: the user must type it), or a target such as a PR number.
3. **Run the pick** with the Skill tool: `code-review-loop`, `code-review`, `project-review` or `security-review`, passing any target or level the user gave. For `/code-review ultra`, tell the user to type it, since only they can start a billed cloud review.
