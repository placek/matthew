# Egzegeza Ewangelii Mateusza — build & serve
#
#   make            # zbuduj bazę (jeśli brak) i uruchom serwer
#   make build      # (prze)buduj bazę SQLite od zera z data/*.json
#   make serve      # uruchom serwer webowy (browser/: index.html + API)
#   make export     # wyeksportuj wszystkie perykopy do Markdown
#   make export PID=9 [OUT=blogoslawienstwa.md]   # jedną perykopę
#   make site       # statyczna wersja przeglądarki (site/) — np. GitHub Pages
#   make typst      # reprezentacja Typst (egzegeza.typ)
#   make pdf        # złóż PDF (egzegeza.pdf) — wymaga typst
#   make epub       # złóż ePUB (egzegeza.epub) — wymaga pandoc
#   make czytaj     # tekst do czytania: ewangelia-mateusza.pdf (typst) i .epub
#   make spans      # warstwa formatowania w db.sqlite (mowy, akapity)
#   make clean      # usuń wygenerowaną bazę, site/, eksport Typst i ePUB
#   make tekst      # (prze)buduj db.sqlite — źródło tekstu (greka/polski/Wulgata/aparat)
#
# Układ repozytorium:
#   data/     — źródła: schema.sql + *.json (oraz generowana baza)
#   tools/    — narzędzia: egzegeza_mateusza_build.py, export_pericope.py
#   browser/  — przeglądarka: app.py (backend) + index.html + czytaj.html
#   db.sqlite — źródło tekstu Ewangelii (make tekst), osobne od egzegezy
#
# Wymaga tylko python3 (biblioteka standardowa) — patrz shell.nix.

PYTHON ?= python3
TYPST  ?= typst
DB      = data/egzegeza_mateusza.sqlite
DB_TEKST = db.sqlite
TYP     = egzegeza.typ
PDF     = egzegeza.pdf
PANDOC ?= pandoc
EPUB    = egzegeza.epub
EPUB_MD = egzegeza_mateusz1.md
CZYTAJ_TYP  = ewangelia.typ
CZYTAJ_PDF  = ewangelia-mateusza.pdf
CZYTAJ_EPUB = ewangelia-mateusza.epub
SOURCES = tools/egzegeza_mateusza_build.py data/schema.sql \
          data/wprowadzenie.json data/rodowod.json data/narodzenie.json \
          data/magowie.json data/egipt.json data/chrzciciel.json \
          data/chrzest.json data/kuszenie.json data/poczatek.json \
          data/blogoslawienstwa.json data/prawo.json \
          data/sprawiedliwosc.json data/skarb.json data/sad.json \
          data/brama.json data/uzdrowienia.json \
          data/nasladowanie.json data/gadareni.json \
          data/mateusz.json data/corka.json \
          data/zniwo.json data/przesladowania.json \
          data/poslowie.json data/jarzmo.json data/szabat.json \
          data/beelzebul.json \
          data/siewca.json \
          data/chwast.json \
          data/perla.json \
          data/nazaret.json \
          data/rozmnozenie.json \
          data/chodzenie.json \
          data/tradycja.json \
          data/kananejka.json \
          data/znak.json \
          data/cezarea.json \
          data/zapowiedz.json \
          data/przemienienie.json \
          data/epileptyk.json \
          data/najmniejszy.json \
          data/upomnienie.json \
          data/malzenstwo.json \
          data/bogaty.json \
          data/robotnicy.json \
          data/zebedeusz.json \
          data/wjazd.json \
          data/figowiec.json \
          data/winnica.json \
          data/uczta.json \
          data/pytania.json \
          data/biada.json \
          data/zburzenie.json \
          data/przyjscie.json \
          data/panny.json \
          data/owce.json \
          data/namaszczenie.json \
          data/wieczernik.json \
          data/getsemani.json \
          data/sanhedryn.json \
          data/pilat.json \
          data/golgota.json \
          data/pogrzeb.json \
          data/grob.json \
          data/rozeslanie.json
BUILD   = tools/egzegeza_mateusza_build.py
APP     = browser/app.py
EXPORT  = tools/export_pericope.py
PORT    ?= 8008
PID     ?= all
OUT     ?=

