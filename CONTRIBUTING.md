# Contributing to dotwowaddons

Start with the [setup instructions](README.md#develop) and [project conventions](AGENTS.md). The same review expectations apply to human and agent-assisted changes.

## Pick one player problem

Search existing issues first. For a bug, include a small reproduction. For a feature, describe the player's decision, data available at that point and expected result. Discuss changes to saved data, public commands or shared tooling early.

## Make the change easy to review

Keep one independently testable change per pull request. If a change spans several layers, explain which behavior to follow first. For example, a pricing change can start with a failing fixture, then the calculation, then how the panel displays it. Explain new dependencies and the behavior when they are missing.

## Validate

1. Add a regression case for a bug. Record whether it failed on the original code. Use pure Lua tests for rules and simulated WoW globals for event handling.
2. Run a focused suite, for example `make test ADDON=goldmaker SUITE=panel`. Run `make format ADDON=goldmaker` and `make ci`. Check the full add-on so references across TOC files are visible.
3. For UI changes, include a screenshot or recording if available. Identify the renderer, client build, language, UI scale and optional add-ons. Check empty, populated and incomplete data, then close and reopen the window. Say which checks remain.
4. For changed packager behavior, inspect the archive. It should contain one installable folder with no test fixtures, editor files or credentials.

## Document the result

Update the player guide when a command, setting or workflow changes. Record durable decisions, evidence and trade-offs in the relevant add-on's docs. Include migration or rollback instructions for changes to saved data.

Use the [PR template](.github/pull_request_template.md) to explain the impact, verification and risks. Remove names, chat, tokens and account details from shared examples. Describe agent-assisted work accurately and review it before submitting. See [contributors](CONTRIBUTORS.md) for attribution.
