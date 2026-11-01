# BAIA

Agent skills for building native iOS apps. Installed as a Claude Code and
Codex plugin from `.claude-plugin/`, or through `npx skills add`.
`AGENTS.md` at the root is a copy of this file (`.claude/CLAUDE.md`);
keep them identical.

## Layout

- `skills/<stage>/<name>/SKILL.md`, stages in pipeline order: `start`, `plan`,
  `code`, `design`, `ship`.
- References sit next to `SKILL.md` (`recipes.md`, `patterns.md`) and are
  linked relatively. Scripts go in `scripts/`, templates in `template/`.
- `agents/openai.yaml` in every skill: Codex display name and short
  description. A user-invoked skill also sets
  `policy.allow_implicit_invocation: false`.
- `.claude-plugin/plugin.json` lists every shipped skill in `skills`.
- `specs/<app>.md`: build plans for small iPhone apps. Each has Brief, How it
  works, Stories, Gotchas, and a "Done when" line, in that order.
  `specs/README.md` lists them.

## The template contract

Every skill assumes an app made by `new-ios-app`. Keep these names in sync
across skills:

- `project.yml` (XcodeGen) generates `<App>.xcodeproj`, which stays out of
  git. iOS 26, Swift 6, iPhone, main-actor default isolation.
- `App/` the app. `App/UI/Theme.swift` (tokens), `App/UI/Grid.swift`
  (`Space`, 4 pt grid). `App/AppConfig.swift` reads the launch arguments.
- `Packages/<App>Kit/` logic with no UI, tested on the Mac with
  `swift test`.
- `UITests/FlowTests.swift` (end-to-end flows) and
  `UITests/SnapshotTests.swift` (every screen, light and dark).
- `Icon/AppIcon.icon` the app icon, an Icon Composer file.
- Launch arguments: `-APP_STORE memory` (in-memory store), `-APP_SEED 1`
  (sample data), `-APP_TAB <tab>`, `-APP_APPEARANCE light|dark`.
- `tools/sim.sh` picks and boots one simulator, `tools/build.sh` builds
  (`--run` installs and launches), `tools/test.sh` runs unit and UI tests,
  `tools/snap.sh` writes `/tmp/<App>-shots/<screen>-light.png` and
  `-dark.png`, `tools/grid-lint.sh`, `tools/icon_review.sh`,
  `tools/release.sh` archives and uploads to TestFlight.
- Every control has an `accessibilityIdentifier`. UI tests and agents find
  controls by it.
- Build output lives in `~/Library/Developer/<App>/`, never in the repo.

## Writing skills

Follow Matt Pocock's `writing-for-agents` rules:

- The description is a **context pointer**: one short sentence on what it
  is, then "Use when" and one trigger per branch. Front-load the leading
  word.
- Inline what every branch needs. Push what only some branches need into a
  sibling file behind a link.
- Every step ends on a checkable condition. Every skill ends with a
  "Done when" line.
- Prompt the positive. Use a prohibition only as a hard guardrail, next to
  the positive target.
- Cache only what the environment cannot tell the agent: conventions,
  reasons, gotchas from real apps.
- One skill calls another with "Call the Skill tool with `<name>`".
- No em dashes. Plain words, short sentences, active voice.

## Adding a skill

1. Create `skills/<stage>/<name>/SKILL.md` and `agents/openai.yaml`.
2. Add it to `plugin.json` `skills`, the README table, and the router
   (`skills/start/baia/SKILL.md`).
3. Run `claude plugin validate . --strict`.
4. Keep `version` in `plugin.json` at 1.0.0 until the first release. After that, bump it, so installed copies update.
