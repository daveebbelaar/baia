---
name: research
description: Online research for an iPhone app before building it, run as parallel researcher subagents, saved to docs/research/. Use when the user asks what to build, which features matter, how the best apps in a category work, how an iOS API or integration works, or wants a feature comparison.
argument-hint: "<app category or question>"
---

# Research

Research answers three questions before code exists: what the best apps in
the category do, what users love and hate about them, and how iOS lets you
build it. The output feeds `app-brief` and `user-stories`.

## 1. Frame

Write the question in one line, and the decision it informs ("which
features go in version one", "a widget or a Live Activity"). If the user
gave only a category, the question is "what makes the best <category> app
on the iPhone".

The step is done when the question and the decision fit on two lines.

## 2. Fan out

Start one subagent per track, in parallel, with the brief below. Pick the
tracks that fit. Four is typical. Market and Reviews always run. Reviews
covers many apps: give each subagent 3 or 4 apps, or the 600 words run out.

| Track | Finds |
| --- | --- |
| Market | The 5 to 8 best apps in the category, their price model (paid, subscription, free), and headline features |
| Reviews | Per app: what people like and what they dislike, from App Store reviews, Reddit, Hacker News, forums, and "switched from X" posts |
| Features | The full feature list of the 2 or 3 leaders, from docs, changelogs, App Store release notes, and help pages |
| Design | Screens, tab and navigation structure, gestures (swipe actions, long-press menus), widgets, and onboarding of the leaders |
| Platform | The iOS APIs, entitlements, permission prompts, and limits each feature needs: background execution, notifications, widgets, App Intents, HealthKit, and what App Review does not allow |

Subagent brief (fill in the brackets):

```text
Research [track] for a native iPhone app that [one-line idea].
Question: [the question]. Decision it informs: [decision].
Search the web. Prefer primary sources: official docs, changelogs, Apple
developer docs, WWDC sessions, the App Review Guidelines, the app's own
help pages. Use reviews and forums for opinions only. If a source is
blocked, say so and use another (Hacker News, App Store reviews, Reddit).
Do not write any files.
Tag every claim: [V] verified in a source (give the URL), [K] from your
own knowledge, [U] unverified, must be tested.
Return at most 600 words: a findings list, a table where it helps, and
the 3 things that matter most for the decision. No intro, no summary.
```

The step is done when every track returned its findings.

## 3. Merge

Write one file per question: `docs/research/<topic>.md`.

```markdown
# <Topic>

Research for <AppName>. Done <YYYY-MM-DD>.
[V] verified in a source, [K] from knowledge, [U] unverified, test first.

## Findings
- ... [V](url)

## Likes and dislikes
| App | People like | People dislike | Sources |
| --- | --- | --- | --- |
| App A | <3 to 5 points, most mentioned first> | <3 to 5 points> | <urls> |

Patterns: <likes that repeat across apps (must have), dislikes that repeat
(our chance to do better)>

## Feature matrix
| Feature | App A | App B | App C | Version one? |

## Decisions
1. <decision>, because <finding>. Planned test: <test, for a [U] finding>.

## Open questions
- <[U] claim and how to test it>
```

Keep the feature matrix: `user-stories` turns its "Version one?" column
into stories. Every "People like" point maps to a decision or to an
"accepted gap" line in the brief, so nothing loved is dropped by accident.

Check what iOS gives for free before you plan to build it: EventKit for
reminders and calendars, HealthKit for health data, CloudKit for sync,
PhotosPicker for photos. Check what iOS does not allow before you promise
it: an app gets little time in the background, cannot read other apps'
data, and runs only when the system wakes it.

Turn each `[U]` that a decision depends on into a test before you trust
it: a unit test in `Packages/<App>Kit/`, a small probe screen run in the
simulator, or a check in the reference app on the user's iPhone.

The step is done when the file has every section from the template.

## 4. Hand off

Call the Skill tool with `clone` if one app stands out as the reference.
Every App Store app has screenshots `clone` can fetch, and an app on the
user's iPhone can be walked through iPhone Mirroring. If neither works,
link its public help pages and screenshots in the research file instead.
Then call the Skill tool with `app-brief`.

Done when every track returned, the file has a likes and dislikes table
for every app in the market list, a feature matrix, and a decision list,
and every decision cites a `[V]` or a planned test.
