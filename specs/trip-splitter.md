# Trip splitter

Log who paid for what on a trip, see who owes whom, settle up with the fewest payments, and share the summary with the group. Replaces: Splitwise, Tricount.

## Brief

```markdown
# Split

A shared expenses log for one trip at a time: add the people, add every cost
with who paid and who it was for, and see the fewest payments that settle
everything. For the one person in the group who keeps the tab, without making
everyone else install an app.

## Replaces
Splitwise, Tricount, a spreadsheet after the holiday

## Main jobs
1. Make a trip with the people on it and the currency.
2. Add an expense: what it was, how much, who paid, and who it is split between.
3. See each person's balance and the fewest payments to settle up, then share that summary.

## Data
- Trip: name, currency code, created.
- Person: trip, name, order.
- Expense: trip, title, amount in minor units (cents), date, payer, is a settle-up payment.
- Share: expense, person, amount in minor units.

## Shape
Tab bar with Trips and Settings. A trip opens to Expenses and Balances, picked
with a segmented control. iPhone, iOS 26 or later, portrait. Local data
(SwiftData). Works offline. No accounts.

## Outside the app
Share sheet (ShareLink) for the settle-up summary.

## Reaches the phone
Simulator now, TestFlight later.

## Reference
Tricount, for the balances screen. No assets or words copied.

## Look
Native iOS 26, teal accent. Amounts in monospaced digits; money owed in the
system red, money to receive in the system green, with a word next to each so
color is never the only signal.

## Not in version one
- Unequal splits (by amount, by shares, by percent)
- More than one currency per trip
- Receipt photos
- Other people editing the same trip
```

## How it works

| Part | API | Permission or entitlement |
| --- | --- | --- |
| Trips, people, expenses, shares | SwiftData `@Model`: `Trip`, `Person`, `Expense`, `Share` | None |
| Amount field | `TextField(value:format: .currency(code:))` with `Decimal` | None |
| Minor unit digits per currency | `NumberFormatter` with `.currency` style and `currencyCode`, read `maximumFractionDigits` | None |
| Currency picker | `Locale.current.currency` as the default, then a short list of common ISO codes | None |
| Share the summary | `ShareLink(item: summaryText, subject: Text(trip.name))` | None |
| Display | `Int.formatted(.currency(code:))` on the converted amount, with a locale passed in | None |

