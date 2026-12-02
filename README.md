# Egzegeza Ewangelii według św. Mateusza — baza SQLite

Baza `egzegeza_mateusza.sqlite` przechowuje pełną egzegezę perykopa po
perykopie. Zakres docelowy: **cała Ewangelia, Mt 1,1–28,20**, w sześćdziesięciu
trzech perykopach. Stan dziś: maszyneria stoi, delimitacja jest zatwierdzona,
**Wprowadzenie napisane** (7 sekcji, 21 podsekcji), opracowanych jest
**czternaście pierwszych perykop** (Mt 1,1–7,29, wszystkie w statusie `w_opracowaniu`).
Źródło samego tekstu (`db.sqlite`) jest kompletne.

Repozytorium powstało na wzór `../john` wedle procedury z `NOWA_KSIEGA.md`.
Kształt pracy nad perykopą opisuje `SKILL.md` i jest on dla obu ksiąg ten sam.

## Układ repozytorium

Dane są oddzielone od narzędzi — pliki `.json` przechowują całą treść, a
skrypty w `tools/` są **wyłącznie** narzędziami, które z nich budują bazę.

```
data/                     ← źródła (pod kontrolą wersji)
  schema.sql              schemat bazy (DDL, warstwy 1–8)
  wprowadzenie.json       Wprowadzenie do całej księgi (meta + intro_section)
  <slug>.json             perykopy — nazwy plików w tabeli na końcu
  REVIEW_LOG.md           dziennik recenzji naukowej, wiersz na plik
  egzegeza_mateusza.sqlite  baza generowana (make build; poza gitem)
tools/
  egzegeza_mateusza_build.py  buduje data/egzegeza_mateusza.sqlite z data/*.json
  db_tekst_build.py       buduje db.sqlite — źródło tekstu (make tekst)
  export_pericope.py      regeneruje Markdown perykopy z bazy
  export_typst.py         baza → Typst → PDF
  export_site.py          baza → site/ (wersja statyczna dla GitHub Pages)
  format_spans.py         warstwa formatowania tekstu (tabela spans w db.sqlite)
  czytaj_blocks.py        wspólny model bloków tekstu do czytania
  export_czytaj_typst.py  tekst do czytania → Typst → ewangelia-mateusza.pdf
  export_czytaj_epub.py   tekst do czytania → ewangelia-mateusza.epub
  epub_filter.lua         filtr pandoc dla egzegeza.epub (wycina Notę warsztatową)
  rgreekl.py              enkoder ligatur RGreekL
browser/
  app.py                  backend (serwer + API, biblioteka standardowa)
  index.html              interfejs przeglądarki
  czytaj.html             podstrona: cała Ewangelia jako tekst do czytania
db.sqlite                 źródło tekstu Ewangelii (greka, polski, Wulgata, aparat)
                          oraz warstwa formatowania (spans)
Makefile                  make build | serve | export | site | typst | pdf | epub
                          | czytaj | spans | tekst | clean
```

## Źródło tekstu: `db.sqlite`

W korzeniu leży `db.sqlite` — **źródło prawdy dla samego tekstu** Ewangelii
(Mateusz ma w nim numer księgi `470`):

| tabela | wiersze | zawartość |
|---|---|---|
| `words` | 18 346 | interlinia grecko-polska słowo po słowie: `text` (greka wraz ze znakami aparatu), `translation` (polski odpowiednik), `strong`, `morphology` oraz **`red`** — znacznik słów Jezusa (*verba Christi*), 10 426 słów |
| `latin_verses` | 1071 | Wulgata klementyńska, werset po wersecie — trzecia kolumna tekstu paralelnego; kolumna `eusebeios` niesie numerację Euzebiusza (345 wersetów) |
| `commentaries` | 1425 | aparat krytyczny Nestle-Aland, powiązany ze znakami (`marker`) wplecionymi w tekst grecki |

Tekst liczy 1068 wersetów z greką w 28 rozdziałach. Trzy wiersze łacińskie
(Mt 17,21; 18,11; 23,14) nie mają odpowiednika greckiego, bo tekst krytyczny
tych wersetów nie zawiera — zostają w bazie jak J 5,4 w bazie Jana.

### Czym to różni się od bazy Jana

`db.sqlite` Jana leżał w repozytorium jako gotowy plik binarny bez skryptu,
który by go odtwarzał, i `NOWA_KSIEGA.md` nazywa go „najdroższym elementem
całego przedsięwzięcia". Tutaj jest odtwarzalny — `make tekst` składa go
z modułów projektu `../na`:

| tabela | źródło |
|---|---|
| `words` | `../na/mt.sqlite` — produkt pipeline'u z `../na/db/`: tekst grecki wraz ze znakami aparatu z `02.sqlite` (Nestle-Aland z aparatem), numery Stronga i kody gramatyczne z `01.sqlite` (*A Reader's Greek New Testament*), przekład międzywierszowy z `03.sqlite` (Popowski-Wojciechowski), `red` naniesiony osobno |
| `latin_verses` | moduł `CVUL` (Wulgata klementyńska) z normalizacją spacji i przedzieleniem Mt 17 na granice wersetów greckich |
| `commentaries` | moduł `NA27ca.commentaries` — ten sam aparat, który stoi w bazie Jana (tam 1528 wierszy dla księgi 500) |
| `morphology` | MorphGNT, edycja SBLGNT — `tools/morphgnt_import.py` nadpisuje kody Robinsona z `01.sqlite` (patrz niżej) |
| `eusebeios` | nagłówki modułu `NA28.commentaries` |

