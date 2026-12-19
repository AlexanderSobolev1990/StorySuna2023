import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


PROJECT_DIR = Path(__file__).resolve().parents[1]


class BuildIsolationTests(unittest.TestCase):
    def run_build(self, script, job, output_name, commands):
        for command in commands:
            if shutil.which(command) is None:
                self.skipTest(f"{command} is not installed")
        if script == "build_pdfx.sh" and importlib.util.find_spec("PIL") is None:
            self.skipTest("Pillow is not installed")

        with tempfile.TemporaryDirectory(prefix="storysuna-isolation-") as tmp:
            source = Path(tmp) / "source with spaces"
            source.mkdir()
            (source / "scripts").mkdir()
            shutil.copy2(PROJECT_DIR / script, source / script)
            shutil.copy2(
                PROJECT_DIR / "scripts/common.sh", source / "scripts/common.sh"
            )
            for name in ("disign", "linographs_150dpi"):
                (source / "pictures" / name).mkdir(parents=True)

            (source / "main.tex").write_text(
                r"""\documentclass{article}
\usepackage{isolated-style}
\begin{document}
\InputIfFileExists{\jobname.xmpdata}{}{\errmessage{Missing staged metadata}}
\fixturemetadata
\tableofcontents
\input{суна2023/фрагмент.tex}
\cite{sample}
\bibliographystyle{plain}
\bibliography{bibliography}
\end{document}
""",
                encoding="utf-8",
            )
            for name in ("main_x1a", "test_pics_main"):
                (source / f"{name}.tex").write_text(
                    "\\input{main.tex}\n", encoding="utf-8"
                )
            (source / "isolated-style.sty").write_text(
                "\\ProvidesPackage{isolated-style}\n"
                "\\newcommand{\\fixturetext}{Staged chapter text.}\n",
                encoding="utf-8",
            )
            (source / "суна2023").mkdir()
            (source / "суна2023/фрагмент.tex").write_text(
                "\\section{Local chapter}\n\\fixturetext\n", encoding="utf-8"
            )
            (source / "bibliography.bib").write_text(
                "@book{sample, author={Test Author}, title={Local Reference},"
                " publisher={Test Publisher}, year={2026}}\n",
                encoding="utf-8",
            )
            for name in ("main", "main_x1a", "test_pics_main"):
                (source / f"{name}.xmpdata").write_text(
                    "\\def\\fixturemetadata{Staged metadata.}\n", encoding="utf-8"
                )

            # An interrupted editor build leaves this exact kind of broken aux.
            poisoned = {
                source / f"{job}.aux": "\\@writefile{lof\n",
                source / f"{job}.toc": "\\errmessage{Source toc was loaded}\n",
                source / f"{job}.out": "\\errmessage{Source out was loaded}\n",
                source / f"{job}.bbl": "\\errmessage{Source bbl was loaded}\n",
            }
            for path, content in poisoned.items():
                path.write_text(content, encoding="utf-8")

            env = os.environ.copy()
            env.pop("TEXINPUTS", None)
            result = subprocess.run(
                ["bash", str(source / script)],
                cwd=source,
                env=env,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                encoding="utf-8",
                errors="replace",
                timeout=120,
            )
            self.assertEqual(result.returncode, 0, result.stdout)
            output = source / "output" / output_name
            self.assertTrue(output.is_file(), result.stdout)
            self.assertGreater(output.stat().st_size, 0)
            for path, content in poisoned.items():
                self.assertEqual(path.read_text(encoding="utf-8"), content)
            if script == "build_screen.sh":
                self.assertIn("Text verification passed for the whole book.", result.stdout)

    def test_screen_build_ignores_editor_auxiliary_files(self):
        self.run_build(
            "build_screen.sh",
            "main",
            "StorySuna2023_Sobolev_screen.pdf",
            ("xelatex", "bibtexu", "gs", "pdftotext", "python3"),
        )

    def test_pdfx_build_ignores_editor_auxiliary_files(self):
        self.run_build(
            "build_pdfx.sh",
            "main_x1a",
            "StorySuna2023_Sobolev_PDFX-1a.pdf",
            ("xelatex", "bibtexu", "python3"),
        )

    def test_picture_build_ignores_editor_auxiliary_files(self):
        self.run_build(
            "build_test_pics.sh",
            "test_pics_main",
            "test_pics.pdf",
            ("xelatex",),
        )


if __name__ == "__main__":
    unittest.main()
