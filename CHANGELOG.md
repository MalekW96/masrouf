# Changelog

## 5.10.0.0 — 2027-01-02
- Sign in with a code, without a password, between Masrouf, I Got This and Storage Inventory in any direction. The app that wants to sign in shows a QR code and an 8-character code; an app that is already signed in scans or types it (Settings, Sign in another app), sees who is asking, and approves
- The session travels encrypted through a short-lived record; the key comes from the code, which never goes to the server. Codes work once and for 5 minutes. Only an account with a confirmed email can approve, and the app offers to send the confirmation email
- Scanning uses the live camera in the web, iPhone and Windows versions and a photo of the code in the Android app
- Email and password still work

## 5.9.0.0 — 2027-01-01
- AI filling: reads Arabic, Lebanese dialect, Arabizi, French and English, printed or handwritten, with Arabic digits. Fills shop, location, date, amount, currency, category, items, account and a short description, and names the fields it wasn't sure of. Reuses the spelling of shops you already have. Typed values are never replaced
- Without a Claude API key the form offers a one-step setup, then reads the receipt straight away. "Fill in with AI" re-reads a photo at any time; "Fill in from this description" works from typed text
- The AI gets the straightened photo in its own colours at up to 2400 px (was the filtered copy at 1600). Model claude-sonnet-5-6, with room for it to think before answering
- Scan filter rewritten: even light, noise removed without losing Arabic dots, white paper, coloured stamps kept. Scans are kept at 2200 px (was 1400)
- Paper edges found by crispness instead of brightness, so shadows no longer cut off part of the receipt
- Right-to-left text in the form and lists; search ignores Arabic spelling variants and digit style

## 5.8.0.0 — 2027-01-01
- One account for Masrouf, I Got This and Storage Inventory: Masrouf now uses the shared Firebase project (storageinventory-fd8ca), in its own folder users/<uid>/docs. The former project masrouf-16004 had no accounts
- Signing in (not only creating an account) can bring this device's data along. Expenses are added; the account's budget and My money win unless they are empty; reviewed weeks and own categories are combined
- A device-only account can move into an existing shared account
- "Delete account" became "Erase Masrouf data": it clears Masrouf on all devices and leaves the sign-in and the other apps alone

## 5.7.0.0 — 2027-01-01
- Computer layout (960 px and wider) redesigned as desktop software: neutral flat surfaces, system font, side bar with account status, sticky toolbar with search, bell and New expense
- New Expenses screen (computer only): full table with search, date/category/payment/project filters, "Needs details", sortable columns and a running total. Expense lists elsewhere are tables too
- Overview, Weeks and Analytics use a main column and a side column; Settings has a section list; sheets are centred dialogs with a two-column expense form
- Shortcuts: Ctrl+N, Ctrl+F, Ctrl+S, Ctrl+1–6, Esc (asks before discarding typed changes). Drop or paste an image to add a receipt, or to attach it to the open expense
- Phone layout unchanged

## 5.6.3.0 — 2027-01-01
- Desktop layout: side menu buttons no longer stretch to fill the window height; selected item uses the same soft green as the phone
- Windows installer now contains both x64 and arm64 builds and installs the one that matches the PC

## 5.6.2.0 — 2027-01-01
- Attachments: a single "+ Add Attachment" button replaces Receipt / Items / Screen / Other. Every attachment opens crop & scan, with "Use as is" to skip it. Older attachments keep their labels

## 5.6.1.0 — 2027-01-01
- "What / where" split into two fields, Shop and Location. Location is back in the expense list, AI reading and CSV (locations saved before 5.6.0.0 reappear) but is optional: it never counts as a missing detail

## 5.6.0.0 — 2027-01-01
- Category dropdown has "New category…": custom categories are saved in settings (customCats / customProjCats), synced, and offered to AI photo reading. Settings → Your categories removes them; expenses using a removed category keep it
- Location removed from the form, the missing-details check, the expense list, AI reading and the CSV. Locations already saved stay in the data and backups