**Mt 17 wymaga uwagi.** Wulgata klementyńska dzieli ten rozdział inaczej niż
tekst krytyczny: łaciński w. 14 obejmuje grecki 14 i 15 (grecki 15 otwiera
καὶ λέγων — „i mówiąc", po łacinie *dicens*), a od tego miejsca numeracja
łacińska idzie o jeden w tył. `db_tekst_build.py` przecina łaciński w. 14
przed *dicens:* i przesuwa resztę rozdziału; poza Mt 17 numeracje się
pokrywają. Po przebudowie każdy werset grecki ma swój wiersz łaciński.

### Kody gramatyczne: MorphGNT w obu księgach

Morfologia stoi w zapisie **dziesięcioznakowym MorphGNT** — część mowy (2 znaki)
plus kod fleksyjny (8 znaków), małymi literami: `v-3pai-s--`, `n-----dsf-`,
`ra----nsm-`. Ten sam zapis ma baza Jana, więc `browser/index.html` i
`export_typst.py` są w obu repozytoriach identyczne.

Moduły w `../na/db/` niosą kody **Robinsona** (`V-PAI-3S`), więc nie są
źródłem morfologii: przeliczenie Robinsona na MorphGNT jest niemożliwe bez
zmyślania, bo Robinson nie odróżnia medium od strony biernej w imiesłowach
perfecti (`V-RPP-NSM` odpowiada w Janie zarówno `v--xppnsm-`, jak i
`v--xmpnsm-`). Zamiast przeliczać, kody bierzemy z samego MorphGNT:
`tools/morphgnt_import.py` paruje tokeny po znormalizowanej grece (bez
akcentów, znaków aparatu, nawiasów i wielkości liter) w dwóch przebiegach
`difflib` — najpierw w obrębie rozdziału, potem wersetu.

MorphGNT idzie za tekstem SBLGNT, a `db.sqlite` za tekstem krytycznym NA, więc
pokrycie nie jest pełne: **18 288 z 18 346 słów (99,68%)** dostaje kod,
a 58 tokenów zostaje bez niego. To dokładnie te miejsca, gdzie wydania czytają
inaczej — NA bierze słowo w nawias edytorski, a SBLGNT je pomija (Mt 3,16
`[αὐτῷ]`, Mt 6,25 `ἢ τί πίητε`), albo różni się lekcja czy kolejność
(Mt 2,14 `παρέλαβεν`, Mt 5,4-5). Tokenów bez pary **nie zgadujemy**: kod
MorphGNT byłby tam wymysłem, a `opiszMorfologie()` po prostu nic nie pokaże.
Robinson zostaje w `../na/mt.sqlite` i jest o jedno `make tekst` stąd, więc nic
nie przepada.

`make tekst` pobiera plik MorphGNT z GitHuba; `MORPHGNT_DIR` wskazuje lokalną
kopię, a `MORPHGNT_WERSJA` wybiera wydanie (domyślnie 6.12). Tekst SBLGNT
**nie wchodzi** do repozytorium — bierzemy wyłącznie kody.

**Atrybucja.** MorphGNT: SBLGNT Edition, red. James K. Tauber, wersja 6.12,
<https://github.com/morphgnt/sblgnt>, DOI 10.5281/zenodo.376200. Analiza
morfologiczna i lematyzacja na licencji CC-BY-SA 3.0; sam tekst SBLGNT podlega
odrębnej licencji SBLGNT i w tej bazie nie występuje.

Baza egzegetyczna (`data/egzegeza_mateusza.sqlite`) pozostaje magazynem
**komentarza** — analiz, kateny, aparatu autorskiego i odniesień; tekst do
prezentacji bierzemy z `db.sqlite`. W sekcji „Analiza wers po wersie"
przeglądarka wykorzystuje warstwy `words` oraz `commentaries`:

- **interlinia** — greka nad polskim odpowiednikiem, słowa Jezusa czerwienią;
- **Strong i morfologia** — kliknięcie (lub Enter na zaznaczonym) słowa otwiera
  okienko z formą grecką, znaczeniem, numerem Stronga (odsyłacz do konkordancji)
  i **rozwiniętym po polsku** kodem morfologicznym: `v--papnsm-` czyta się jako
  „czasownik · praesens · strona czynna · imiesłów · mianownik · liczba
  pojedyncza · rodzaj męski";
- **aparat** — wpisy z `commentaries` przypięte do wersetów bloku; znaki
  aparatu (`°`, `⸀`, `⸂`…) są podświetlone również wewnątrz greki interlinii, więc
  widać, do którego słowa odnosi się dana nota.

## Formatowanie tekstu: tabela `spans`

Warstwa „Biblii czytelniczej" — akapity, dialogi, cytaty ze Starego Testamentu,
wiersze poezji — leży w `db.sqlite` jako tabela `spans`. Adnotacje są
**rozpiętościami nad siatką słów** `(book, chapter, verse, position)`, tą samą,
na której stoją interlinia, `red` i sigla aparatu NA28. Kotwica to trójka
`(rozdział, werset, pozycja)`, zakresy są domknięte; pozycje w wersecie mogą mieć
luki, więc porównujemy krotki. Jedna warstwa obsługuje przeglądarkę, Typst i ePUB.

| `kind` | zakres | znaczenie |
|---|---|---|
| `akapit` | punkt | nowy akapit **przed** słowem kotwicy |
| `strofa` | punkt | przerwa strofy w tekście poetyckim |
| `wiersz` | zakres | jeden wiersz poezji (np. cytaty z proroków w formułach wypełnienia) |
| `mowa` | zakres | wypowiedź; `speaker` = mówiący, mowy się zagnieżdżają. Wypowiedzi Jezusa są wyprowadzone z `red` (`note='z red'`) |
| `cytat` | zakres | cytat ze Starego Testamentu: `ref` (numeracja hebrajska, np. `Iz 7,14`), `relation` = `cytat` albo `aluzja` |
| `komentarz` | zakres | wtrącenie narratora tłumaczące coś czytelnikowi (np. `ὅ ἐστιν μεθερμηνευόμενον` — co jest przetłumaczone — w Mt 1,23) |
| `wersaliki` | zakres | słowa składane wielkimi literami. Wielkie litery stosuje API (interlinia, kolumna grecka, ligatury); dane w `words` zostają nietknięte |

Narzędzie `tools/format_spans.py`: `init` (tabela), `seed-red`, `seed-bloki`,
`check` (kotwice istnieją w `words`), `lint` (częściowe nakładanie się spanów),
`tekst 5,1-16` (tekst do czytania przy adnotowaniu) i `show 1,23`
(słowa ze spanami). Jako biblioteka daje `dodaj()` i kotwice podawane tekstem
słowa: `fs.slowo(1, 23, "ἰδοὺ")`. `FS_DB=kopia.sqlite` pozwala próbować na kopii.
`make spans` przepuszcza oba zasiewy i obie kontrole.

Dwa zasiewy są **wyprowadzane z danych, nie zgadywane**, i każdy stempluje swoje
wiersze, więc ponowne uruchomienie kasuje wyłącznie własne i nie tyka adnotacji
pisanych z ręki:

- `seed-red` → **140 wypowiedzi Jezusa** (`mowa`/Jezus, `note='z red'`) z ciągów
  `red=1` w `words`, czyli z *verba Christi* naniesionych w `db.sqlite`;
- `seed-bloki` → **245 akapitów** (`note='z bloków'`) z podziału warstwy I: każdy
  blok komentarza (`w. 1–4`) zaczyna akapit na pierwszym słowie swojego pierwszego
  wersetu. Podział bloków jest decyzją egzegety i stoi w `data/*.json`, więc akapity
  idą za nią, a nie za domysłem. Działa tylko tam, gdzie egzegeza już jest —
  dziś Mt 1,1–21,17.

Pozostałych rodzajów (`cytat`, `wiersz`, `komentarz`, `strofa`, `wersaliki`)
żadne zasiewanie nie daje: te adnotuje się z ręki.

**Uwaga o uczciwości.** Granice cytatów ST i przypisanie mówców poza `red` są
pracą redakcyjną z pamięci, nie odczytem typografii NA28 — przed publikacją
wymagają sprawdzenia w wydaniu. Tabela jest w `db.sqlite`, nie w `data/*.json`,
więc nie odtwarza jej `make build`; zmiany w niej oglądaj jako zmiany pliku
binarnego.

## Tekst do czytania: PDF i ePUB

Cała Ewangelia z formatowaniem ze `spans` (jak na `czytaj.html`) jest też do
pobrania jako **`ewangelia-mateusza.pdf`** i **`ewangelia-mateusza.epub`** — linki
w nagłówku `czytaj.html` (chowają się same, gdy pliku nie ma). `make czytaj`
składa oba; CI robi to przy wdrożeniu, a `tools/export_site.py` kopiuje je do
`site/`. Wydania pokrywają tyle, ile pokrywa egzegeza (dziś 21 rozdziałów),
bo biorą dane z `/api/czytanie`.

- **PDF** (Typst, A5): `tools/export_czytaj_typst.py` → `ewangelia.typ` →
  `typst compile --font-path .`. Greka krojem RGreekL z ligaturami (z korektą
  odstępu po glifach złożonych, jak w sekcji o ligaturach), strona tytułowa,
  legenda i spis perykop; **u dołu numer strony, u góry adres tekstu widocznego
  na stronie** (`Mt 5,1–16`, a przy przejściu przez granicę rozdziału
  `Mt 4,23 – 5,2`). Adres liczy się ze znaczników `<vs>`: każdy werset ma
  niewidoczny znacznik początku i końca, a nagłówek bierze pierwszy i ostatni
  znacznik na stronie — bez odwołania do położeń, więc nie zależy od układu.
- **ePUB** (EPUB 3, bez pandoc): `tools/export_czytaj_epub.py`. Rozdział = plik,
  spis treści z rozdziałami i perykopami, osadzony krój New Athena Unicode.
  **Bez ligatur RGreekL** — czytniki różnie obsługują osadzone kroje, a zakodowany
  tekst to znaki łacińskie, które bez kroju wyglądają jak bełkot.
- Wspólny model bloków (akapity, wiersze, klasy słów) to `tools/czytaj_blocks.py`,
  odpowiednik logiki z `czytaj.html`; oba eksporty z niego korzystają.

Osobno stoi **ePUB całej egzegezy** (`egzegeza.epub`, `make epub`): pandoc składa
go z eksportu Markdown, a `tools/epub_filter.lua` wycina sekcję „Nota warsztatowa"
— tak samo jak przeglądarka i PDF.

## Warstwy schematu

Schemat jest skopiowany z bazy Jana **bez zmian** — osiem warstw jest
niezależne od księgi.

0. **Wprowadzenie**: `intro_section` (+ klucze `intro_*` w `meta`) — otwiera
   przeglądarkę (strona domyślna `#wprowadzenie`) i PDF (pierwszy rozdział)
1. **Kanon**: `book`, `verse` (tekst grecki + przekład roboczy per werset)
2. **Perykopa**: `pericope` (zakres, tytuł, motto, status opracowania)
3. **Komentarz**: `section` (drzewo sekcji I–VII), `commentary_block` (zakres
   wersetów, np. „w. 6–8"), `analysis_unit` (fraza grecka + akapit analizy —
   najmniejszy klocek egzegezy)
4. **Słowniki wielokrotnego użytku**: `lexeme` (βασιλεία, δικαιοσύνη…),
   `semitic_term` (malkuta, cedaka…), `lexeme_semitic` (podwójne dno
   grecko-semickie), `lexeme_occurrence` (mapa wystąpień słów-kluczy)
5. **Aparat**: `scripture_ref` (odniesienia z typem relacji), `textual_note`
   (warianty i interpunkcja), `work` + `citation` (autorzy i dzieła)
6. **Katena patrystyczna**: `patristic_comment` — komentarz Ojca Kościoła
   (work + locus + treść) przypięty do bloku wersetowego; widok `v_catena`;
   sekcja VIII w eksporcie składa się z tej tabeli automatycznie
7. **Przekroje**: `theme` + `theme_link` (nici tematyczne przez całą księgę)
8. **Warsztat**: `meta`, `revision_log`, triggery `updated_at`, FTS5

## Otwieranie

- CLI: `sqlite3 data/egzegeza_mateusza.sqlite` (na tym środowisku:
  `python3 -c "import sqlite3..."`)
- GUI: DBeaver, DB Browser for SQLite, Datasette
  (`datasette data/egzegeza_mateusza.sqlite`)

## Wyszukiwanie pełnotekstowe

```sql
SELECT entity, entity_id, snippet(fts_tresc, 0, '[', ']', '…', 12)
FROM fts_tresc WHERE fts_tresc MATCH 'Szechina';
```

Uwaga: `remove_diacritics` w FTS5 zdejmuje tylko diakrytykę łacińską (ó, é…).
Grekę, hebrajski i polskie „ł" wyszukuj w pełnym zapisie: `MATCH 'βασιλεία'`,
`MATCH 'światłość'`. Triggery synchronizują FTS automatycznie przy każdej
zmianie w `analysis_unit`, `section`, `commentary_block`, `lexeme`.

## Przykładowe zapytania

```sql
-- spis perykop z licznikami
SELECT * FROM v_spis_perykop;

-- pełna analiza w. 3: frazy i treść
SELECT u.phrase_greek, u.body_md
FROM analysis_unit u JOIN commentary_block b ON b.id = u.block_id
WHERE b.label = 'w. 3' ORDER BY u.position;

-- mapa semantyczna słowa-klucza
SELECT * FROM v_leksykon WHERE lemma = 'βασιλεία';

-- wszystkie typologie ST dla perykopy
SELECT target_label, note_md FROM scripture_ref
WHERE pericope_id = 1 AND relation = 'typologia';
```

## Dodawanie kolejnej perykopy

Nie dotyka się kodu — dopisuje się dane. Pełna procedura: `SKILL.md`.

1. Utwórz `data/<slug>.json` wedle tabeli delimitacji i dopisz jego nazwę
   **na końcu** listy `PHASES` w `tools/egzegeza_mateusza_build.py` oraz do
   `SOURCES` w `Makefile`. Kolejność `PHASES` wyznacza identyfikatory wierszy,
   więc nigdy nie wstawiaj pliku w środek listy.
2. `make build` — przebuduj bazę od zera z `data/*.json`.
3. `python3 tools/export_pericope.py 1 /tmp/kontrola.md` — kontrola.

Struktura pojedynczej perykopy (`bundle`): `pericope`, `intro` (sekcja I),
`blocks` (z `units`), `sections` (II…), `refs`, `patristic`, `textual`,
`theme_links`; opcjonalnie `struktura`, `section_viii`, `citations`,
`revision_note`.

Status perykopy (`szkic` → `w_opracowaniu` → `ukonczona` → `do_rewizji`)
i `revision_log` służą do prowadzenia pracy na lata. Status `ukonczona`
nadaje wyłącznie człowiek po weryfikacji przy źródłach.

## Katena — przykładowe zapytania

```sql
-- wszyscy Ojcowie komentujący w. 3
SELECT autor, locus, body_md FROM v_catena WHERE blok = 'w. 3';

-- wszystkie komentarze Chryzostoma w całej bazie
SELECT blok, locus, body_md FROM v_catena WHERE autor = 'św. Jan Chryzostom';

-- pełnotekstowo po katenie
SELECT snippet(fts_tresc,0,'[',']','…',12) FROM fts_tresc
WHERE fts_tresc MATCH 'sprawiedliwość' AND entity = 'patristic_comment';
```

## Delimitacja: 63 perykopy

Podział całej Ewangelii na perykopy jest decyzją kompozycyjną, nie techniczną,
i wedle `NOWA_KSIEGA.md` zapada **przed** pisaniem treści — zmiana w połowie
pracy oznacza przepisywanie odniesień i klamer. Poniższy podział został
**zatwierdzony 27 XI 2026** i jest od tej chwili wiążący: zakresy są ciągłe
i rozłączne, pokrywają Mt 1,1–28,20 i wszystkie 1068 wersetów, mediana
długości perykopy to 16 wersetów (u Jana 45 perykop na 878 wersetów).
Granicę perykopy wolno przesunąć tylko po uzgodnieniu z człowiekiem.

Trzy części idą za formułą **ἀπὸ τότε ἤρξατο ὁ Ἰησοῦς** (od tego czasu zaczął
Jezus) w Mt 4,17 i 16,21 — szwem, który zaznacza sam ewangelista. Granice padają
w środku rozdziału, dlatego przeglądarka i eksport Typst grupują perykopy po
parze rozdział-werset, nie po samym rozdziale. Pięć wielkich mów (Mt 5–7;
10; 13; 18; 24–25), zamykanych formułą καὶ ἐγένετο ὅτε ἐτέλεσεν ὁ Ἰησοῦς
(i stało się, gdy skończył Jezus), rozkłada się wewnątrz tych części; mowy
dłuższe są dzielone po wewnętrznych szwach, nie po równej liczbie wersetów.

Tytuły perykop są **łacińskie, z polskim tłumaczeniem w nawiasie** — tak jak
`motto`. Pole `title` w `data/*.json` trzyma całość; przeglądarka wyszarza nawias
i spycha go do drugiej linii, a `czytaj.html` pozwala przełączać się między
członami. Kolumna „Status" wypełnia się dopiero wraz z plikiem danych.

### Osoba Mesjasza (Mt 1,1–4,16)

| # | Siglum | Tytuł | Plik danych | Status |
|---|---|---|---|---|
| 1 | Mt 1,1–17 | Liber generationis Iesu Christi (Rodowód Jezusa Chrystusa) | `rodowod.json` | w_opracowaniu |
| 2 | Mt 1,18–25 | Nativitas Iesu et nomen Emmanuel (Narodzenie Jezusa i imię Emmanuel) | `narodzenie.json` | w_opracowaniu |
| 3 | Mt 2,1–12 | Magi ab Oriente (Magowie ze Wschodu) | `magowie.json` | w_opracowaniu |
| 4 | Mt 2,13–23 | Fuga in Aegyptum, caedes innocentium et Nazareth (Ucieczka do Egiptu, rzeź niewiniątek i Nazaret) | `egipt.json` | w_opracowaniu |
| 5 | Mt 3,1–12 | Ioannes Baptista in deserto (Jan Chrzciciel na pustyni) | `chrzciciel.json` | w_opracowaniu |
| 6 | Mt 3,13–17 | Baptismus Iesu (Chrzest Jezusa) | `chrzest.json` | w_opracowaniu |
| 7 | Mt 4,1–16 | Tentatio in deserto et reditus in Galilaeam (Kuszenie na pustyni i powrót do Galilei) | `kuszenie.json` | w_opracowaniu |

### Głoszenie Królestwa (Mt 4,17–16,20)

| # | Siglum | Tytuł | Plik danych | Status |
|---|---|---|---|---|
| 8 | Mt 4,17–25 | Initium praedicationis et primi discipuli (Początek nauczania i pierwsi uczniowie) | `poczatek.json` | w_opracowaniu |
| 9 | Mt 5,1–16 | Beatitudines, sal et lux (Błogosławieństwa, sól i światło) | `blogoslawienstwa.json` | w_opracowaniu |
| 10 | Mt 5,17–48 | Adimpletio Legis et antitheses (Wypełnienie Prawa i antytezy) | `prawo.json` | w_opracowaniu |
| 11 | Mt 6,1–18 | Eleemosyna, oratio dominica et ieiunium (Jałmużna, modlitwa Pańska i post) | `sprawiedliwosc.json` | w_opracowaniu |
| 12 | Mt 6,19–34 | Thesaurus in caelo et sollicitudo vitae (Skarb w niebie i troska o życie) | `skarb.json` | w_opracowaniu |
| 13 | Mt 7,1–12 | Nolite iudicare; petite (Nie sądźcie; proście) | `sad.json` | w_opracowaniu |
| 14 | Mt 7,13–29 | Porta angusta, fructus et domus supra petram (Ciasna brama, owoce i dom na skale) | `brama.json` | w_opracowaniu |
| 15 | Mt 8,1–17 | Leprosus, puer centurionis et socrus Petri (Trędowaty, sługa setnika i teściowa Piotra) | `uzdrowienia.json` | w_opracowaniu |
| 16 | Mt 8,18–27 | Pretium sequendi et tempestas in mari (Koszt naśladowania i burza na jeziorze) | `nasladowanie.json` | w_opracowaniu |
| 17 | Mt 8,28 – 9,8 | Daemoniaci Gadarenorum et paralyticus (Opętani z Gadary i paralityk) | `gadareni.json` | w_opracowaniu |
| 18 | Mt 9,9–17 | Vocatio Matthaei, ieiunium et vinum novum (Powołanie Mateusza, post i nowe wino) | `mateusz.json` | w_opracowaniu |
| 19 | Mt 9,18–34 | Filia archisynagogi, haemorrhoissa, caeci et mutus (Córka przełożonego, krwotok, niewidomi i niemy) | `corka.json` | w_opracowaniu |
| 20 | Mt 9,35 – 10,15 | Messis, electio Duodecim et sermo missionis (Żniwo, wybór Dwunastu i mowa misyjna) | `zniwo.json` | w_opracowaniu |
| 21 | Mt 10,16–42 | Persecutiones, confessio et gladius (Prześladowania, wyznanie i miecz) | `przesladowania.json` | w_opracowaniu |
| 22 | Mt 11,1–19 | Legati Baptistae et testimonium de eo (Posłowie Chrzciciela i świadectwo o nim) | `poslowie.json` | w_opracowaniu |
| 23 | Mt 11,20–30 | Vae civitatibus et iugum suave (Biada miastom i jarzmo łagodne) | `jarzmo.json` | w_opracowaniu |
| 24 | Mt 12,1–21 | Controversiae de sabbato et Servus Domini (Spory o szabat i Sługa Pański) | `szabat.json` | w_opracowaniu |
| 25 | Mt 12,22–50 | Beelzebub, signum Ionae et vera cognatio (Beelzebul, znak Jonasza i prawdziwa rodzina) | `beelzebul.json` | w_opracowaniu |
| 26 | Mt 13,1–23 | Parabola seminantis et finis parabolarum (Przypowieść o siewcy i cel przypowieści) | `siewca.json` | w_opracowaniu |
| 27 | Mt 13,24–43 | Zizania, granum sinapis et fermentum (Chwast, ziarno gorczycy i zaczyn) | `chwast.json` | w_opracowaniu |
| 28 | Mt 13,44–52 | Thesaurus, margarita, sagena et nova cum veteribus (Skarb, perła, sieć i nowe ze starym) | `perla.json` | w_opracowaniu |
| 29 | Mt 13,53 – 14,12 | Repudiatio in patria et mors Baptistae (Odrzucenie w Nazarecie i śmierć Chrzciciela) | `nazaret.json` | w_opracowaniu |
| 30 | Mt 14,13–21 | Multiplicatio panum (Rozmnożenie chlebów) | `rozmnozenie.json` | w_opracowaniu |
| 31 | Mt 14,22–36 | Ambulatio super mare (Kroczenie po jeziorze) | `chodzenie.json` | w_opracowaniu |
| 32 | Mt 15,1–20 | Traditio seniorum et quod coinquinat hominem (Tradycja starszych i to, co czyni nieczystym) | `tradycja.json` | w_opracowaniu |
| 33 | Mt 15,21–39 | Mulier Chananaea et altera multiplicatio (Kananejka i drugie rozmnożenie) | `kananejka.json` | w_opracowaniu |
| 34 | Mt 16,1–12 | Petitio signi et fermentum pharisaeorum (Żądanie znaku i kwas faryzeuszów) | `znak.json` | w_opracowaniu |
| 35 | Mt 16,13–20 | Confessio Petri apud Caesaream Philippi (Wyznanie Piotra w Cezarei Filipowej) | `cezarea.json` | w_opracowaniu |

### Męka i zmartwychwstanie (Mt 16,21–28,20)

| # | Siglum | Tytuł | Plik danych | Status |
|---|---|---|---|---|
| 36 | Mt 16,21–28 | Prima praedictio passionis et conditiones sequendi (Pierwsza zapowiedź męki i warunki naśladowania) | `zapowiedz.json` | w_opracowaniu |
| 37 | Mt 17,1–13 | Transfiguratio (Przemienienie) | `przemienienie.json` | w_opracowaniu |
| 38 | Mt 17,14–27 | Lunaticus, altera praedictio et didrachma templi (Epileptyk, druga zapowiedź i podatek na świątynię) | `epileptyk.json` | w_opracowaniu |
| 39 | Mt 18,1–14 | Minimus in Regno et ovis perdita (Najmniejszy w Królestwie i zgubiona owca) | `najmniejszy.json` | w_opracowaniu |
| 40 | Mt 18,15–35 | Correctio fraterna et debitor immisericors (Upomnienie braterskie i nielitościwy dłużnik) | `upomnienie.json` | w_opracowaniu |
| 41 | Mt 19,1–15 | Indissolubilitas matrimonii, caelibatus et pueri (Nierozerwalność małżeństwa, bezżeństwo i dzieci) | `malzenstwo.json` | w_opracowaniu |
| 42 | Mt 19,16–30 | Adulescens dives et merces (Bogaty młodzieniec i nagroda) | `bogaty.json` | w_opracowaniu |
| 43 | Mt 20,1–16 | Operarii in vinea (Robotnicy w winnicy) | `robotnicy.json` | w_opracowaniu |
| 44 | Mt 20,17–34 | Tertia praedictio, filii Zebedaei et caeci (Trzecia zapowiedź, synowie Zebedeusza i niewidomi) | `zebedeusz.json` | w_opracowaniu |
| 45 | Mt 21,1–17 | Ingressus Hierosolymam et purgatio templi (Wjazd do Jerozolimy i oczyszczenie świątyni) | `wjazd.json` | w_opracowaniu |
| 46 | Mt 21,18–32 | Ficus arefacta, quaestio de potestate et duo filii (Figowiec, pytanie o władzę i dwaj synowie) | `figowiec.json` | w_opracowaniu |
| 47 | Mt 21,33–46 | Agricolae iniqui (Przewrotni rolnicy) | `winnica.json` | w_opracowaniu |
| 48 | Mt 22,1–14 | Nuptiae regis (Uczta królewska) | `uczta.json` | w_opracowaniu |
| 49 | Mt 22,15–46 | Census, resurrectio, mandatum maximum et Filius David (Podatek, zmartwychwstanie, przykazanie i Syn Dawida) | `pytania.json` | w_opracowaniu |
| 50 | Mt 23,1–39 | Vae scribis et pharisaeis (Biada uczonym w Piśmie i faryzeuszom) | `biada.json` | w_opracowaniu |
| 51 | Mt 24,1–28 | Eversio templi et tribulatio magna (Zburzenie świątyni i wielkie utrapienie) | `zburzenie.json` | w_opracowaniu |
| 52 | Mt 24,29–51 | Adventus Filii hominis et vigilantia (Przyjście Syna Człowieczego i czujność) | `przyjscie.json` | w_opracowaniu |
| 53 | Mt 25,1–30 | Decem virgines et talenta (Dziesięć panien i talenty) | `panny.json` | w_opracowaniu |
| 54 | Mt 25,31–46 | Iudicium ultimum: oves et haedi (Sąd Ostateczny: owce i kozły) | `owce.json` | w_opracowaniu |
| 55 | Mt 26,1–16 | Unctio in Bethania et proditio Iudae (Namaszczenie w Betanii i zdrada Judasza) | `namaszczenie.json` | w_opracowaniu |
| 56 | Mt 26,17–35 | Cena Domini (Ostatnia Wieczerza) | `wieczernik.json` | w_opracowaniu |
| 57 | Mt 26,36–56 | Gethsemani et captio (Getsemani i pojmanie) | `getsemani.json` | w_opracowaniu |
| 58 | Mt 26,57–75 | Coram Synedrio et negatio Petri (Przed Sanhedrynem i zaparcie się Piotra) | `sanhedryn.json` | w_opracowaniu |
| 59 | Mt 27,1–26 | Exitus Iudae et processus coram Pilato (Koniec Judasza i proces przed Piłatem) | `pilat.json` | w_opracowaniu |
| 60 | Mt 27,27–56 | Crucifixio et mors (Ukrzyżowanie i śmierć) | `golgota.json` | w_opracowaniu |
| 61 | Mt 27,57–66 | Sepultura et custodia sepulcri (Pogrzeb i straż u grobu) | `pogrzeb.json` | w_opracowaniu |
| 62 | Mt 28,1–15 | Sepulcrum vacuum et custodes corrupti (Pusty grób i przekupieni strażnicy) | `grob.json` | w_opracowaniu |
| 63 | Mt 28,16–20 | Missio discipulorum (Rozesłanie uczniów) | `rozeslanie.json` | w_opracowaniu |

## Aplikacja webowa

```bash
make serve              # startuje na http://localhost:8008
make serve PORT=9000    # inny port
# równoważnie: PORT=9000 python3 browser/app.py
```

Bez zależności zewnętrznych — tylko biblioteka standardowa Pythona; baza
otwierana w trybie tylko do odczytu (`mode=ro`), więc przeglądanie nie może
uszkodzić danych. Zatrzymanie: Ctrl+C. Port ustawia zmienna `PORT`
(domyślnie 8008 — Jan stoi na 8007, więc oba serwery mogą działać obok
siebie). Jeśli baza nie istnieje, uruchom najpierw `make build`.

**Co jest w interfejsie**

Perykopa jest jednym ciągłym dokumentem (bez zakładek), ułożonym tak, jak się ją
czyta — od tekstu do szczegółu:

1. **Tekst perykopy** — trzy kolumny *paralelnie*, werset przy wersecie:
   greka, przekład roboczy i **Wulgata** (z `latin_verses`), z numeracją
   na marginesie (perykopy przekraczające granicę rozdziałów dostają znaczniki
   rozdziału i numery w postaci `9,8`). Kolumnę łacińską można schować
   przyciskiem; wybór pamięta się między perykopami
2. **Komentarz** — „Struktura całości" oraz sekcje II–VII z podsekcjami
   i zakończenie; sekcję „Nota warsztatowa" przeglądarka filtruje (tak samo
   PDF — wchodzi tylko do eksportu Markdown)