.PHONY: all serve build rebuild export site typst pdf epub czytaj czytaj-pdf \
        czytaj-epub tekst spans clean

## zbuduj bazę (jeśli brak) i wystaw stronę z backendem
all: serve

## uruchom serwer — serwuje index.html oraz /api/* na http://localhost:$(PORT)
serve: $(DB)
	PORT=$(PORT) $(PYTHON) $(APP)

## zbuduj bazę SQLite tylko gdy brak lub gdy zmieniły się źródła
$(DB): $(SOURCES)
	$(PYTHON) $(BUILD)

## wymuś przebudowę bazy od zera
build: $(SOURCES)
	$(PYTHON) $(BUILD)

rebuild: clean build

## eksport perykopy do Markdown; PID=all (domyślnie) lub numer, OUT=plik.md (opcjonalnie)
export: $(DB)
	$(PYTHON) $(EXPORT) $(PID) $(OUT)

## statyczna wersja przeglądarki: site/ (index.html + api/*.json) — hosting bez Pythona
site: $(DB)
	$(PYTHON) tools/export_site.py

## reprezentacja Typst: egzegeza.typ (perykopy + motywy)
typst: $(TYP)

$(TYP): $(DB) tools/export_typst.py
	$(PYTHON) tools/export_typst.py

## złóż PDF z reprezentacji Typst (wymaga typst — patrz shell.nix)
pdf: $(PDF)

$(PDF): $(TYP) newathu.ttf rgreek.ttf
	$(TYPST) compile --font-path . $(TYP) $(PDF)

## złóż ePUB z eksportu Markdown (wymaga pandoc — patrz shell.nix)
## rozdział = perykopa (poziom 1); „Nota warsztatowa" wycina tools/epub_filter.lua
epub: $(EPUB)

$(EPUB): $(DB) $(EXPORT) tools/epub_filter.lua
	$(PYTHON) $(EXPORT) all $(EPUB_MD)
	$(PANDOC) $(EPUB_MD) -f markdown -t epub3 -o $(EPUB) \
	  --lua-filter=tools/epub_filter.lua \
	  --toc --toc-depth=2 --split-level=1 \
	  --metadata title="Egzegeza Ewangelii według św. Mateusza" \
	  --metadata lang=pl

## tekst Ewangelii do czytania (jak czytaj.html): PDF przez Typst i ePUB
czytaj: czytaj-pdf czytaj-epub

czytaj-pdf: $(CZYTAJ_PDF)

$(CZYTAJ_PDF): $(DB) $(DB_TEKST) tools/export_czytaj_typst.py tools/czytaj_blocks.py newathu.ttf rgreek.ttf
	$(PYTHON) tools/export_czytaj_typst.py
	$(TYPST) compile --font-path . $(CZYTAJ_TYP) $(CZYTAJ_PDF)

czytaj-epub: $(CZYTAJ_EPUB)

$(CZYTAJ_EPUB): $(DB) $(DB_TEKST) tools/export_czytaj_epub.py tools/czytaj_blocks.py
	$(PYTHON) tools/export_czytaj_epub.py $(CZYTAJ_EPUB)

## (prze)buduj db.sqlite — tekst grecki, polski, Wulgata i aparat krytyczny
tekst:
	$(PYTHON) tools/db_tekst_build.py

## warstwa formatowania w db.sqlite: tabela spans — mowy Jezusa z kolumny red
## i akapity z podziału bloków warstwy I; resztę (cytaty ST, poezja) z ręki
spans:
	$(PYTHON) tools/format_spans.py seed-red
	$(PYTHON) tools/format_spans.py seed-bloki
	$(PYTHON) tools/format_spans.py check
	$(PYTHON) tools/format_spans.py lint

## usuń wygenerowaną bazę, stronę statyczną, eksport Typst i ePUB
clean:
	rm -f $(DB) egzegeza.typ egzegeza.pdf $(EPUB) $(CZYTAJ_TYP) $(CZYTAJ_PDF) $(CZYTAJ_EPUB)
	rm -f egzegeza_mateusz1.md pericope_*.md
	rm -rf site
	find . -name __pycache__ -type d -prune -exec rm -rf {} +
