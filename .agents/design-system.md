## Tramway Design System

Full rules: [docs/users/tramway_design_system.md](../docs/users/tramway_design_system.md). Read it before UI work.

- Use `--tramway-*` tokens and `tramway-*` primitives; do not hardcode colors, spacing, radii or font sizes.
- On every page header (`.tramway-page-header__top`) the primary action (e.g. `New` on an index) is on the opposite
  side of the title on all viewports. Never stack it under the title, not even on mobile.
- Every input of one type uses the same `tramway-form__*` primitive and must look identical to the TimeMagic inputs.
- Design mobile-first; table → list swaps are CSS-only.
