# Tramway Design System

Architecture and day-to-day rules for Tramway's UI. Ported from the TimeMagic design system and adapted to a gem:
Tramway ships the tokens, the `tramway-*` classes and the ViewComponents, and host apps consume them.
For the type/variant mapping and file layout see [tramway_design.md](tramway_design.md).

## Stack reality

- Views are server-rendered (HAML/ERB). No SPA framework, no React, no Node bundler is required of the host.
- Interactivity is Hotwire (Turbo + Stimulus). Prefer CSS over JavaScript wherever possible.
- Components are `view_component`s built on `Tramway::BaseComponent` (option declarations, no imposed markup).
- CSS is `tailwindcss-rails` (Tailwind v4, CSS-first). Tramway's styles are plain CSS in `@layer components`, so any
  Tailwind utility passed via `class:` still wins.
- shadcn/ui is a React library and is not installed. It is only a reference for component anatomy and accessible
  states; patterns are reimplemented as `tramway-*` CSS plus ViewComponents.

## Layers

```
Design tokens (--tramway-* CSS custom properties)
        |
tramway-* CSS classes / Tramway:: ViewComponents
        |
Host application views
```

Views compose Tramway components and `tramway-*` classes instead of long chains of raw utilities. Raw utilities are
fine inside a `tramway-*` class definition or a component template.

## Tokens

All tokens live in `app/assets/tailwind/tramway/tokens.css`, prefixed `--tramway-`: color (bg, surface, border, text,
accent, status), radius, typography roles, control heights (`sm` 2rem, `md` 2.5rem, `lg` 2.75rem), motion, shadows.
Dark is the only theme. A host app re-themes by overriding tokens on `:root`
(e.g. `:root { --tramway-color-accent: var(--color-violet-500); }`), never by editing component markup.

Before adding a hex value, spacing or font size, check the tokens. If it is missing and reusable, add a token.
Do not hardcode colors, radii or font sizes in templates.

## Typography roles

`tramway-text-*` classes: `display`, `page-title`, `section-title`, `card-title`, `body`, `body-sm`, `label`,
`metadata`, `caption`. Use them instead of styling headings ad hoc.

## Page header: the primary action is always on the opposite side of the title

On every page header (`.tramway-page-header__top`) — an entities index with its `New` button, a show page with its
actions, any custom page — the title group is on the **left** and the primary action(s) are on the **right**, on every
viewport. The action must **never** wrap or stack under the title, not even on mobile. The container is
`justify-content: space-between`; the title may shrink and wrap (`min-width: 0`), the actions container does not
(`flex: none`). Do not add a mobile `flex-direction: column` to the header.

```haml
.tramway-page-header__top
  = tramway_title { 'Events' }
  = component 'tramway/actions_buttons_container' do
    = tramway_button text: 'New', path: new_event_path, type: :primary
```

"Back to X" navigation follows the same rule: a small secondary `tramway_button` that is a sibling of the title inside
the header, landing top-right — not a text link under the title.

## Press feedback

Every clickable control (buttons, the form submit/cancel pair, icon buttons) confirms a press on `:active` with
`transform: scale(0.97)` (smaller icon buttons use `0.95`) using `--tramway-duration-fast`/`--tramway-ease-standard`,
reset to `none` under `prefers-reduced-motion: reduce`. New interactive controls must follow the same pattern.

## Cursor affordance

Buttons and links show a pointer cursor (`not-allowed` when disabled). This is enforced globally in `base.css` for
`a[href]`, `button`, `[type=button|submit|reset]` and `[role=button]`. Only add `cursor: pointer` by hand for
non-standard elements or roles.

## Tooltips

Use `Tramway::TooltipComponent` / the `tramway-tooltip` primitive for icon-only controls that need an accessible
label. Do not build a second tooltip pattern.

## Forms