## 5.5.1.0 — 2027-01-01
- Year-end report is now gated on finishing the old year: every week of that year must be marked submitted before the PDF can be downloaded (target: 3 January). The banner and sheet show what is left (unsubmitted weeks, purchases missing details) with buttons to review week by week, fix the first incomplete purchase, mark all remaining weeks submitted in one tap, or "create the report anyway"
- Notifications: 2 and 3 January remind you to finish the year while it is unfinished; once it is all submitted the 2 January notification says the report is ready
- The clean budget still starts only after the PDF has been downloaded; the old year's receipts are always kept

## 5.5.0.0 — 2027-01-01
- Year-end report: from 1–7 January the app (home banner, bell, and a notification on 2 January if notifications are on) says your previous year's PDF report is ready. Four pages with charts: year at a glance, month by month vs. budget, categories and payment methods, highlights (biggest purchases, most visited, weekday pattern, projects)
- After downloading, "Start <year> with a clean budget": freezes the old year's budgets, clears the default budget and AI suggestions for the new year. No receipts are deleted
- Settings → Year-end report: create the report for any year that has data
- New `shareFile` bridge command (Android, iOS, Windows) to save/share the PDF. The Android app needs the new APK for this; iPhone web and browsers use the share sheet or a normal download

## 5.4.4.0 — 2026-12-31
- My money: new "Cards" heading under Cash; the Whish card is half its previous size (still credit-card shaped, still swipes and bounces back, still opens Whish)

## 5.4.3.0 — 2026-12-31
- Whish card in My money is now black, card-proportioned (credit-card aspect ratio) and centred
- Drag the card left or right and it springs back to the centre; a plain tap still opens Whish

## 5.4.2.0 — 2026-12-31
- Whish card: if the installed Android shell is too old for the new `openApp` command, fall back to opening Whish's Play Store page instead of showing an error

## 5.4.1.0 — 2026-12-31
- Tap the Whish card in My money to open the Whish Money app. Android app: launches it directly, or opens its Play Store page if it isn't installed (new `openApp` bridge command, limited to Whish's package). iPhone/desktop/web: opens the store page (iPhone then shows "Open"); Android Chrome/PWA uses an app link

## 5.4.0.0 — 2026-12-31
- My money redesigned: "Cash" as a title with the total centred under it (all accounts named Cash, with LBP shown beneath), Whish shown as a red wallet-card below, other accounts (credit card, bank…) as rows, total at the bottom
- New eye / crossed-out eye button blurs every balance in the block; the choice is remembered

## 5.3.2.0 — 2026-12-31
- Android: the page adds its own 40 px of space above the header, so the title clears the status bar even where the system padding doesn't apply. Page-only, arrives through the in-app update

## 5.3.1.0 — 2026-12-31
- Android: fixed the top of the app being hidden under the status bar (clock). The window now opts out of forced edge-to-edge drawing on Android 15+ so the page starts below the status bar

## 5.3.0.0 — 2026-12-31
- Settings → Notifications: three switches — end-of-day report (9 pm), end-of-week report (when each week closes, 8 pm) and end-of-month report (last day, 8:30 pm). Off by default
- Reports are local notifications in the Android and Windows apps (they ask permission the first time) and carry real figures: today's total and top category; the week's total, change from last week and top category; the month's total, share of budget used and top category. Figures are as of the last time the app was opened
- iPhone web app: the same switches build a calendar file with repeating alerts ("Add selected to my calendar")
- Works alongside the existing "week closes in 2 days / 1 day" submission reminders

## 5.2.2.0 — 2026-12-31
- Bottom bar restyled to match the new charts: frosted floating pill with consistent line icons (home, calendar, folder, bars, sliders), a soft tinted bubble on the selected tab, and a dark-mode version; the same icons are used in the desktop side menu
- The + button is now a soft green circle with a clean plus

## 5.2.1.0 — 2026-12-31
- Analytics charts restyled in a cleaner, Apple-like design: system colours, a large left-aligned title, soft card shadow, SF-style type, hairline list rows with chevrons, pill "Paid with" buttons and a frosted view menu with line icons
- Same six views, all still tappable