3. **Ojcowie Kościoła** — katena z autorem, dziełem, miejscem (locus) i blokiem
   wersetowym, którego dotyczy
4. **Analiza wers po wersie** — blok po bloku: **interlinia** grecko-polska
   z `db.sqlite` (nad każdym słowem greka, pod nim polski odpowiednik; słowa
   Jezusa na czerwono, kliknięcie słowa otwiera Stronga i morfologię po
   polsku), pod nią przekład ciągły, jednostki analizy frazowej, *leksykon*
   słów-kluczy tego bloku, *aparat* z `commentaries` oraz autorskie
   *noty tekstualne* przypisane do jego wersetów
5. **Odniesienia i motywy** — tabela odniesień biblijnych i motywy przekrojowe

Między tekstem a komentarzem stoi część **„Tekst do czytania"**: greka NA28 słowo
po słowie złożona wedle warstwy `spans` — akapity, słowa Jezusa czerwienią, inni
mówcy osobnym kolorem (nazwa w dymku), cytaty ze Starego Testamentu pogrubieniem
i z odsyłaczem, wtrącenia narratora przygaszone. Perykopa bez spanów tej części
nie dostaje. Cała Ewangelia w tym samym składzie leży na osobnej podstronie
**`czytaj.html`** (link „Czytaj" w nagłówku, lokalnie też `/czytaj`): nawigacja po
rozdziałach, przełączniki warstw, tytuły łacińskie albo polskie, wielkość czcionki,
ligatury i klikalne sigla NA28 z notą aparatu. Wybory pamięta `localStorage`.

Do tego: lewa kolumna z listą perykop pogrupowaną w trzy części Ewangelii,
przyklejony spis części (podświetla sekcję, którą właśnie czytasz), górne
przyciski *Leksykon* i *Motywy*, tryb ciemny wedle ustawień systemu, układ
responsywny (na wąskim ekranie greka staje nad przekładem) i arkusz do druku.
Wyszukiwarka u góry działa pełnotekstowo po FTS5 (analizy, sekcje, katena,
leksykon); kliknięcie wyniku otwiera perykopę. Grekę i „ł" wpisuj w pełnym
zapisie.

**Punkty API** (przydatne przy własnych narzędziach):
`/api/pericopes`, `/api/pericope?id=N`, `/api/search?q=…`, `/api/lexicon`,
`/api/themes`, `/api/czytanie` (cała Ewangelia do czytania: słowa, spany, aparat)
— wszystkie zwracają JSON.

## Kroje greckie i ligatury RGreekL

Greka stoi w dwóch krojach. Kolumna grecka sekcji „Tekst perykopy" idzie
krojem **RGreekL** (`rgreek.ttf`, rodzina `Rgreekl2`), który rysuje ligatury
rękopiśmienne; cała pozostała greka — interlinia, leksykon, analiza, aparat —
zostaje na **New Athena Unicode** (`newathu.ttf`).

RGreekL nie przyjmuje Unicode: tekst trzeba zakodować na znaki z zakresów
łacińskich, które wyglądają jak greka dopiero pod tym krojem. Robi to
`tools/rgreekl.py`, wciągany jako moduł przez `browser/app.py`, i wynik idzie
do API jako `greek_rgreekl` — lista odcinków `{lig, text}`. Odcinki `lig=false`
to nawiasy edytorskie, które muszą zostać poza krojem ligaturowym, bo ten
font mapuje `( )` na przydechy, a `[ ]` na litery.

Strona `czytaj.html` też idzie ligaturami (przełącznik „ligatury" w nagłówku).
Serwer koduje słowo po słowie (`segmenty_slowa` w `app.py`; wynik jest identyczny
z kodowaniem całego wersetu — sprawdzone na wszystkich 1068 wersetach) i oddaje
segmenty z prefiksem: `s` znak aparatu (przycisk, zostaje Unicode), `l` greka
zakodowana dla RGreekL, `n` nawiasy edytorskie poza krojem ligaturowym.

**Odstępy po glifach.** Glify złożone `ǝ` (U+01DD) i `Ʈ` mają w kroju RGreekL
ok. 0,3 / 0,24 em pustego miejsca po prawej (pozostałe — poniżej 0,16 em,
proporcjonalnie do szerokości), co daje widoczną dziurę w słowie. Kroju nie wolno
modyfikować, więc odstęp po tych dwóch glifach jest skracany w układzie:
`margin-right` w `index.html` i `czytaj.html` (`LUZ`) oraz `#h(-0.26em)` w Typst
(`RGREEKL_LUZ` w `tools/export_typst.py`). Przy zmianie kroju trzeba je zmierzyć
od nowa.

**Łamanie wierszy.** Zakodowany tekst to zwykłe znaki łacińskie (`/`, `)`, `~`,
`-`…), więc przeglądarka i Typst widzą w nim miejsca łamania i dzielą słowa
w środku. Dlatego wszędzie, gdzie idzie tekst ligaturowy, **słowo jest jednostką
nierozdzielną**: w HTML `white-space: nowrap` na słowie (`.gw` w głównej
aplikacji, `.cw` na `czytaj.html`) i `hyphens: none` na `.lig`, a w Typst każde
słowo w `#box` z `hyphenate: false` (globalnie dokument ma `hyphenate: true`
dla polskiego).

Silnik i krój **leżą w repozytorium**, bo GitHub Actions buduje stronę i PDF
z samego checkoutu. Trzymane obok repo były dla runnera niewidoczne i ligatury
cicho znikały: `greek_rgreekl` schodziło do `null`, `rgreek.ttf` nie trafiał
do `site/`, a `typst` wypisywał `unknown font family: Rgreekl2` i kończył
sukcesem — Pages wdrażało się na zielono bez ligatur. Ścieżkę nadal nadpisuje
`RGREEKL_DIR`; gdy silnika nie ma, pole jest `null` i rysuje się zwykła greka
Unicode, a build, `site` i `pdf` przechodzą.

W tekście Mateusza stoją trzy miejsca z diakrytykiem pisanym osobno przed
wielką literą: `῏Η` (U+1FCF) w Mt 27,55 i 27,61 oraz `῞Ω` (U+1FDE) w Mt 25,14.
Enkoder normalizuje wejście do NFD i taki znak rozkłada mu się na spację
z markami, bez litery bazowej, więc `browser/app.py` składa je w locie
(`_zloz_marki`). W **danych perykop** pisz zawsze formę złożoną (NFC).

**Licencja.** RGreekL jest freeware Vernona E. Kooya: wolno go rozprowadzać
i osadzać w dokumencie, nie wolno modyfikować **ani używać komercyjnie** —
szczegóły w `rgreek.ttf.LICENSE`. Przy płatnej publikacji trzeba go zastąpić
albo uzyskać zgodę autora. `newathu.ttf` ma własne, odrębne warunki.

## GitHub Pages (wersja statyczna)

GitHub Pages nie uruchomi Pythona, więc przeglądarkę publikuje się w wersji
statycznej: `make site` woła `tools/export_site.py`, który importuje
`browser/app.py` i zamienia każdy endpoint API w plik JSON w `site/api/`
(perykopy, leksykon, motywy, `czytanie.json` dla `czytaj.html` oraz
`szukaj.json` — indeks dla wyszukiwarki działającej wtedy po stronie
przeglądarki, bez FTS5). Kopiowane `index.html` i `czytaj.html` dostają atrybut
`data-static` i same przełączają się na pliki; do `site/` wchodzą też złożone
wydania (`egzegeza.pdf`, `egzegeza.epub`, `ewangelia-mateusza.pdf`, `.epub`),
jeśli istnieją.

Publikacją zajmuje się workflow `.github/workflows/pages.yml`: przy każdym
pushu na `master` buduje bazę, składa PDF (typst) i oba ePUB-y (pandoc
dla egzegezy, własny zapis dla tekstu do czytania), generuje `site/` i wdraża
na Pages.
Jednorazowo trzeba włączyć w repozytorium:
**Settings → Pages → Build and deployment → Source: „GitHub Actions"**.

Workflow buduje wyłącznie z checkoutu, więc `db.sqlite` jest **commitowany**
(2,7 MB) — modułów źródłowych, z których go składa `make tekst`, na runnerze
nie ma.

Podgląd lokalny wersji statycznej: `make site && python3 -m http.server -d site 8001`.
