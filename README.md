# NEXUS SCRIPTS

Strona (React, TypeScript, Tailwind, Framer Motion), backend na Supabase i loader Lua, który sprawdza klucze na serwerze strony.

## Uruchomienie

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

## Bramka klucza (work.ink / lootlabs)

W **Admin > Key unlock** wybierasz dostawcę (brak / work.ink / lootlabs) i wklejasz swój token API. Przy włączonej bramce klucz jest wydawany dopiero po przejściu linku — darmowe wydanie jest zablokowane po stronie serwera. Dokładne endpointy dostawców są w `supabase/functions/api/providers.ts` (potwierdź je w panelu dostawcy; możesz je nadpisać sekretem `WORKINK_API` / `LOOTLABS_API`). Tryb „strict" włącz dopiero, gdy potwierdzisz, że weryfikacja tokenu działa.

## Klucze

- 24h dla każdego. 48h za serię dziennych nagród (domyślnie 3 dni) albo rangę VIP lub wyższą.
- Jedno konto ma jeden aktywny klucz. Klucz działa na 2 urządzeniach. Oba limity są w Admin > Settings.
- Klucze losuje i sprawdza baza danych. Przeglądarka nie ma prawa ich zapisywać.

**Ważne:** klucz chroni tylko kod wklejony w Admin > Scripts. Skrypt podany jako link do publicznego repo każdy może pobrać bez klucza, jeśli zna adres.

## Loader

- `loader/loader.lua` to źródło. Po zmianie: `npm run loader`, potem `npx supabase functions deploy api`.
- Loader do wszystkich gier: `loadstring(game:HttpGet("https://TWOJ-PROJEKT.supabase.co/functions/v1/api/loader"))()`
- Nową grę dodajesz w Admin > Scripts (Place ID + kod albo link). Loadera nie trzeba zmieniać.

## Pliki

- `src/`: strona
- `supabase/migrations/`: tabele, uprawnienia i cała logika serwera
- `supabase/functions/api/`: API loadera