## 5.2.0.0 — 2026-12-31
- Water-flow chart smoothed: rounded stream ends, bars, markers, river bottom and Kept pool; no sharp corners
- Eye button on the Analytics chart with a "View as" menu: Water flow, Step waterfall, Horizontal bars, Pie chart, Donut, Treemap. The choice is remembered (and synced with your account)
- Every shape in every view opens the expenses behind it; pie and donut have a tappable legend

## 5.1.1.0 — 2026-12-31
- Floating bottom bar on phones: a rounded pill that hovers above the screen
- Selection bubble: it rushes to the tab you tap (stretching across, squashing, then settling with a ripple) and a green swoosh sweeps along the bar while the page slides in from that direction; calmer if your phone is set to reduce motion. The Windows/large-screen side menu is unchanged

## 5.1.0.0 — 2026-12-31
- Analytics water-flow chart refined: labelled columns ("Paid with", "Spent on", "Still left"), a distinct colour for each category, bigger type, and each category's share of the spending
- Every region is tappable: tap a category stream or a way you paid and you land on exactly those expenses for the period (tap one to edit it); the back button returns to the chart where you left it
- "Paid with" buttons under the chart, so small streams are easy to hit

## 5.0.0.1 — 2026-12-30
- Analytics redrawn as a flowing-water chart: a stream for each way you paid merges into one river that narrows as each category branches off to the right (or runs from your budget down to what you kept), with gentle moving ripples (off if your phone is set to reduce motion)
- Notifications at 7 pm, 2 days and 1 day before each week closes (month-end weeks included), saying how many purchases still need details. In the Android and Windows apps they switch on automatically the first time you open this version (the system asks for permission); you can turn them off in Settings
- iPhone web app: a web page can't send notifications while closed, so Settings has "Add to my calendar" — repeating calendar events whose alerts fire 2 days and 1 day before each week and month closes

## 5.0.0.0 — 2026-12-25
- Projects now has its own spot in the bottom bar: Overview, Weeks, Projects, Analytics, Settings
- Adding an expense asks which project it belongs to (or your everyday budget); inside a project the + button already picks that project
- Edit an expense and change "Belongs to" to move it between a project and your everyday budget; the category list switches to match

## 4.0.0.0 — 2026-12-14
- Analytics tab: pick Week, Month or Quarter (and step back through earlier ones) to see the total, a bar chart over the period, how it compares with the same point in the previous period, where the money went by category, and how you paid
- "Analyse with AI": a plain-language read of where the money is going, patterns, things to watch, ideas to spend smarter and a suggested monthly budget — only category/payment totals are sent, never photos or names
- No preset budget: new installs start without one (the old $1,000 default is gone). Masrouf suggests a budget once it has seen about two weeks of spending, and you choose whether to use it; you can also remove your budget in Analytics
- Notification bell in the header collects everything you need to know: week closing, incomplete purchases, budget or project warnings, available updates and budget suggestions
- The yellow + now floats at the bottom right; the bottom bar is Overview, Weeks, Analytics, Settings (Projects is the folder icon in the header)
- Tighter layout for phone screens

## 3.0.0.0 — 2026-12-14
- Projects: a new tab for one-off budgets such as a renovation, trip or wedding. Create a project with a name and budget, then add its expenses the same way as usual — scan a receipt (with crop and scan), photograph items, or just type — with extra attachments per expense
- Each project shows spent, left, a bar that turns amber near the budget and red over it, a "where it went" breakdown by project categories (Materials, Labor, Equipment & tools…) and its list of expenses
- Project expenses are kept separate: they don't count toward the monthly or quarterly budget, weeks or the budget range, but they are still taken off the My money balance you paid with
- Projects can be marked finished, edited or deleted (money paid from My money is put back); they sync with your account and are included in backups