`tramway_form_for` renders fields through `Tramway::Form::*` components, which emit one `tramway-form__*` primitive per
control type, so every input of the same type looks identical everywhere. The input styles are identical to the
TimeMagic ones (surface fill, `--tramway-radius-md`, 1px border, accent focus ring with a 1px offset, hover on
`--tramway-color-border-strong`, danger border for `aria-invalid`, 0.6 opacity when disabled).

| Control | Class |
|---|---|
| text-like / date / time / number | `tramway-form__input` (`--sm`, `--lg` modifiers) |
| select | `tramway-form__select` |
| textarea | `tramway-form__textarea` |
| checkbox | native `input.tramway-form__check-input` inside `label.tramway-form__check` (text in `tramway-form__check-label`) |
| date / datetime | `Tramway::Form::DatetimePickerComponent`: hidden field + `tramway-datetimepicker` popover |
| field label | `.tramway-form__field-label` (optional `.tramway-form__label-icon` + label) |
| control column | `.tramway-form__control` (input + hint/error) |
| file | `tramway-form__file-button` |
| label / hint / error | `tramway-form__label`, `tramway-form__hint`, `tramway-form__error` |
| submit / cancel | a matched `tramway_button` pair inside `tramway-form__actions` |

Layout: inside a `.tramway-form` card (max width `--tramway-content-width-md`) each `.tramway-form__field` is a row,
the label on the left and the control with its hint/error on the right (stacked on mobile), rows separated by a hairline,
exactly like the TimeMagic form. `tramway_form_for` fields get this automatically. For a hand-written form (plain
`form_with`), wrap it in `.tramway-form`, one `.tramway-form__field` per control (a `.tramway-form__label` first), and
put `tramway-form__input|select|textarea` on the tags, with the actions in `.tramway-form__actions`.

Date and datetime fields are the TimeMagic picker, never the native browser widget: a hidden field carrying the real
value (same name/id) plus a `tramway-form__input`-styled trigger that opens a calendar through the native Popover API
(outside click, Escape and top-layer stacking come from the platform). `DatetimePicker` in `@tramway/tramway` builds the
calendar, hour/minute selects, Today/Clear/Done and keeps the hidden field and the trigger text in sync. Register it as
`tramway-datetime-picker` (the installer does). Do not build a second date picker.

Rules:

- Never hand-roll a differently styled input; extend the primitive instead.
- Show the error when present and the hint otherwise, never both. Wire `aria-invalid`/`aria-describedby`.
- Submit is the form's one focal action (solid green, `type: :submit`); cancel shares its box model but is neutral.
- Any date/time or searchable select in a host app should reuse Tramway's field components rather than a bespoke one.

## Tables and lists

- A `tramway-data-table` goes directly inside its section as a sibling of the section header, never nested in a
  `tramway-card`. Reserve cards for forms and grouped attributes, not for every section.
- Plan the small-screen presentation up front: collapse extra columns on mobile, or render a purpose-built list
  alongside the table and swap them with CSS only (no JS).
- Clickable rows (row-link overlay, stretched link, wrapping `<a>`) change background on hover using
  `var(--tramway-color-surface-raised)`. Rows that are not clickable show no hover effect.
- Inline entity icons share one presentation (sizing, centering, no tile, no corner radius), matching the navbar item
  icon.

## Pagination

Pagination uses the windowed style (first/last page, a window around the current page, `…` gaps), never a flat list of
every page. Wrap a paginated list in a Turbo Frame so paging swaps only the list, with no controller changes.

## Mobile-first

Design touch targets, navigation and table → list presentation for small screens first, then polish desktop. Keep
header actions on the same row as the title (see above).

## Adding or changing UI in Tramway

1. Check the tokens, `app/assets/tailwind/tramway/components/*.css` and `app/components/tramway/` first.
2. Reuse an existing primitive; add a new one only when a pattern is reused in at least two places.
3. Put raw utilities only inside primitive definitions or component templates.
4. Add or extend a spec (see `spec/dummy` and its `/styleguide` page, the visual test bench).
5. Rebuild the committed Tailwind output when classes change.
