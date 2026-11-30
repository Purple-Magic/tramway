# Changelog

## 4.1.3

- Require `haml >= 7.5.2`. Haml 7.5.0/7.5.1 (and earlier 7.x releases) fail to parse nested attribute hashes such as
  `%p{ data: { a: 1 } }` when Prism 2.x is installed, which broke every Haml template of the gem
  (e.g. `Tramway::Form::TramwaySelect::AutocompleteInputComponent`) with a `SyntaxError`. Tramway's own templates are
  valid; the bug was in Haml ([haml/haml#1224](https://github.com/haml/haml/issues/1224)).
- Added a spec that compiles every Haml template shipped by the gem with the installed Haml/Prism pair.

### Upgrading

Run `bundle update haml prism` (Prism 1.9.x and 2.x both work with Haml 7.5.2+).