## 2.3.0.0 — 2026-12-12
- Crop and scan: after you take or pick a receipt photo, a scan editor opens. Drag the four corners to the paper (it makes a first guess), tap Scan, and the page is straightened and cleaned up — choose Original, Scan or B&W. Use "Crop & scan" on any photo to redo it later
- Attachments: each purchase keeps several photos — receipt, items, checkout screens, other — all listed at the bottom of the purchase. Add more any time, tap to view full size, or remove them
- Attachments sync with your account (as small previews on other devices) and are included in backups
- Fixed: typing an amount could make the first tap on Save do nothing

## 2.2.0.0 — 2026-12-10
- Desktop version: on wide screens the app now has a side menu, an "Add a purchase" button and two columns of cards, instead of a narrow phone column
- New Windows app (desktop/, built by GitHub Actions as `Masrouf-Setup-2.2.0.0.exe`): own window and icon, data kept in a file on the PC, full-size receipt photos, reminders as Windows notifications, backups saved with a Save dialog, and the same in-app "Check for updates" as the phone app
- The web version can be installed as an app from Edge or Chrome ("Install Masrouf"); it opens in its own window and works offline once loaded
- Synced accounts work the same on desktop, phone and browser

## 2.1.0.0 — 2026-12-10
- Synced accounts powered by Google Firebase: create an account with your email and a password, then sign in on any phone or browser to see the same budget, expenses and settings
- Forgot your password? Tap "Forgot password?" on the sign-in screen and a reset link is emailed to you
- Changes sync automatically (when you open the app, every minute, and shortly after each edit) and work offline — edits made without internet are sent when you're back online
- "Sync now", sign out, change password and delete account (erases it online and on the device) in Settings → Account
- Your existing no-account data, or a device-only account, can be moved into the new synced account when you create it ("Upgrade to synced account")
- Receipt photos sync as thumbnails; full-size photos stay on the phone that took them
- Device-only accounts and "Use without an account" still work and stay on the device

## 2.0.0.0 — 2026-12-10
- Accounts: create an account with a password (Settings → Account), sign in, sign out, change password, delete account
- Several accounts can share one device; each has its own budget, expenses, My money list and settings
- When you create your first account, your existing data can be moved into it
- "Use without an account" stays available; passwords are stored scrambled (salted, 40,000 rounds of SHA-256) and can't be recovered
- Accounts are per device (or per Claude account in the iPhone link) and do not sync between devices

## 1.5.1.0 — 2026-12-10
- iPhone: added the Home Screen icon (apple-touch-icon) and full-screen mode to the GitHub Pages web version

## 1.5.0.0 — 2026-12-09
- New capture option "Just a description": type what you bought, no photo needed (a photo can be added later)
- Typed-only expenses count in budgets, weeks, balances and the budget range like any other

## 1.4.0.0 — 2026-12-09
- New optional Description on every expense (shown under it in lists, included in the CSV)
- New Budget range card on the Overview: your lean (min), expected and heavy (max) month and quarter, worked out from your own complete weeks and updated as you log
- "Ask AI to check this": AI reviews weekly totals and categories (no photos or store names), gives its own min/expected/max and short tips; refreshes by itself after 8 new expenses
- "Use expected" / "Use max" buttons set your monthly budget in one tap

## 1.3.0.0 — 2026-12-08
- Every expense now needs a "Paid with": pick Cash, Whish, a card... from your My money list (or "Other" to skip)
- The amount is taken off that balance automatically; LBP/USD converted at your rate
- Editing or deleting an expense puts the money back correctly
- Older expenses are not deducted (your balances were typed after the fact)

## 1.2.0.0 — 2026-12-08
- New "My money" list at the top of the Overview: add forms of money (Cash, Whish, credit cards, bank...) with how much is in each
- Total across all, LBP converted at your exchange rate
- Included in backups

## 1.0.0.0 — 2026-11-29
- First release: monthly and quarterly budgets with projections and warnings
- Snap a receipt, item or checkout screen and AI fills in store, location, date and total (USD/LBP)
- Purchases grouped into weeks inside months, with a check-in reminder before each week closes
- Phone notifications for the weekly check-in (Android and iOS)
- Money-mood cartoon that reacts to how much of the month's budget is left
- In-app "Check for updates" button
- Backup and restore