Recipes: [share sheet](../skills/code/ios-integrations/recipes.md#share-sheet).

Main types in `Packages/SplitKit/`, all unit tested:

- `Money`: an `Int` of minor units and a currency code. `init(decimal:currency:)`, `decimal`, `formatted(locale:)`.
- `Split.equal(_ amount: Int, among people: [PersonID]) -> [PersonID: Int]`.
- `Balances.net(expenses: [ExpenseInput]) -> [PersonID: Int]`: paid minus owed, per person.
- `Settle.payments(_ balances: [PersonID: Int]) -> [Payment]`, `Payment(from:to:amount:)`.
- `Summary.text(trip:people:total:payments:locale:) -> String`.

Main types in `App/`:

- `TripStore`: `addTrip`, `addExpense(title:amount:payer:among:)` (computes the shares with `Split.equal` and saves them), `recordPayment(_:)`, `delete`. Each calls `context.save()`.
- `TripView`: the segmented Expenses and Balances screen.

Behaviors that matter:

- **Money is an integer.** Store minor units (cents) as `Int`. Convert from the `Decimal` the field gives once, on save: `amount x 10^digits`, rounded. Never store a `Double`.
- **Equal split, to the cent.** `amount / n` each, and the remainder cents go one each to the first people in trip order. $10.00 among Anna, Ben, and Cara is 3.34, 3.33, 3.33. The shares always add up to the amount.
- **Balance.** For each person: what they paid minus the sum of their shares. All balances add up to 0.
- **Fewest payments.** Split people with a non-zero balance into the largest number of groups that each sum to 0 (a dynamic program over subsets). A group of k people settles in k - 1 payments, so total payments = people with a non-zero balance minus the number of groups. Inside a group, match the largest debtor with the largest creditor until everyone is at 0. Ties break by trip order, so the result is the same every time.
- **Size limit.** The subset search is exact for up to 15 people with a non-zero balance. Above that, use the greedy match alone, which never needs more than n - 1 payments.
- **Settle up.** Each suggested payment has a "Mark as Paid" button. It adds an expense flagged as a payment: the payer is the debtor and the one share is the creditor. Balances update, and payments do not count in the trip total.
- **Summary.** Trip name, total spent, each person's balance, then one line per payment: "Ben pays Anna $150.00". Plain text, so it pastes into any group chat.

## Stories

```markdown
# Split stories

Checks: `[unit]` SplitKit test, `[ui]` FlowTests, `[snap]` a SnapshotTests
screen in light and dark, `[manual]` try it on a phone.

## M1 Core loop

### S-001 Make a trip
As the user, I make a trip with a name, a currency, and the people on it.
Screens: trips-empty, trip-editor
Acceptance:
- [snap] The empty Trips tab says what the app does and shows "New Trip".
- [ui] Tap New Trip, type "Lisbon", pick EUR, add Anna, Ben, and Cara, Save: "Lisbon" shows with "3 people".
- [ui] Save stays off until the trip has a name and two people.
UX: The editor is a sheet: name, currency (defaults to the phone's region), and a list of names with an Add Person field at the bottom.
Status: todo

### S-002 Add an expense split between everyone
As the user, I add "Dinner", 90.00, paid by Anna, and it is split between all three.
Screens: trip-expenses, expense-editor
Depends: S-001
Acceptance:
- [ui] In "Lisbon", tap +, type "Dinner" and 90, pick Anna as payer, Save: "Dinner" shows with "Anna paid €90.00".
- [unit] `Split.equal(9000, among: 3 people)` gives 3000 each.
- [unit] `Split.equal(1000, among: 3 people)` gives 334, 333, 333 and adds up to 1000.
- [ui] Data survives a relaunch: "Dinner" is still there after the app restarts.
UX: Payer defaults to the last payer used. Everyone is selected under "Split between" by default.
Status: todo

### S-003 Split an expense between some people
As the user, I add "Taxi", 30.00, paid by Ben, split between Ben and Cara only.
Screens: expense-editor
Depends: S-002
Acceptance:
- [ui] Unchecking Anna under "Split between" and saving shows "Taxi" with "Ben paid €30.00, for 2 people".
- [ui] Save stays off when nobody is selected.
- [unit] Anna's share of "Taxi" is 0.
Status: todo

### S-004 See the expenses and the total
As the user, I see every expense on the trip, newest first, and the total spent.
Screens: trip-expenses
Depends: S-002
Acceptance:
- [snap] Each row shows the title, who paid, the date, and the amount; the header shows "Total €120.00".
- [ui] Swiping an expense left deletes it, and the total updates.
Status: todo

### S-005 See each person's balance
As the user, I switch to Balances and see who is up and who is down.
Screens: trip-balances
Depends: S-003
Acceptance:
- [unit] After Dinner (Anna paid 90 for 3) and Taxi (Ben paid 30 for Ben and Cara): Anna +60.00, Ben -15.00, Cara -45.00, and the sum is 0.
- [snap] Each person shows "gets back €60.00" in green or "owes €45.00" in red.
Status: todo

### S-006 See the fewest payments to settle up
As the user, I see the list of payments that settles everyone.
Screens: trip-balances
Depends: S-005
Acceptance:
- [unit] Anna +60, Ben -15, Cara -45: two payments, Ben pays Anna 15 and Cara pays Anna 45.
- [unit] Balances +4, +3, -3, -2, -2 settle in 3 payments; a plain greedy match needs 4.
- [unit] All balances 0 gives no payments; n people with non-zero balances never need more than n - 1 payments.
- [unit] The same balances always give the same payments, in the same order.
- [snap] Under "Settle up", one row per payment: "Ben pays Anna €15.00" with a Mark as Paid button.
Status: todo

### S-007 Mark a payment as paid
As the user, I tap Mark as Paid after Ben sends Anna the money, and the balances update.
Screens: trip-balances
Depends: S-006
Acceptance:
- [ui] Tapping Mark as Paid on "Ben pays Anna €15.00" removes that row and shows Ben at €0.00.
- [unit] A payment expense changes balances but not the trip total.
- [snap] The payment shows in Expenses with a different symbol and "Ben paid Anna".
Status: todo

### S-008 Share the summary
As the user, I tap Share on Balances and send the summary to the group chat.
Depends: S-006
Acceptance:
- [unit] With locale en_US and the S-005 trip in USD, the summary is exactly: "Lisbon\nTotal spent: $120.00\n\nAnna gets back $60.00\nBen owes $15.00\nCara owes $45.00\n\nTo settle up:\nBen pays Anna $15.00\nCara pays Anna $45.00".
- [ui] Tapping Share opens the share sheet.
- [manual] Sharing to Messages pastes the summary as plain text.
Status: todo

### S-009 Edit an expense
As the user, I fix the amount of an expense I typed wrong.
Screens: expense-editor
Depends: S-002
Acceptance:
- [ui] Tapping "Dinner", changing 90 to 96, and saving shows €96.00 and updates the balances.
- [unit] Editing an expense replaces its shares; the old shares are deleted.
Status: todo

## M2 Organize

### S-010 Keep more than one trip
As the user, I see all my trips, newest first, and archive the ones that are settled.
Screens: trips
Depends: S-001
Acceptance:
- [snap] Trip rows show the name, the people count, the total, and "Settled" when every balance is 0.
- [ui] Swiping a trip and tapping Archive moves it to an Archived section.
Status: todo

### S-011 Add a person later
As the user, I add Dan to a trip that already has expenses.
Depends: S-001
Acceptance:
- [ui] Adding Dan in the trip editor shows him on Balances at €0.00.
- [unit] Earlier expenses keep their shares; Dan is only in expenses added after.
Status: todo

## Later
- Split by amounts, shares, or percent
- Expenses in another currency with an exchange rate
- Receipt photos
- Export as CSV

## Dropped
- Accounts, invites, a shared online trip: the person who keeps the tab shares the summary.
- Payment links and in-app payments.
```

## Gotchas

- `Double` money drifts: 0.1 + 0.2 is not 0.3, and a balance of -0.0000001 shows as a payment of €0.00. Store `Int` minor units and convert only at the field and the display.
- Not every currency has cents. JPY has 0 digits and some currencies have 3. Read the digit count for the trip's currency from a `NumberFormatter` with `.currency` style once, and use it for every conversion.
- An equal split that rounds each share loses or invents a cent. Give the remainder cents to the first people in a stable order, and test that the shares add up to the amount.
- The simulator follows the Mac's region. On a Dutch Mac, "90,00" is what the field expects, and a UI test typing "90.00" gets 9000. Pin `-AppleLanguages (en) -AppleLocale en_US` in UI tests and pass `locale:` into the summary and every formatter in the Kit.
- The greedy "largest debtor pays largest creditor" match is what most apps do, but it is not always the fewest payments: +4, +3, -3, -2, -2 takes 4 payments with greedy and 3 with the group search. Keep that case as a unit test.
- The exact search is exponential. Above 15 people with a non-zero balance, fall back to greedy, or the Balances screen hangs.
- Many-to-many links are where SwiftData gets fiddly. A `Share` model (expense, person, amount) avoids one, and leaves room for unequal splits later.
- Deleting a person who paid or shared in an expense breaks every balance. Only allow deleting a person with no expenses; otherwise offer rename.
- `ShareLink` with a plain `String` works in the simulator, but there is no Messages app to send to. Check the share target on a device.

Done when a fresh install makes a "Lisbon" trip with three people, adds Dinner and Taxi with an equal and a partial split, shows balances that add up to zero, suggests the fewest payments, marks one as paid, shares the summary as plain text, keeps everything after a relaunch, and `tools/test.sh` passes.
