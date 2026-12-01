1. Run `lefthook run pre-commit` before finishing of every task. In case it returns an error, fix it and run the command again until it returns no errors.
2. Change README.md file for every task when it is needed. It should contain a description of changed or added functionality, and instructions on how to use it if needed.
3. Run `bundle exec appraisal rails-8.1 bundle exec rspec` to check that all tests are passing. If there are any failing tests, fix them and run the command again until all tests are passing. Do not run tests without appraisal.
4. Everytime you use tailwind classes, make sure there are present inside the config/tailwind.config.js file.
5. Do not use `rubocop:disable` or `rubocop:enable` comments to silence offenses. Fix the underlying code, split methods or classes when needed, and keep the linters green without bypasses.
6. Commit every time you change something (after `lefthook run pre-commit` and the test suite pass). Create a new commit per logical change instead of batching unrelated changes together.

## Additional agent instructions

Further topic-specific instructions live under `.agents/`:

- [.agents/create-instruction.md](.agents/create-instruction.md) — how to add or update agent instructions in this repo.
- [.agents/documentation.md](.agents/documentation.md) — keep README.md scoped to user-facing usage; move implementation details to docs/users/.
- [.agents/infra-dependent-features.md](.agents/infra-dependent-features.md) — infra-dependent features must fail with clear, actionable errors.
- [.agents/releases.md](.agents/releases.md) — how to create a GitHub release and format its description.
- [.agents/plugin-fixes.md](.agents/plugin-fixes.md) — Tramway is a Rails plugin; fix bugs reported from a host app inside this gem, not in the consuming app.
- [.agents/design-system.md](.agents/design-system.md) — UI rules: tokens, primitives, page header (primary action opposite the title).
