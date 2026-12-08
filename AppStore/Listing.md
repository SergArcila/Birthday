# App Store listing (draft)

Copy these into App Store Connect → your app → the version page / App Information.
Character limits are noted; every field below is already within them.

## Before you submit

1. **Turn on GitHub Pages** for this repo so the privacy and support pages are online:
   GitHub → Settings → Pages → Source: *Deploy from a branch* → Branch `main`, folder `/docs`.
   After a minute the pages are at:
   - Support URL: `https://sergarcila.github.io/Birthday/`
   - Privacy Policy URL: `https://sergarcila.github.io/Birthday/privacy.html`
2. **App name:** "Birthday" by itself is almost certainly taken on the App Store.
   The name on the Home Screen stays "Birthday" no matter what you choose here. Options:
   - **Birthday Reminders & Gifts** (26) ← recommended
   - Birthdays: Reminders & Gifts (28)
   - Birthday Countdown & Gift Notes (30)
3. Screenshots are in `AppStore/Screenshots/` (6.9" iPhone, 1320 × 2868). Upload them for the 6.9" size; App Store Connect scales them down for smaller iPhones.

---

## English (U.S.), primary

**Name** (30): Birthday Reminders & Gifts

**Subtitle** (30): Never miss a birthday

**Promotional text** (170):
See whose birthday is coming up, get a reminder that morning, and keep gift ideas for everyone. Private by design: nothing leaves your iPhone.

**Description** (4000):
Never miss a birthday again. Birthday shows everyone's upcoming birthday from your Contacts, reminds you on the morning of each one, and keeps your gift ideas in one place.

UPCOMING BIRTHDAYS AT A GLANCE
• Everyone's next birthday, sorted by how soon it is, with how old they're turning
• A calendar view to browse birthdays by month
• Search by name or by your notes

REMINDERS THAT HELP
• One reminder on the morning of each birthday, combining everyone celebrating that day
• Optional heads-up 1 day, 3 days, 1 week or 2 weeks before
• Your gift idea appears right in the heads-up reminder
• Tap the reminder to open that person, or tap Message to text them right away

NOTES & GIFT IDEAS
• Keep notes for each person: favorite things, sizes, gift ideas
• "Loves roses" today becomes the perfect gift next year

WIDGETS
• Home Screen widgets in three sizes show who's next
• Lock Screen widgets for a quick countdown

FILL IN THE GAPS
• Missing Birthdays lists contacts without a birthday so you can add them in seconds
• Add birthdays to a contact, create a new contact, or keep a birthday only in the app

BIRTHDAY PRO (one-time purchase, no subscription)
• Color themes for the app and widgets
• Alternate Home Screen icons
• Per-person reminders: an earlier heads-up for the people who matter most
• Message templates: send your wishes in one tap
• Gift tracker: ideas, bought and given, year after year
• Anniversaries and other yearly dates
• Zodiac sign, personality, birthstone and gift ideas that fit them

PRIVATE BY DESIGN
• No account, no ads, no analytics, no tracking
• Your contacts, notes and gift lists never leave your iPhone
• Export a backup of your notes and in-app birthdays to a file you keep

Available in English and Spanish.

**Keywords** (100, comma-separated, no spaces after commas):
countdown,contacts,gift,ideas,widget,anniversary,bday,calendar,notes,family,friends,remember

**Support URL:** https://sergarcila.github.io/Birthday/
**Privacy Policy URL:** https://sergarcila.github.io/Birthday/privacy.html
**Copyright:** 2026 Sergio Arcila

---

## Spanish (Mexico) and/or Spanish (Spain): optional extra localization

**Name** (30): Cumpleaños y regalos

**Subtitle** (30): Nunca olvides un cumpleaños

**Promotional text** (170):
Mira de quién es el próximo cumpleaños, recibe un recordatorio esa mañana y guarda ideas de regalo para todos. Privado: nada sale de tu iPhone.

**Description:**
Nunca vuelvas a olvidar un cumpleaños. Cumpleaños muestra los próximos cumpleaños de tus Contactos, te lo recuerda la mañana de cada uno y guarda tus ideas de regalo en un solo lugar.

PRÓXIMOS CUMPLEAÑOS DE UN VISTAZO
• El próximo cumpleaños de cada persona, ordenado por fecha, con la edad que cumple
• Un calendario para ver los cumpleaños por mes
• Busca por nombre o por tus notas

RECORDATORIOS ÚTILES
• Un recordatorio la mañana de cada cumpleaños, con todas las personas que celebran ese día
• Aviso previo opcional: 1 día, 3 días, 1 semana o 2 semanas antes
• Tu idea de regalo aparece en el aviso previo
• Toca el recordatorio para abrir a esa persona, o toca Mensaje para escribirle al instante

NOTAS E IDEAS DE REGALO
• Guarda notas de cada persona: cosas favoritas, tallas, ideas de regalo

WIDGETS
• Widgets de pantalla de inicio en tres tamaños
• Widgets de pantalla bloqueada con la cuenta atrás

COMPLETA LO QUE FALTA
• Cumpleaños faltantes muestra los contactos sin cumpleaños para añadirlos en segundos
• Guarda el cumpleaños en un contacto, crea un contacto nuevo o guárdalo solo en la app

PRIVADO
• Sin cuenta, sin anuncios, sin analíticas, sin rastreo
• La app no se conecta a internet; tus contactos nunca salen de tu iPhone
• Exporta una copia de tus notas y cumpleaños a un archivo que tú guardas

**Keywords:**
recordatorio,regalo,ideas,contactos,widget,aniversario,calendario,notas,familia,amigos,fiesta

---

## App Information

- **Primary category:** Lifestyle
- **Secondary category:** Productivity
- **Content rights:** No third-party content
- **Age rating:** answer "None" to every question → **4+**

## App Privacy (the "nutrition label")

- Do you or your third-party partners collect data from this app? → **No**
- Result: **Data Not Collected**

(Contacts are read and written on the device only and are never sent off it, which Apple doesn't count as collection.)

## Pricing and availability

- Price: **Free** (Birthday Pro and tips are In-App Purchases)
- Availability: all countries, or pick a few to start

## In-App Purchases

Before these can be sold: App Store Connect → **Business** → sign the **Paid Apps Agreement** and fill in banking and tax. Also apply for the **App Store Small Business Program** (15% commission instead of 30%).

Create each one under your app → **Monetization → In-App Purchases** with exactly these product IDs (they must match `Config/Birthday.storekit` and `Birthday/Purchases.swift`):

| Product ID | Type | Reference name | Display name | Price |
|---|---|---|---|---|
| `SergioArcila.Birthday.pro` | Non-Consumable | Birthday Pro | Birthday Pro | $4.99 |
| `SergioArcila.Birthday.tip.small` | Consumable | Tip – Coffee | Coffee ☕️ | $0.99 |
| `SergioArcila.Birthday.tip.medium` | Consumable | Tip – Cupcake | Cupcake 🧁 | $2.99 |
| `SergioArcila.Birthday.tip.large` | Consumable | Tip – Birthday Cake | Birthday Cake 🎂 | $4.99 |

Descriptions:
- Pro: "Themes, app icons, gift tracker, message templates, per-person reminders, anniversaries and zodiac."
- Tips: "A tip to support the developer. Unlocks nothing."

Turn on **Family Sharing** for Birthday Pro. Each IAP needs a review screenshot: use the Birthday Pro screen (Settings → Birthday Pro) and the Tip Jar (bottom of Settings). Submit the IAPs **together with the app version** the first time (check them under "In-App Purchases and Subscriptions" on the version page).

## App Review information

- **Sign-in required:** No
- **Notes for the reviewer:**

  > Birthday lists upcoming birthdays from the user's Contacts and schedules local reminders. All data stays on the device and there is no account. The only network use is StoreKit, for the optional In-App Purchases.
  >
  > Birthday Pro (non-consumable, one-time) unlocks themes, app icons, per-person reminders, message templates, a gift tracker, anniversaries and a zodiac & birthstone page on each person. Open it from Settings → Birthday Pro; "Restore Purchases" is on that screen and in Settings. The Tip Jar at the bottom of Settings offers optional consumable tips that unlock nothing.
  >
  > To try it: allow Contacts access (the simulator/test device's sample contacts work), or tap + → "In App Only" to add a birthday without Contacts. Settings → "Send test notification" shows a reminder after about 5 seconds. Widgets: touch and hold the Home Screen → Edit → Add Widget → Birthday.
  >
  > Contacts permission is used to read birthdays and, only when the user saves one, to write a birthday to a contact.

- **Contact information:** your name, phone and email (only visible to Apple)

## Export compliance

Already answered in the app: `ITSAppUsesNonExemptEncryption = NO`, so App Store Connect won't ask.

## Version 1.0, "What's New"
First release.
