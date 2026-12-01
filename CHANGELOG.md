# Changelog

## 5.0.0.2

- The label following (or wrapping) a checkbox inside a `tramway-form` card shows a pointer cursor too.

- Every checkbox inside a `tramway-form` card (including a plain `check_box_tag`) gets the TimeMagic checkbox look.

- `tramway_form_for` wraps its content in the `tramway-form` card itself (TimeMagic form layout), so host forms need no
  extra markup. Opt out with `card: false`; forms with their own `class:`, `html: { class: }` or `horizontal:` are not
  wrapped.
- The `tramway-datetime-picker` controller registers itself when the host exposes `window.Stimulus`; no manual
  `application.register` is needed (the installer still adds it).

- `date_field` / `datetime_field` render the TimeMagic calendar popover (hidden field + `tramway-datetimepicker`), with
  a new `DatetimePicker` Stimulus controller (`tramway-datetime-picker`, registered by `tramway:install`). The native
  browser date inputs are no longer used.
- `check_box` is a native `appearance: none` checkbox in one label with its text, pixel-identical to TimeMagic. The
  `ui--checkbox` button markup is gone (the `UiCheckbox` controller stays exported but is not needed).
- `tramway_form_for` fields are `.tramway-form__field-label` + `.tramway-form__control` rows (TimeMagic layout, label
  column 11rem); new `icon:` option adds a label icon, new `check_label:` option for checkboxes.

## 5.0.0.1

- **`config.navbar`** (`title`, `icon`, `title_link`, `font_awesome_url`): sets the navbar brand in
  `config/initializers/tramway.rb`. `icon` (Font Awesome 6 classes) replaces the first-letter tile. Explicit
  `tramway_navbar title:/icon:/title_link:` options take priority.
- Tramway's layout no longer hardcodes the title; it uses `config.navbar.title` (fallback `'Tramway'`).
- Font Awesome 6 is linked by Tramway's layout (`tramway_font_awesome_stylesheet`), so `fa-solid ...` entity and brand
  icons render out of the box. `tramway:install` adds the helper to the host layout and creates the initializer.
- Forms use the TimeMagic row layout: label on the left, control and hint on the right, hairlines between fields, card
  limited to `--tramway-content-width-md`; hand-written forms can use the same `tramway-form__*` classes.
- Decorator hook `index_header_actions`: renders buttons in the index header opposite the title (for entities whose
  create page is handled by the host app), instead of misusing `index_header_content`.
- Selects show a pointer cursor (not-allowed when disabled), like in TimeMagic.
- Form inputs match the TimeMagic design system exactly; page-header actions stay opposite the title on mobile.

## 5.0.0

### Breaking (visual)

- **The default look is now the TimeMagic design system** for every component: buttons, badges, flash, forms (all
  inputs, the checkbox, `tramway_select`, rich text), tables, pagination, navbar, grid cards, title, tooltip, chat and the
  scaffolded entity pages.
- **The `theme` configuration option was removed with no replacement**, together with `Tramway::BaseComponent#tramway_theme`
  and `#theme_classes`. There is no way to get the old look back. A leftover `config.theme = ...` raises `NoMethodError`:
  delete the line.
- Presentation classes changed (for example `bg-zinc-950`, `bg-green-900/30`, `rounded-md` were replaced by
  `tramway-*` classes). Host code or specs that assert the old Tailwind classes need updating.

### Public API

Helpers, options, `type:`/`color:`/`size:` values, data attributes, ids, Stimulus controllers and submitted params are
unchanged. `type: :submit` renders the solid green submit button; `love`, `compassion` and `fear` map to the primary,
secondary and warning variants.

### Upgrade notes

1. Run `bin/rails g tramway:install` again (or add `@import "../builds/tailwind/tramway";` after
   `@import "tailwindcss";` in `app/assets/tailwind/application.css`).
2. Run `bin/rails tailwindcss:build`.
3. Remove `config.theme = ...` from `config/initializers/tramway.rb` if you set it.
4. You may delete the `.tramway-scrollbar` block the old installer copied into `application.css`; it now ships with Tramway.
5. Override any `--tramway-*` token in your own CSS to adapt the look.

### Added

- `--tramway-*` design tokens and `tramway-*` primitives (see `docs/users/tramway_design.md`).
- Styleguide page in the dummy app (`/styleguide`).

### Changed

- The Tailwind safelist no longer carries color utilities.

## 4.1.3

- Require `haml >= 7.5.2`. Haml 7.5.0/7.5.1 (and earlier 7.x releases) fail to parse nested attribute hashes such as
  `%p{ data: { a: 1 } }` when Prism 2.x is installed, which broke every Haml template of the gem
  (e.g. `Tramway::Form::TramwaySelect::AutocompleteInputComponent`) with a `SyntaxError`. Tramway's own templates are
  valid; the bug was in Haml ([haml/haml#1224](https://github.com/haml/haml/issues/1224)).
- Added a spec that compiles every Haml template shipped by the gem with the installed Haml/Prism pair.

### Upgrading

Run `bundle update haml prism` (Prism 1.9.x and 2.x both work with Haml 7.5.2+).
