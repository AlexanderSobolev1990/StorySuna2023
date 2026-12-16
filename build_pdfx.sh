#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$ROOT_DIR/scripts/common.sh"

BUILD_DIR="$ROOT_DIR/build_pdfx"
OUTPUT_DIR="$ROOT_DIR/output"
OUTPUT_PDF="$OUTPUT_DIR/StorySuna2023_Sobolev_PDFX-1a.pdf"
PDFX_PICTURES_DIR="$BUILD_DIR/pictures_pdfx"
JOB_NAME="main_x1a"

need_cmd xelatex
need_cmd bibtexu
need_cmd python3
python3 -c 'from PIL import Image'

mkdir -p "$BUILD_DIR" "$OUTPUT_DIR"
rm -rf "$PDFX_PICTURES_DIR"
mkdir -p "$PDFX_PICTURES_DIR"
cp -a "$ROOT_DIR/pictures/disign" "$PDFX_PICTURES_DIR/"
cp -a "$ROOT_DIR/pictures/linographs_150dpi" "$PDFX_PICTURES_DIR/"
# Prepare opaque grayscale copies without ImageMagick's 16K dimension limit.
python3 - "$PDFX_PICTURES_DIR" <<'PY'
import sys
from pathlib import Path
from PIL import Image

for path in sorted(Path(sys.argv[1]).rglob("*")):
    if not path.is_file() or path.suffix.lower() != ".png":
        continue
    with Image.open(path) as image:
        rgba = image.convert("RGBA")
        background = Image.new("RGBA", rgba.size, "white")
        background.alpha_composite(rgba)
        gray = background.convert("L")
        options = {"dpi": image.info["dpi"]} if "dpi" in image.info else {}
        gray.save(path, format="PNG", **options)
PY

# Копируем исходный .tex файл в папку сборки, чтобы xelatex его увидел
cp "$ROOT_DIR/$JOB_NAME.tex" "$BUILD_DIR/"

ln -sfn "$PDFX_PICTURES_DIR" "$BUILD_DIR/pictures"
clean_latex_job "$BUILD_DIR" "$JOB_NAME"

run_xelatex() {
	(
		cd "$BUILD_DIR"
		TEXINPUTS="$ROOT_DIR:${TEXINPUTS:-}" \
		xelatex \
			-interaction=nonstopmode \
			-halt-on-error \
			-shell-escape \
			-output-driver="xdvipdfmx -z 9 -V 4" \
			"$JOB_NAME.tex"
	)
}

run_xelatex
(
	cd "$BUILD_DIR"
	BIBINPUTS="$ROOT_DIR:${BIBINPUTS:-}" \
	BSTINPUTS="$ROOT_DIR:${BSTINPUTS:-}" \
	bibtexu "$JOB_NAME"
)
run_xelatex
run_xelatex

cp "$BUILD_DIR/$JOB_NAME.pdf" "$OUTPUT_PDF"
printf 'PDF/X build written to %s\n' "$OUTPUT_PDF"

# veraPDF validates PDF/A and PDF/UA, not PDF/X.
printf 'PDF/X conformance is not validated by this script; use a PDF/X preflight tool.\n'
