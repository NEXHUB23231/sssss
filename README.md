# NEXUS SCRIPTS

Strona (React, TypeScript, Tailwind, Framer Motion), backend na Supabase i loader Lua, który sprawdza klucze na serwerze strony.

## Uruchomienie

Baza i API stoją już w projekcie Supabase `awzhjhdllxdpgjtwrwro`, a jego dane są w `.env.production`. Kroki niżej są potrzebne tylko przy stawianiu od zera na innym projekcie.

Potrzebujesz Node.js 22 i darmowego konta na supabase.com.

**1. Projekt w Supabase.** Utwórz nowy projekt. Zapisz jego *Reference ID* (Project Settings > General).

**2. Baza danych i API loadera.** W folderze projektu:

```
npm install
npx supabase login
npx supabase link --project-ref TWOJ_REFERENCE_ID
npx supabase db push
npx supabase functions deploy api
```

`db push` tworzy tabele i dodaje 5 gier ze starego loadera. `functions deploy` wystawia API, z którym łączy się loader.

**3. Zmienne środowiskowe.** Skopiuj `.env.example` do `.env` i wpisz dane z Project Settings > API:

| Zmienna | Wartość |
| --- | --- |
| `VITE_SUPABASE_URL` | adres projektu, `https://....supabase.co` |
| `VITE_SUPABASE_ANON_KEY` | klucz `anon` / `publishable` |

Klucza `service_role` / `secret` nigdy tu nie wpisuj. Funkcja `api` dostaje go od Supabase sama.

**4. Start.** `npm run dev` i otwórz http://localhost:5173

**5. Konto administratora.** Pierwsze konto, które zarejestrujesz na stronie, automatycznie staje się właścicielem (adminem). Zarejestruj się swoimi danymi, zaloguj — w menu konta będzie Admin panel. Kolejne osoby są zwykłymi użytkownikami; rangi nadajesz im z panelu (Admin > Users).

## Publikacja (Cloudflare Pages lub Vercel)

1. Wrzuć projekt na GitHub i podłącz repozytorium. Komenda: `npm run build`, folder: `dist`.
2. Dodaj tam obie zmienne z punktu 3.
3. Supabase > Authentication > URL Configuration: *Site URL* = adres strony, *Redirect URLs* = `https://twoja-strona/**`. Bez tego nie zadziała reset hasła.
4. Supabase > Authentication > SMTP: podłącz własną pocztę (np. Resend). Wbudowana wysyła tylko kilka maili na godzinę i służy do testów.
5. Na stronie: Admin > Settings. Zapisz adres strony (loader kopiuje z niego link do klucza), Discorda i YouTube.

## Klucze i checkpointy

- Klucz nie wymaga konta. Gracz przechodzi checkpointy (work.ink / lootlabs / Linkvertise) i dostaje klucz na 24h albo 48h.
- Klucz jest przypisany do jednego urządzenia (HWID). Limit: Admin > Settings. Reset i ban HWID: Admin > Keys.
- Linki dodajesz w Admin > Checkpoints. Gracz sam wybiera serwis z listy włączonych, a każdy serwis ma własną liczbę checkpointów na 24h i 48h. Bez żadnego włączonego linku strona nie wydaje kluczy.
- work.ink: jako adres docelowy linku wpisz `https://ADRES-STRONY/key?token={TOKEN}`, potem dodaj link w panelu i przejdź go raz sam.
- lootlabs: adres docelowy `https://ADRES-STRONY/key`, do tego token API z zakładki Advanced.
- Linkvertise: adres docelowy `https://ADRES-STRONY/key`, do tego token z Settings > Anti-Bypassing.
- VIP, moderator i admin omijają checkpointy po zalogowaniu.

## Loader

- `loader/loader.lua` to źródło. Po zmianie: `npm run loader`, potem `npx supabase functions deploy api`.
- Loader do wszystkich gier: `loadstring(game:HttpGet("https://TWOJ-PROJEKT.supabase.co/functions/v1/api/loader?t="..os.time()))()`
- Nową grę dodajesz w Admin > Scripts (Place ID + kod albo link). Loadera nie trzeba zmieniać.

## Pliki

- `src/`: strona
- `supabase/migrations/`: tabele, uprawnienia i cała logika serwera
- `supabase/functions/api/`: API loadera
