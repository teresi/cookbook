#!/usr/bin/env -S make -f

# creates the cookbook PDF

# NB the name of the 'archived' pdf is not computed here b/c the phony recipe will always
#    recompress it's input, and therefore Make won't know when to not skip re-compilation

_root_dir := $(shell dirname $(realpath $(firstword $(MAKEFILE_LIST))))
_build_dir := $(_root_dir)/build
_archive_dir := $(_root_dir)/archive

MAKEFLAGS += --no-print-directory
LATEXFLAGS = -bibtex -pdf -time -use-make -auxdir=build

# each chapter can be built individually for faster dev builds
CHAPTER_TEX := $(wildcard src/*/chapter.tex)
CHAPTERS := $(patsubst src/%/chapter.tex,%,$(CHAPTER_TEX))

# top level tex files either include the recipes or are standalone
TEX_ROOTS := \
	cookbook.tex \
	rescaled.tex \
	book.tex \
	endpaper.tex \
	preface.tex \
	recipe_snippet.tex \
	$(CHAPTER_TEX)

OBJ_ARCHIVE := cookbook_$(shell date +"%Y%m%d").pdf


.PHONY: all
all: cookbook.pdf         ## alias for the cookbook


cookbook.pdf: images family_cookbook.cls cookbook.tex


.PHONY: book
book: book.pdf            ## alias for the cookbook with imposition


.PHONY: images
images:                   ## alias for image dependencies
	$(MAKE) -C ./images/cookbook_assets


.PHONY: help
help:                     ## show usage
	@# SEE: https://marmelab.com/blog/2016/02/29/auto-documented-makefile.html
	@grep -E '^[a-zA-Z^.(]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'


# dummy dependency to force gnu make to delegate to latexmk
.PHONY: FORCE_MAKE
FORCE_MAKE:


%.pdf: %.tex FORCE_MAKE
	max_print_line=96 latexmk $(LATEXFLAGS) $<


$(_build_dir):
	mkdir $(_build_dir)


# build an individual chapter (e.g. make desserts)
.PHONY: $(CHAPTERS)
$(CHAPTERS):
	latexmk $(LATEXFLAGS) -cd src/$@/chapter.tex


.PHONY: install
install:                  ## install LaTeX dependencies w/ tlmgr
	tlmgr install $(shell cat requirements.txt)


.PHONY: clean
clean:                    ## remove temporary files
	latexmk $(LATEXFLAGS) -f -C $(TEX_ROOTS)
	$(MAKE) -ik -C $(_root_dir)/images/cookbook_assets/ clean


.PHONY: submodules
submodules:               ## initialize the submodules
	git submodule update --init --recursive


$(_archive_dir):
	mkdir -p $(_archive_dir)


.PHONY: archive
archive: $(OBJ_ARCHIVE)   ## alias to compress a copy to the achive folder


$(OBJ_ARCHIVE): cookbook.pdf $(_archive_dir)
	$(_root_dir)/scripts/compress.bash -l 0 -i cookbook.pdf -o $(_archive_dir)


endpaper.pdf: endpaper.tex


book.pdf: frontispiece.pdf cookbook.pdf


.PHONY: uploads            # PNGs for use in the readme, via teresi.github.io
uploads: ./githubio/title.png ./githubio/preface.png


./githubio:
	mkdir -p ./githubio


./githubio/title.png: cookbook.pdf | githubio
	pdfjam cookbook.pdf 1 --fitpaper true -o ./githubio/title.pdf
	#pdfseparate cookbook.pdf -f 1 -l 1 ./archive/title.pdf 2>/dev/null
	pdftoppm -gray -png -singlefile -r 75 ./githubio/title.pdf ./githubio/title && rm ./githubio/title.pdf
	-cp ./githubio/title.png ../teresi.github.io/


./githubio/preface.png: cookbook.pdf | githubio
	@# NB the page number will need manual updating when the ToC changes
	@# the preface could be compiled on it's own to simplify this
	pdfjam cookbook.pdf 6 --fitpaper true -o ./githubio/preface.pdf
	#pdfseparate cookbook.pdf -f 6 -l 6 ./archive/preface.pdf 2>/dev/null
	pdftoppm -gray -png -singlefile -r 75 ./githubio/preface.pdf ./githubio/preface && rm ./githubio/preface.pdf
	-cp ./githubio/preface.png ../teresi.github.io/
