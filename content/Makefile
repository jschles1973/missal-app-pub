# Content pipeline (design §3.4). Needs Python 3.10+ and PyYAML (pip install -r requirements.txt).
PY ?= python3
SOURCES := sources
PACKS := ../app/assets/packs

.PHONY: packs check ids fetch test clean

# Our build number (../BUILD_NUMBER) into the app, for the splash and About (R16.3).
BUILD_JSON = $(PY) -c "import json; json.dump({'build': int(open('../BUILD_NUMBER').read())}, open('$(PACKS)/build.json', 'w'))"

## Build every content pack into the app (fails if line IDs would change).
packs: fetch
	$(PY) -m missal_content.build --sources $(SOURCES) --out $(PACKS) --check
	$(BUILD_JSON)

## Same as packs, but accept ID changes and update ids.lock.json (commit it).
ids: fetch
	$(PY) -m missal_content.build --sources $(SOURCES) --out $(PACKS)
	$(BUILD_JSON)

## Download pinned public-domain sources into sources/ (checked by SHA-256).
fetch:
	$(PY) -m missal_content.fetch sources.lock.json $(SOURCES)

test: fetch
	$(PY) -m unittest discover -s tests -t . -v

clean:
	rm -rf $(SOURCES) $(PACKS)/*.sqlite $(PACKS)/*.json $(PACKS)/*.txt
