---
layout: home

hero:
  name: "Kona"
  text: "CLI Framework for Luau Runtimes"
  actions:
    - theme: brand
      text: Quick Start
      link: /guide/quick-start
    - theme: alt
      text: API Reference
      link: /api-reference

features:
  - title: Type-Safe by Design
    details: Define arguments and options once and get full static type inference inside action handlers under --!strict—no manual type casts required.
  - title: Batteries-Included DX
    details: Ship polished CLIs fast with nested subcommands, validation, typo suggestions, TUI components, interactive prompts, and shell completions out of the box.
  - title: Runtime-Agnostic & Testable
    details: Powered by a clean RuntimeAdapter abstraction that runs natively on Lute, extends easily to Lune, and supports zero-process testing with MockAdapter.