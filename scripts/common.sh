#!/usr/bin/env bash

need_cmd() {
	local cmd="$1"

	if ! command -v "$cmd" >/dev/null 2>&1; then
		printf 'Missing required command: %s\n' "$cmd" >&2
		exit 127
	fi
}

clean_dir() {
	local dir="$1"

	if [[ -z "$dir" || "$dir" == "/" ]]; then
		printf 'Refusing to remove unsafe directory: %s\n' "$dir" >&2
		exit 1
	fi

	rm -rf "$dir"
	mkdir -p "$dir"
}

clean_latex_job() {
	local dir="$1"
	local job="$2"

	rm -f "$dir"/"$job".{aux,bbl,bcf,blg,fls,fdb_latexmk,idx,ilg,ind,log,out,pdf,run.xml,synctex.gz,toc,xdv}
	rm -f "$dir"/"$job"-*.{idx,ilg,ind}
}

copy_latex_sources() {
	local source_dir="$1"
	local build_dir="$2"
	local file

	# Stage inputs without editor-generated .aux, .toc or .bbl files.
	# The source directory must not be added to TEXINPUTS during compilation.
	mkdir -p "$build_dir/суна2023"
	for file in "$source_dir"/*.{tex,sty,cls,cfg,xmpdata}; do
		[[ -f "$file" ]] || continue
		cp "$file" "$build_dir/"
	done
	cp "$source_dir"/суна2023/*.tex "$build_dir/суна2023/"
}
