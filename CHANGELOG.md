# Changelog

## 5.0.1.1

- Fixed the mobile `tramway_navbar` menu: when there are more items than fit on the screen, the list now scrolls above the pinned Close button (the menu also uses the dynamic viewport height, so Close is not hidden under the browser UI).

## 5.0.1

- Solid Queue plugin is safe on huge tables: capped and cached status counters, keyset pagination, prefix-only
  search, sampled filter dropdowns, no N+1 on statuses, `statement_timeout` guard, auto-refresh toggle.
- `tramway_navbar` shows the Tramway version at the bottom (`show_version:`).
- Solid Queue plugin: queue names on the Queues tab link to a page with the queue's jobs and a per-job delete.
- The jobs page degrades per section (counters, list, filters) on a database timeout, so it always shows something.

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
