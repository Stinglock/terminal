---
name: button-logic
description: Order, style and word action buttons (submit, cancel, reset, back, secondary actions) on any form, dialog or page footer. Use whenever adding or changing a row of buttons in a UI (Blade, React, Vue, HTML), when the user says "button logic", or when reviewing a UI diff that adds buttons.
---

# Button logic

Follow the common convention (Material, Apple HIG, Atlassian and most web design systems): the primary action goes on the far right, and each action further left is less important. Destructive or reset actions sit apart on the far left.

```
[Start again]                    [Cancel]  [Recalculate]  [Submit job]
 tertiary/link                    ghost     secondary      primary (filled)
```

## Order and style

- **Primary** (e.g. "Submit job"): far right, and the only filled button in the row.
- **Secondary** (e.g. "Recalculate"): next to the primary, outlined. Use it for the step people usually take just before the primary.
- **Cancel**: a ghost button beside the actions, so its visually quiet.
- **Reset / destructive** (e.g. "Start again"): on its own on the far left, as a link or tertiary button, so nobody clicks it when aiming for the primary. If it clears entered data, ask for confirmation first.
- One primary per row. If two actions feel equally important, one of them is really secondary.
- Keep the row wrapping cleanly on narrow screens. The reset action stays left and the action group stays right.

## Wording

- Use sentence case and start with a verb: "Submit job", not "Submit Job" or "OK".
- Use Australian/UK phrasing: "Start again", not "Start over". Avoid "Reset", which is vague.
- Each label says what happens. If Cancel throws away changes, "Discard" or "Cancel job" may be clearer.

## Bootstrap 5 mapping

- Primary: `btn btn-primary`
- Secondary: `btn btn-outline-secondary`
- Ghost cancel: `btn btn-link link-secondary text-decoration-none`
- Tertiary reset: `btn btn-link px-0`, with `onclick="return confirm('...')"` when it loses data
- Layout: `d-flex flex-wrap align-items-center gap-2`, with the reset action first and the rest in a `ms-auto` group
