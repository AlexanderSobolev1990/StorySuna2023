#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$ROOT_DIR/scripts/common.sh"

BUILD_DIR="$ROOT_DIR/build_screen"
OUTPUT_DIR="$ROOT_DIR/output"
OUTPUT_PDF="$OUTPUT_DIR/StorySuna2023_Sobolev_screen.pdf"
RAW_PDF="$BUILD_DIR/main.pdf"
COMPRESSED_PDF="$BUILD_DIR/main_screen_compressed.pdf"
SCREEN_PDFSETTINGS="${SCREEN_PDFSETTINGS:-/printer}"

need_cmd xelatex
need_cmd bibtexu
need_cmd gs
need_cmd pdftotext
need_cmd python3

mkdir -p "$BUILD_DIR" "$OUTPUT_DIR"
ln -sfn "$ROOT_DIR/pictures" "$BUILD_DIR/pictures"
clean_latex_job "$BUILD_DIR" main
copy_latex_sources "$ROOT_DIR" "$BUILD_DIR"
rm -f "$COMPRESSED_PDF"

run_xelatex() {
	(
		cd "$BUILD_DIR"
		TEXINPUTS=".:${TEXINPUTS:-}" \
		xelatex \
			-interaction=nonstopmode \
			-halt-on-error \
			main.tex
	)
}

run_xelatex
(
	cd "$BUILD_DIR"
	BIBINPUTS="$ROOT_DIR:${BIBINPUTS:-}" \
	BSTINPUTS="$ROOT_DIR:${BSTINPUTS:-}" \
	bibtexu main
)
run_xelatex
run_xelatex

compress_pdf() {
	gs \
		-q \
		-dNOPAUSE \
		-dBATCH \
		-dSAFER \
		-sDEVICE=pdfwrite \
		-dCompatibilityLevel=1.5 \
		-dPDFSETTINGS="$SCREEN_PDFSETTINGS" \
		-dDetectDuplicateImages=true \
		-dCompressFonts=true \
		-dSubsetFonts=true \
		-dAutoRotatePages=/None \
		"$@" \
		-sOutputFile="$COMPRESSED_PDF" \
		"$RAW_PDF"
}

# Ghostscript versions can change ToUnicode maps while preserving appearance.
# Compare the whole book, ignoring only whitespace used for text extraction.
# Content order keeps combining accents and superscripts in a stable sequence.
pdftotext -raw -enc UTF-8 "$RAW_PDF" "$BUILD_DIR/main.txt"
verify_text() {
	pdftotext -raw -enc UTF-8 "$COMPRESSED_PDF" \
		"$BUILD_DIR/main_screen_compressed.txt" || return 1
	python3 - "$BUILD_DIR/main.txt" "$BUILD_DIR/main_screen_compressed.txt" <<'PY'
import sys
import unicodedata
from pathlib import Path

def normalized_text(path):
    text = Path(path).read_text(encoding="utf-8")
    return "".join(unicodedata.normalize("NFC", text).split())

if normalized_text(sys.argv[1]) != normalized_text(sys.argv[2]):
    print("Text verification failed: compression changed the PDF text.", file=sys.stderr)
    sys.exit(1)
PY
}

compress_pdf
if ! verify_text; then
	# The legacy interpreter works around the Unicode defect in Ghostscript 10.00.0.
	printf 'Retrying compression with the legacy Ghostscript PDF interpreter.\n' >&2
	compress_pdf -dNEWPDF=false
	if ! verify_text; then
		printf 'Screen PDF not published: its text differs from the original.\n' >&2
		exit 1
	fi
fi

cp "$COMPRESSED_PDF" "$OUTPUT_PDF"
printf 'Compressed screen PDF build written to %s\n' "$OUTPUT_PDF"
printf 'Ghostscript PDFSETTINGS=%s\n' "$SCREEN_PDFSETTINGS"
printf 'Text verification passed for the whole book.\n'
