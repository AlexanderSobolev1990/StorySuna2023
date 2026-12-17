# Карельский дневник. Повесть о сплаве на байдарках в Карелии по маршруту "Сунская цепочка"

В повести рассказывается о первом сплаве автора в Карелии по маршруту "Сунская цепочка". Своеобразный "кольцевой" маршрут, замкнутый на посёлок Гирвас, состоит из двух частей: в первой путешественники побывают на череде озёр и небольших речушек, а во второй, начинающейся с Линдозера, предстоит штурм 14 порогов 2 категории сложности. Цепочка сменяющих друг друга рек и озёр приносит путешественникам массу впечатлений, приправленных переменчивой карельской погодой, а также местными ягодами, грибами и, конечно же, свежевыловленной рыбой. При заброске путешественники осмотрят крепость в Старой Ладоге, побывают на водопаде Кивач, а при выброске - на палеовулкане Гирвас.

# Необходимые пакеты livetex:

texlive-lang-cyrillic 
texlive-lang-english 
texlive-lang-german
texlive-pstricks
texlive-plain-generic
texlive-pictures
texlive-luatex
texlive-latex-recommended
texlive-latex-extra
texlive-latex-base
texlive-humanities
texlive-fonts-recommended
texlive-fonts-extra-links
texlive-fonts-extra
texlive-font-utils
texlive-extra-utils
texlive-binaries
texlive-base
texlive

# Build instructions

Обычная версия без очистки каталога сборки:

```bash
./build.sh
```

Для полной пересборки с очисткой используйте `./rebuild.sh`.
Готовый PDF появится в директории `output`.

Экранная версия:

```bash
./build_screen.sh
```

Дополнительно нужны Ghostscript (`gs`), `pdftotext` (пакет `poppler-utils`) и Python 3.
Скрипт сравнивает текст до и после сжатия. При несовпадении повторяет обработку
старым интерпретатором Ghostscript; итоговый файл в `output` заменяется только
после успешной проверки текста.

Версия PDF/X-1a:

```bash
./build_pdfx.sh
```

Дополнительно нужны Python 3 и Pillow (`python3-pil`). Успешная сборка не заменяет
проверку соответствия PDF/X в программе предпечатного контроля.
[veraPDF](https://docs.verapdf.org/validation/) проверяет PDF/A и PDF/UA.

Все три версии последовательно:

```bash
./build_all.sh
```

Скрипт запускает `build.sh`, `build_screen.sh`, затем `build_pdfx.sh`.
При ошибке следующая сборка не запускается.
