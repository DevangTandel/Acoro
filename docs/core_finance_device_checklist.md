# Core finance device checklist

Manual gate before declaring dogfood / internal builds ready. Listing work stays separate.

## Layout
- [ ] Phone portrait: Home, Transactions, Accounts, Budgets
- [ ] Tablet / iPad: nav rail + two-pane where expected

## Lock
- [ ] Enable biometric / device lock in Settings
- [ ] Background app → lock screen → Unlock
- [ ] If device auth unavailable: Turn off lock escape works

## Backup / restore
- [ ] Create passphrase backup and share/save file
- [ ] Restore with confirm → data replaced
- [ ] Wrong passphrase fails cleanly

## Money loop
- [ ] Primary currency change with existing accounts
- [ ] Transfer same-currency only
- [ ] Cold kill / relaunch after splash
- [ ] FAB with no accounts → Accounts + snackbar hint
- [ ] Recurring expense/income: More details → Repeat; relaunch creates due copies
- [ ] Home Planning & Bills shows upcoming recurring within 7 days
- [ ] OS notification permission; reminder morning of due day
- [ ] Budgets: Copy to next month / Copy from previous month (empty CTA)
- [ ] Unarchive account from Edit; Adjust balance posts ledger correction
- [ ] Settings: dark mode, CSV import, CSV plaintext warning, backup age reminder

## Honesty
- [ ] Analysis empty state when no transactions
- [ ] Settings shows “not financial advice” note
- [ ] No AI / Financial Health / confidence score marketing on Home or Analysis

## P0 trust
- [ ] Restore with wrong passphrase — data unchanged
- [ ] Device TZ ≠ UTC: expense near midnight — same month on Home/Tx/Budgets
- [ ] Browse old month on Transactions → Home budgets unchanged
- [ ] Accounts month delta matches Home net for primary currency
- [ ] Change primary currency — see warning counts when mismatches exist
- [ ] Delete all requires typing DELETE; local backup files purged
