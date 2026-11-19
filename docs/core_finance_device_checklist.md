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

## Honesty
- [ ] Analysis empty state when no transactions
- [ ] Settings shows “not financial advice” note
