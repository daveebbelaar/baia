# design/KIT.md template

Copy this into `design/KIT.md` and fill every section. Numbers come from
the reference (`design-from-app`) or from the user's choices. The values
below are examples of the format. Write the reason next to any value that
looks odd, so nobody "fixes" it later.

```markdown
# <App> design kit

## Feel
Three words: <calm, precise, warm>. Like <reference app, if any>.
Reference device: <iPhone 17 Pro, 402 x 874 pt>.

## Tokens

### KitPalette
| Name | Hex |
| --- | --- |
| gray50 | #F9FBFC |
| gray900 | #202020 |
| night | #1E1F22 |
| blue600 | #287ABC |

### Meaning
| Token | Light | Dark | Used for |
| --- | --- | --- | --- |
| Ink.text | gray900 | snow | body text |
| Ink.surface | gray50 | night | screen and card background |
| Ink.accent | blue600 | blue600 | selected text, primary buttons, links |
| Ink.selection | blue100 | blue900 | selected row fill |

### Metric
| Token | Value | Why |
| --- | --- | --- |
| rowHeight | 52 | measured |
| controlHeight | 48 | measured; never under 44 |
| inset | 16 | screen margin, same as a system List |
| radius | 12 | measured on the cards |

### KitMotion
| Token | Curve | Used for |
| --- | --- | --- |
| press | spring 0.25 s, bounce 0.2 | buttons and cards while pressed |
| check | snappy 0.2 s | checkbox fill |

## Type
| Role | Font | Size at default | Scales with | Weight | Used for |
| --- | --- | --- | --- | --- | --- |
| title | system | 28 | .title | bold | screen titles |
| body | system | 17 | .body | regular | task titles |
| meta | system | 13 | .footnote | regular | dates, counts |

## Icons
Source: <SF Symbols / drawn shapes / open set and its license>.
Size <20>, weight or stroke <regular / 1.5>, filled when selected: <yes/no>.

## Screen
Navigation bar: <system with large title / custom header, height 52>.
Tab bar: <system / custom, 4 tabs, icon 24 over a meta label>.
Screen margin <16>. Sheets: <system, detents .medium and .large>.

## Parts

### List row
Anatomy: checkbox 24 in a 44 hit area, gap 12, title (body role),
optional meta line, divider from the title's leading edge.
Size: min height 52, inset 16.
| State | Fill | Text | Check |
| --- | --- | --- | --- |
| rest | none | text | ring 40% text |
| pressed | selection 50% | text | ring 40% text |
| selected | selection | accent | ring accent |
| disabled | none, 40% | text | ring 40% text |

### Primary button
Anatomy: label (labelStrong role), optional leading icon.
Size: min height 48, horizontal padding 16, radius 12.
| State | Fill | Text |
| --- | --- | --- |
| rest | accent | onAccent |
| pressed | accent 80%, scale 0.97 | onAccent |
| disabled | accent, 40% | onAccent |

### <next part>
...
```
