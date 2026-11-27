# NUNO 🃏

Het kaartspel NUNO: speel tegen de computer of online tegen je vrienden.
Werkt op je gsm en je computer, en kun je als app op je beginscherm zetten.

- Eigen account (spelersnaam + wachtwoord)
- Vriendcode van 6 tekens om vrienden toe te voegen
- Vrienden uitnodigen en samen spelen (2 tot 4 spelers)
- Spelen tegen 1 tot 3 computerspelers

De website staat op **GitHub Pages**, de accounts en spellen staan in **Supabase**.

---

## 1. Supabase instellen (±5 minuten)

1. Ga naar [supabase.com](https://supabase.com), log in en klik **New project**. Kies een naam (bv. `nuno`) en een wachtwoord, en regio **Central EU (Frankfurt)**.
2. Open **SQL Editor** → **New query**, plak de inhoud van [`supabase.sql`](supabase.sql) en klik **Run**.
3. Ga naar **Authentication → Sign In / Providers → Email** en zet **Confirm email** **uit**.
   (NUNO gebruikt een spelersnaam in plaats van een echt e-mailadres, dus er kan geen bevestigingsmail verstuurd worden.)
4. Ga naar **Project Settings → API** (of klik **Connect**) en kopieer:
   - de **Project URL** (`https://xxxx.supabase.co`)
   - de **anon public** sleutel
5. Zet die twee in [`config.js`](config.js).

> De anon-sleutel mag openbaar op GitHub staan: de database is beveiligd met Row Level Security.
> Deel **nooit** de `service_role`-sleutel.

## 2. Online zetten met GitHub Pages

1. Zet alle bestanden in een GitHub-repository (bv. `nuno`).
2. Ga naar **Settings → Pages**, kies bij *Source* **Deploy from a branch**, branch **main**, map **/ (root)** en klik **Save**.
3. Na een minuutje staat je spel op `https://<jouw-gebruikersnaam>.github.io/nuno/`.

## 3. Als app installeren

- **Android (Chrome):** open de link → menu ⋮ → **App installeren** / **Toevoegen aan startscherm**.
- **iPhone (Safari):** open de link → deelknop → **Zet op beginscherm**.
- **Computer (Chrome/Edge):** klik op het installeer-icoon in de adresbalk.

## Bestanden

| Bestand | Wat |
|---|---|
| `index.html` | Het hele spel |
| `config.js` | Jouw Supabase-gegevens |
| `supabase.sql` | Tabellen, beveiliging en functies voor Supabase |
| `manifest.webmanifest`, `sw.js`, `icon-*.png` | Zodat NUNO als app te installeren is |
| `logo.jpg` | Het NUNO-logo |

## Goed om te weten

- Wachtwoord vergeten kan niet via e-mail (er is geen echt e-mailadres). In Supabase → Authentication → Users kun je een gebruiker verwijderen, zodat die opnieuw een account kan maken.
- De spelstatus (ook de kaarten van iedereen) staat in de database. Iemand die de technische kant induikt, zou de kaarten van anderen kunnen zien. Voor spelen met vrienden is dat geen probleem.
