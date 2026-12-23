# Baseline: WordprocessingML written for the questionnaire

What the current engine (officer + lssdoc post-edits) writes for `render_questionnaire()`, read
from two files of `dev/examples/native-writers/baseline/`:

- `demo_questionnaire_en.docx`: default arguments, `language = "en"`.
- `demo_questionnaire_full.docx`, made by `dev/native-writers/make_baseline_full.R`: content
  `de`, labels `fr`, logo `man/figures/logo.png` at the default 1.5 x 0.75 in,
  `toc_page_numbers = TRUE`, codes, hidden questions, quotas, consent, end text and group
  descriptions on. The demo survey has no hidden question, so no hidden line appears.

A third render with `show_codes = FALSE`, kept in the scratchpad only, gave the option line
without code.

| File | Pages |
|---|---|
| `demo_questionnaire_en.docx` | not recorded (`app.xml` says 1, a stale template value) |
| `demo_questionnaire_full.docx` | not recorded (same) |

Conventions: attributes are verbatim. To stay short, short sibling elements are folded onto one
line, each `w:rPr` is written on one line, and outside section 7 the "none" borders of `w:pBdr`
(given in section 7) are cut. Twips: 20 per point, 1440 per inch.

## 1. Parts

Both files: `[Content_Types].xml`, `_rels/.rels`, `docProps/{app,core}.xml`, and under `word/`:
`document.xml`, `_rels/document.xml.rels`, `styles.xml`, `settings.xml`, `fontTable.xml`,
`theme/theme1.xml`, `numbering.xml`, `webSettings.xml`, `comments.xml`, `footnotes.xml`,
`header1.xml`, `header2.xml`, `footer1.xml`, `footer2.xml`. The full file adds
`word/media/fd4a537b89bcd62589bc7325bd424fb36c308fa0.png` (SHA-1 file name).

`[Content_Types].xml`: `Default` for rels, xml, jpeg, gif, png, svg, bmp, emf, wmf, tiff, pdf,
and `jpg` as `application/octet-stream`. `Override` for document, numbering, styles, settings,
webSettings, fontTable, theme, core, app, comments, footnotes, header1-2, footer1-2.

`document.xml.rels`: rId1 numbering, rId2 styles, rId3 settings, rId4 webSettings, rId5
fontTable, rId6 theme, rId7/rId8 footer1/footer2, rId9/rId10 header1/header2, rId11-rId20 one
`hyperlink` per TOC entry, rId21 the image (full file). No relationship points to
`comments.xml` or `footnotes.xml`: both are orphan parts (comments empty, footnotes only the
two separators).

## 2. `word/styles.xml`

25 `w:style` elements: 24 from officer's template, made with a French Word (`Normal`,
`Titre1`-`3`, `Policepardfaut`, `TableauNormal`, `Aucuneliste`, `TM1`, `TM2`, `strong`,
`centered`, table and caption styles...), plus the added `lssdocQuestionGroup`. `latentStyles`
has `w:count="376"`.

```xml
<w:docDefaults>
  <w:rPrDefault><w:rPr>
    <w:rFonts w:asciiTheme="minorHAnsi" w:eastAsiaTheme="minorEastAsia" w:hAnsiTheme="minorHAnsi" w:cstheme="minorBidi"/>
    <w:sz w:val="24"/><w:szCs w:val="24"/><w:lang w:val="de-DE" w:eastAsia="en-US" w:bidi="ar-SA"/>
  </w:rPr></w:rPrDefault>
  <w:pPrDefault/>
</w:docDefaults>
<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style>
<w:style xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" w:type="paragraph" w:customStyle="1" w:styleId="lssdocQuestionGroup">
  <w:name w:val="Question group"/>
  <w:basedOn w:val="Normal"/>
  <w:pPr>
    <w:jc w:val="left"/><w:keepNext/>
    <w:pBdr>
      <w:bottom w:val="single" w:sz="8" w:space="0" w:color="133B52"/>
      <!-- top, left, right: "none" as in section 7 -->
    </w:pBdr>
    <w:spacing w:after="60" w:before="320" w:line="240"/>
    <w:ind w:left="0" w:right="0" w:firstLine="0" w:firstLineChars="0"/>
  </w:pPr>
  <w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/><w:i w:val="false"/><w:b w:val="true"/><w:u w:val="none"/><w:strike w:val="false"/><w:sz w:val="26"/><w:szCs w:val="26"/><w:color w:val="133B52"/></w:rPr>
</w:style>
```

The docDefaults `w:lang w:val` is the content tag (`en-GB` in en, `de-DE` in full); `w:eastAsia`
and `w:bidi` are the template's. Styles referenced from document, headers and footers:
`w:pStyle` only, two ids, `Normal` (263 times in en, 264 in full, 3 of them in header1, footer1,
footer2; header2 has none) and `lssdocQuestionGroup` (10 times each). No `w:rStyle`, no
`w:tblStyle`. Both are shown above.

## 3. `word/settings.xml` (full file; en is the same without `w:updateFields`)

```xml
<w:settings xmlns:mc="..." xmlns:o="..." xmlns:r="..." xmlns:m="..." xmlns:v="..." xmlns:w10="..." xmlns:w="..." xmlns:w14="..." xmlns:w15="..." xmlns:w16cex="..." xmlns:w16cid="..." xmlns:w16="..." xmlns:w16se="..." xmlns:sl="..." mc:Ignorable="w14 w15 w16se w16cid w16 w16cex">
  <w:zoom xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" w:percent="100"/>
  <w:defaultTabStop xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" w:val="720"/>
  <w:hyphenationZone xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" w:val="360"/>
  <w:characterSpacingControl w:val="doNotCompress"/>
  <w:compat xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
    <w:compatSetting w:name="compatibilityMode" w:uri="http://schemas.microsoft.com/office/word" w:val="15"/>
  </w:compat>
  <w:rsids><w:rsidRoot w:val="00B4379D"/><w:rsid w:val="00036527"/><!-- 22 more w:rsid cut, the last 00FC557F --></w:rsids>
  <m:mathPr><m:mathFont m:val="Cambria Math"/><!-- 10 m:* children cut (brkBin ... naryLim) --></m:mathPr>
  <w:themeFontLang w:val="en-US" w:eastAsia="ja-JP"/>
  <w:clrSchemeMapping w:bg1="light1" w:t1="dark1" w:bg2="light2" w:t2="dark2" w:accent1="accent1" w:accent2="accent2" w:accent3="accent3" w:accent4="accent4" w:accent5="accent5" w:accent6="accent6" w:hyperlink="hyperlink" w:followedHyperlink="followedHyperlink"/>
  <w:doNotAutoCompressPictures/>
  <w:decimalSymbol xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" w:val="."/>
  <w:listSeparator xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" w:val=";"/>
  <w14:defaultImageDpi w14:val="300"/>
  <w15:docId w15:val="{82A812A4-2F41-F746-AAB1-47BA7D9E84C6}"/>
  <w:autoHyphenation xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"/>
  <w:evenAndOddHeaders xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" w:val="0"/>
<w:updateFields w:val="true"/></w:settings>
```

- `w:compat`: present, only `compatibilityMode` 15.
- `w:autoHyphenation`: present without `w:val` (true).
- `w:defaultTabStop` 720 (0.5 in); `w:hyphenationZone` 360.
- `w:updateFields w:val="true"`: only with `toc_page_numbers`, appended last, out of
  CT_Settings order; Word accepts it.
- `w15:docId` is the template's GUID, the same in every document.

## 4. `w:sectPr` (same in both files)

Each reference element holds a newline as content (`<w:headerReference ...>` newline
`</w:headerReference>`), folded here:

```xml
<w:sectPr>
  <w:headerReference r:id="rId9" w:type="default"></w:headerReference>
  <w:headerReference r:id="rId10" w:type="first"></w:headerReference>
  <w:footerReference r:id="rId7" w:type="default"></w:footerReference>
  <w:footerReference r:id="rId8" w:type="first"></w:footerReference>
  <w:pgMar w:header="576" w:bottom="1440" w:top="1440" w:right="1411" w:left="1411" w:footer="576" w:gutter="0"/>
  <w:pgSz w:h="16834" w:w="11909" w:orient="portrait"/>
  <w:titlePg/>
  <w:type w:val="continuous"/>
  <w:cols/>
</w:sectPr>
```

Page 11909 x 16834 twips (8.27 x 11.69 in rounded; true A4 is 11906 x 16838). Text width is
11909 minus 2 x 1411 = 9087 twips; the right tabs sit at 9072 (6.30 in). Child order is not
CT_SectPr order (`type`, `pgSz`, `pgMar`, ..., `cols`, `titlePg`); Word and LibreOffice accept it.

## 5. Headers and footers

`header1.xml` = default header (rId9), `header2.xml` = first-page header (rId10),
`footer1.xml` = default footer (rId7), `footer2.xml` = first-page footer (rId8); footer1 and footer2 are
byte-identical. Roots `w:hdr`/`w:ftr` declare the 31 namespaces of `document.xml` plus `oel`
and `w16sdtdh`, `mc:Ignorable="w14 w15 w16se w16cid w16 w16cex w16sdtdh wp14"`. `R` below =
`<w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/><w:i
w:val="false"/><w:b w:val="false"/><w:u w:val="none"/><w:strike w:val="false"/><w:sz
w:val="16"/><w:szCs w:val="16"/><w:color w:val="6E6E6E"/></w:rPr>`.

header1 (default), full file:

```xml
<w:p>
  <w:pPr><w:pStyle w:val="Normal"/><w:jc w:val="right"/><w:pBdr><!-- four none borders --></w:pBdr>
    <w:spacing w:after="0" w:before="0" w:line="240"/><w:ind w:left="0" w:right="0" w:firstLine="0" w:firstLineChars="0"/></w:pPr>
  <w:r><!-- R --><w:fldChar w:fldCharType="begin" w:dirty="1"/></w:r>
  <w:r><!-- R --><w:instrText xml:space="preserve" w:dirty="true">STYLEREF "Question group"</w:instrText></w:r>
  <w:r><!-- R --><w:fldChar w:fldCharType="end" w:dirty="true"/></w:r>
</w:p>
```

In the en file the begin is `w:dirty="true"` (officer's value); the update-fields post-edit
makes it `"1"` in the full file.

header2 (first page): no `w:pStyle`, `<w:jc w:val="left"/>`, same pBdr, spacing and ind, one
run `<w:r><!-- R --><w:t xml:space="preserve"/></w:r>`.

footer1 = footer2:

```xml
<w:p>
  <w:pPr><w:pStyle w:val="Normal"/><w:jc w:val="left"/><w:pBdr><!-- four none borders --></w:pBdr>
    <w:tabs><w:tab w:val="right" w:leader="none" w:pos="9072"/></w:tabs>
    <w:spacing w:after="0" w:before="0" w:line="240"/><w:ind w:left="0" w:right="0" w:firstLine="0" w:firstLineChars="0"/></w:pPr>
  <w:r><!-- R --><w:t xml:space="preserve">lssdoc-Demonstrationsfragebogen</w:t></w:r>
  <w:r><w:tab/></w:r>
  <w:r><!-- R --><w:fldChar w:fldCharType="begin" w:dirty="1"/></w:r>
  <w:r><!-- R --><w:instrText xml:space="preserve" w:dirty="true">PAGE</w:instrText></w:r>
  <w:r><!-- R --><w:fldChar w:fldCharType="end" w:dirty="true"/></w:r>
  <w:r><!-- R --><w:t xml:space="preserve">/</w:t></w:r>
  <!-- the same three field runs with NUMPAGES -->
</w:p>
```

## 6. One paragraph per construct

From the full file unless stated. Run properties are named by what differs from `R` (section
5): font, `w:i`, `w:b`, `w:sz`=`w:szCs`, `w:color`, and a final `<w:lang w:val="fr-FR"/>` for
chrome runs.

`title`:

```xml
<w:p>
  <w:pPr><w:pStyle w:val="Normal"/><w:keepLines/><w:suppressAutoHyphens/><w:jc w:val="left"/><w:pBdr><!-- four none borders --></w:pBdr>
    <w:spacing w:after="40" w:before="0" w:line="240"/><w:ind w:left="0" w:right="0" w:firstLine="0" w:firstLineChars="0"/></w:pPr>
  <w:r>
    <w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/><w:i w:val="false"/><w:b w:val="true"/><w:u w:val="none"/><w:strike w:val="false"/><w:sz w:val="32"/><w:szCs w:val="32"/><w:color w:val="133B52"/></w:rPr>
    <w:t xml:space="preserve">lssdoc-Demonstrationsfragebogen</w:t>
  </w:r>
</w:p>
```

Subtitle, legend, TOC title and TOC entries have the title's `w:pPr` except `w:spacing` (and
`w:tabs` for TOC entries):

- `subtitle`: `<w:spacing w:after="120" w:before="0" w:line="240"/>`; one run, b false, sz 22,
  133B52, lang fr-FR, `Questionnaire`.
- `legend`: `<w:spacing w:after="80" w:before="0" w:line="240"/>`; one run, b false, sz 18,
  5B5B5B, lang fr-FR, `45 questions en 6 groupes, ...`.
- `toc-title`: `<w:spacing w:after="40" w:before="160" w:line="240"/>`; one run, b true, sz 20,
  133B52, lang fr-FR, `Table des matières`.

`toc-entry` without page number (en file). The left tab stop is written even on this entry,
which has no range:

```xml
<!-- pPr as the title up to pBdr, then: -->
<w:tabs><w:tab w:val="left" w:leader="none" w:pos="3327"/></w:tabs>
<w:spacing w:after="20" w:before="20" w:line="240"/><w:ind w:left="0" w:right="0" w:firstLine="0" w:firstLineChars="0"/></w:pPr>
<w:hyperlink r:id="rId11">
  <w:r>
    <w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/><w:i w:val="false"/><w:b w:val="false"/><w:u w:val="none"/><w:strike w:val="false"/><w:sz w:val="20"/><w:szCs w:val="20"/><w:color w:val="3A7C8C"/></w:rPr>
    <w:t xml:space="preserve">Welcome</w:t>
  </w:r>
</w:hyperlink>
```

An en entry with a range adds `<w:r><w:tab/></w:r>` and an `R` run `questions 1 to 10`.

`toc-entry-paged` with a range (an entry without range has only the dot-leader tab, and its
link run ends with the lang):

```xml
<w:tabs>
  <w:tab w:val="left" w:leader="none" w:pos="4084"/>
  <w:tab w:val="right" w:leader="dot" w:pos="9072"/>
</w:tabs>
<w:spacing w:after="20" w:before="20" w:line="240"/><w:ind w:left="0" w:right="0" w:firstLine="0" w:firstLineChars="0"/></w:pPr>
<w:hyperlink r:id="rId13">
  <w:r><w:rPr><!-- sz 20, 3A7C8C as above --></w:rPr><w:t xml:space="preserve">Einführung und Profil</w:t></w:r>
</w:hyperlink>
<w:r><w:tab/></w:r>
<w:r><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/><w:i w:val="false"/><w:b w:val="false"/><w:u w:val="none"/><w:strike w:val="false"/><w:sz w:val="16"/><w:szCs w:val="16"/><w:color w:val="6E6E6E"/><w:lang w:val="fr-FR"/></w:rPr><w:t xml:space="preserve">questions 1 à 10</w:t></w:r>
<w:r><w:tab/></w:r>
<w:r>
  <w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/><w:i w:val="false"/><w:b w:val="false"/><w:noProof/><w:u w:val="none"/><w:strike w:val="false"/><w:sz w:val="16"/><w:szCs w:val="16"/><w:color w:val="6E6E6E"/></w:rPr>
  <w:fldChar w:fldCharType="begin" w:dirty="1"/>
</w:r>
<w:r><w:rPr><!-- same, with noProof --></w:rPr><w:instrText xml:space="preserve" w:dirty="true">PAGEREF lssdoc_group_1 \h</w:instrText></w:r>
<w:r><w:rPr><!-- same, with noProof --></w:rPr><w:fldChar w:fldCharType="end" w:dirty="true"/></w:r>
```

`heading-section` (bookmark, outline level, chrome lang). `heading-group` is the same without
the lang, e.g. `lssdoc_group_1`:

```xml
<w:p>
  <w:pPr><w:pStyle w:val="lssdocQuestionGroup"/><w:keepLines/><w:suppressAutoHyphens/><w:outlineLvl w:val="0"/></w:pPr>
  <w:bookmarkStart w:id="e30c2c84-53f2-4868-b019-049627398fce" w:name="lssdoc_section_welcome"/>
  <w:r>
    <w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/><w:i w:val="false"/><w:b w:val="true"/><w:u w:val="none"/><w:strike w:val="false"/><w:sz w:val="26"/><w:szCs w:val="26"/><w:color w:val="133B52"/><w:lang w:val="fr-FR"/></w:rPr>
    <w:t xml:space="preserve">Accueil</w:t>
  </w:r>
  <w:bookmarkEnd w:id="e30c2c84-53f2-4868-b019-049627398fce"/>
</w:p>
```

`question-line` with code (question 1); `w:keepNext` lands after `w:jc`:

```xml
<w:pPr><w:pStyle w:val="Normal"/><w:keepLines/><w:suppressAutoHyphens/><w:jc w:val="left"/><w:keepNext/><w:pBdr><!-- four none borders --></w:pBdr>
  <w:spacing w:after="20" w:before="160" w:line="240"/><w:ind w:left="560" w:right="0" w:hanging="560"/></w:pPr>
<w:r><w:rPr><!-- b true, sz 20, 133B52 --></w:rPr><w:t xml:space="preserve">1</w:t></w:r>
<w:r><w:tab/></w:r>
<w:r><w:rPr><!-- sz 20, 222222 --></w:rPr><w:t xml:space="preserve">Welche Rolle beschreibt Ihre Situation am besten?</w:t></w:r>
<w:r><w:rPr><!-- sz 20, 222222 --></w:rPr><w:t xml:space="preserve"> *</w:t></w:r><!-- U+00A0 then * -->
<w:r><w:rPr><w:rFonts w:ascii="Consolas" w:hAnsi="Consolas" w:eastAsia="Consolas" w:cs="Consolas"/><w:i w:val="false"/><w:b w:val="false"/><w:u w:val="none"/><w:strike w:val="false"/><w:sz w:val="16"/><w:szCs w:val="16"/><w:color w:val="6E6E6E"/></w:rPr><w:t xml:space="preserve">  respondentrole</w:t></w:r>
```

`question-line` with code and filter (question 26): same `w:pPr`; number, tab, text, Consolas
`  workhours`, then `<w:r><w:rPr><!-- R + <w:lang w:val="fr-FR"/> --></w:rPr><w:t
xml:space="preserve"> · si workstatus = 1</w:t></w:r>`.

`option-line` with a code (keep-with-next as it is not the last option):

```xml
<w:pPr><!-- pStyle, keepLines, suppressAutoHyphens, jc left, keepNext, pBdr -->
  <w:spacing w:after="0" w:before="0" w:line="240"/><w:ind w:left="980" w:right="0" w:hanging="420"/></w:pPr>
<w:r><!-- R --><w:t xml:space="preserve">ST</w:t></w:r>
<w:r><w:tab/></w:r>
<w:r><w:rPr><!-- sz 18, 222222 --></w:rPr><w:t xml:space="preserve">Studierende·r</w:t></w:r>
```

`option-line` without code (scratchpad render, `show_codes = FALSE`): `w = 0` gives `firstLine`
instead of `hanging`, and no tab.

```xml
<w:spacing w:after="0" w:before="0" w:line="240"/>
<w:ind w:left="560" w:right="0" w:firstLine="0" w:firstLineChars="0"/>
</w:pPr>
<w:r><w:rPr><!-- sz 18, 222222 --></w:rPr><w:t xml:space="preserve">Étudiant·e</w:t></w:r>
```

With codes on, the type O comment line has an empty code: the code run is dropped and the
paragraph starts with `<w:r><w:tab/></w:r>`.

`help-para` (kind "hint"): `<w:spacing w:after="0" w:before="0" w:line="240"/>`, `<w:ind
w:left="560" w:right="0" w:firstLine="0" w:firstLineChars="0"/>`, keepNext; one run, i false,
sz 18, 5B5B5B, `Messen Sie sich ohne Schuhe.`

`block-para`, justified (welcome text, first paragraph); no `w:suppressAutoHyphens` because
`w:jc` is `both`:

```xml
<w:pPr><w:pStyle w:val="Normal"/><w:keepLines/><w:jc w:val="both"/><w:pBdr><!-- four none borders --></w:pBdr>
  <w:spacing w:after="20" w:before="160" w:line="240"/><w:ind w:left="560" w:right="0" w:hanging="560"/></w:pPr>
<w:r><w:rPr><!-- R + <w:lang w:val="fr-FR"/> --></w:rPr><w:t xml:space="preserve">texte</w:t></w:r>
<w:r><w:tab/></w:r>
<w:r><w:rPr><!-- sz 20, 5B5B5B --></w:rPr><w:t xml:space="preserve">Fiktiver LimeSurvey-Fragebogen zum Testen ... und Kodierungsoptionen.</w:t></w:r>
```

Next paragraphs of a block: `w:before="60"`, no tag run, start with the tab run.

`display-line` (type X): as the block paragraph (justified, before 160, hanging 560); runs tag
`texte` (R + lang), tab, text (sz 20, 5B5B5B) `Ihr BMI beträgt {imc}.`, Consolas `  introtext`.

`answer-line` (kind "hint"):

```xml
<w:spacing w:after="0" w:before="0" w:line="240"/>
<w:ind w:left="560" w:right="0" w:firstLine="0" w:firstLineChars="0"/>
</w:pPr>
<w:r><w:rPr><!-- i true, sz 18, 5B5B5B, lang fr-FR --></w:rPr><w:t xml:space="preserve">Réponse : </w:t></w:r><!-- U+00A0 before the colon -->
<w:r><w:rPr><!-- same --></w:rPr><w:t xml:space="preserve">[nombre]</w:t></w:r>
<w:r><w:rPr><!-- i true, sz 18, 5B5B5B, no lang --></w:rPr><w:t xml:space="preserve"> Jahre</w:t></w:r>
```

`logo` (whole paragraph; `w:pPr` as the title with `w:after="120"`):

```xml
<w:p>
  <w:pPr><!-- pStyle, keepLines, suppressAutoHyphens, jc left, pBdr, ind as title --><w:spacing w:after="120" w:before="0" w:line="240"/></w:pPr>
  <w:r><w:rPr/>
    <w:drawing>
      <wp:inline distT="0" distB="0" distL="0" distR="0">
        <wp:extent cx="1371600" cy="685800"/><wp:docPr id="1" name="" descr=""/>
        <wp:cNvGraphicFramePr><a:graphicFrameLocks xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" noChangeAspect="1"/></wp:cNvGraphicFramePr>
        <a:graphic xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">
          <a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">
            <pic:pic xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">
              <pic:nvPicPr><pic:cNvPr id="2" name=""/><pic:cNvPicPr><a:picLocks noChangeAspect="1" noChangeArrowheads="1"/></pic:cNvPicPr></pic:nvPicPr>
              <pic:blipFill><a:blip r:embed="rId21"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>
              <pic:spPr bwMode="auto">
                <a:xfrm><a:off x="0" y="0"/><a:ext cx="1371600" cy="685800"/></a:xfrm>
                <a:prstGeom prst="rect"><a:avLst/></a:prstGeom><a:noFill/>
              </pic:spPr>
            </pic:pic>
          </a:graphicData>
        </a:graphic>
      </wp:inline>
    </w:drawing></w:r>
</w:p>
```

A paragraph whose only run carries `w:lang` (`group-filter-para`):

```xml
<w:pPr><!-- pStyle, keepLines, suppressAutoHyphens, jc left, keepNext, pBdr -->
  <w:spacing w:after="0" w:before="60" w:line="240"/><w:ind w:left="560" w:right="0" w:firstLine="0" w:firstLineChars="0"/></w:pPr>
<w:r>
  <w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/><w:i w:val="false"/><w:b w:val="false"/><w:u w:val="none"/><w:strike w:val="false"/><w:sz w:val="16"/><w:szCs w:val="16"/><w:color w:val="6E6E6E"/><w:lang w:val="fr-FR"/></w:rPr>
  <w:t xml:space="preserve">Groupe affiché si age ≥ 18</w:t>
</w:r>
```

Indents seen: left column `M` = 800 twips (40 pt) in en, 560 (28 pt, the `2.8 * base` floor) in
full; option lines `left = M + w`, `hanging = w`, `w` between 200 and 620 twips.

## 7. What is written on every paragraph and every run

Paragraphs (271 body paragraphs in full, 270 in en, plus 3 in headers and footers):

- `w:pStyle w:val="Normal"` on every non-heading paragraph (absent only in header2); headings
  carry `lssdocQuestionGroup` and no direct `jc`/`pBdr`/`spacing`/`ind`.
- `w:keepLines` on every body paragraph, headings included; not in headers and footers.
- `w:suppressAutoHyphens` on every body paragraph whose `w:jc` is not `both`, headings
  included; absent on the 11 justified ones.
- `w:jc` always written on non-headings: `left`, `both`, or `right` (header1).
- `w:pBdr` always the same four children, in this order:

```xml
<w:pBdr>
  <w:bottom w:val="none" w:sz="0" w:space="0" w:color="000000"/>
  <w:top w:val="none" w:sz="0" w:space="0" w:color="000000"/>
  <w:left w:val="none" w:sz="0" w:space="0" w:color="000000"/>
  <w:right w:val="none" w:sz="0" w:space="0" w:color="000000"/>
</w:pBdr>
```

- `w:spacing`: always `w:after`, `w:before`, `w:line="240"`, in that order, and **never
  `w:lineRule`**. A missing `lineRule` means `auto`, so this is single spacing (240/240). Only
  `after` and `before` vary.
- `w:ind`: always `w:left` and `w:right="0"`, then either `w:hanging` (201 paragraphs: kinds
  "q" and "line" with a code) or `w:firstLine="0" w:firstLineChars="0"` (the rest). Never
  `w:start`/`w:end`.
- Never: `w:shd`, `w:numPr`, paragraph-mark `w:rPr`, `w:widowControl`, `w:contextualSpacing`,
  `w:snapToGrid`.
- Only where planned: `w:keepNext`; `w:tabs` (TOC entries, footers); `w:outlineLvl w:val="0"`
  (headings).
- Child order: `pStyle, keepLines, suppressAutoHyphens, jc, keepNext, pBdr, tabs, spacing, ind`
  (headings `pStyle, keepLines, suppressAutoHyphens, outlineLvl`). Not CT_PPr order (`keepNext`
  should precede `keepLines`, `suppressAutoHyphens` follow `tabs`, `jc` follow `ind`); Word and
  LibreOffice open it.

`w:pPrDefault` and `Normal` are empty, so Word's built-in defaults lie under this direct
formatting: no spacing, single line, left, no indent, no border. The fixed `jc left`, "none"
borders, `line="240"` auto, `right="0"`, `firstLine="0"` add nothing; a writer may omit them
and keep `before`/`after`, `left`, `hanging`, `jc both`/`right`.

Runs with text or a field (584 in en, 614 in full):

- `w:rPr` children always `rFonts, i, b, u, strike, sz, szCs, color` in that order, then
  optionally `w:lang` last. PAGEREF field runs insert `w:noProof` right after `w:b`.
- `w:rFonts`: the four attributes `w:ascii w:hAnsi w:eastAsia w:cs`, all the same font
  (Calibri, or Consolas for variables and formulas). No `w:hint`, no theme attributes.
- `w:i` and `w:b`: always written, with the strings `"false"`/`"true"`.
- `w:u w:val="none"` and `w:strike w:val="false"`: always.
- `w:sz` and `w:szCs`: always both, equal (half-points 16, 18, 20, 22, 26, 32).
- `w:color`: always, six hex digits, no `#` (6E6E6E, 222222, 5B5B5B, 133B52, 3A7C8C).
- Never: `w:bCs`, `w:iCs`, `w:shd`, `w:highlight`, `w:vertAlign`, `w:position`, `w:spacing`,
  `w:kern`, `w:rStyle`, `w:caps`.
- `w:lang w:val="fr-FR"` on the 87 chrome runs of the full file; the en file has no run-level
  `w:lang`.

Runs without properties: every tab is `<w:r><w:tab/></w:r>` with no `w:rPr` (209 in en, 219 in
full); the image run has `<w:rPr/>`. They, and every paragraph mark, fall back to docDefaults:
Cambria (theme minor font) at 12 pt. See section 12.

## 8. Fields, links, bookmarks, tabs

- Field: three runs `begin` / `instrText` / `end`, no `separate`, no result. `<w:fldChar
  w:fldCharType="begin" w:dirty="true"/>` from officer, `w:dirty="1"` after the update-fields
  post-edit; `<w:instrText xml:space="preserve" w:dirty="true">...</w:instrText>` (an attribute
  the schema does not define on `w:instrText`); `<w:fldChar w:fldCharType="end"
  w:dirty="true"/>`. Each run repeats the full rPr.
- Internal hyperlink: `<w:hyperlink r:id="rId13">` and the relationship `<Relationship
  Id="rId13" Type=".../relationships/hyperlink" Target="#lssdoc_group_1"
  TargetMode="External"/>`. No `w:anchor`, no `w:history`, no Hyperlink character style.
- Bookmark: `<w:bookmarkStart w:id="<UUID>" w:name="lssdoc_..."/>` right after `w:pPr`,
  `<w:bookmarkEnd w:id="<UUID>"/>` after the last run. The id is a random UUID string (the
  schema wants an integer), new at each render.
- Tab with dot leader: `<w:tab w:val="right" w:leader="dot" w:pos="9072"/>` in `w:tabs`; other
  tab stops carry `w:leader="none"`.

## 9. Theme, fonts, numbering

- `theme1.xml` (font scheme "Bureau"): major latin `Calibri`, minor latin `Cambria`.
  docDefaults use the minor font, so the default run font is Cambria.
- `fontTable.xml`: Cambria, MS Mincho, Times New Roman, Calibri, MS Gothic, Lucida Grande.
  Consolas is not listed.
- `numbering.xml`: present and related, unused (no `w:numPr` in the document; only the unused
  `Titre1` style refers to a list).

## 10. Document properties

`core.xml`: `dc:title` (empty), `dc:subject` (empty), `dc:creator` [redacted], `cp:keywords`
(empty), `dc:description` (empty), `cp:lastModifiedBy` [redacted], `cp:revision` 9,
`dcterms:created` and `dcterms:modified` (`xsi:type="dcterms:W3CDTF"`, set to the render time,
2026-12-23T11:51:13Z and 11:51:17Z for the full file), `cp:category` (empty). The two redacted
values are the login name of the machine that rendered the file: a native writer should not
copy that.

`app.xml` (template values, never updated): `Template` Normal.dotm, `TotalTime` 4, `Pages` 1,
`Words`/`Characters`/`Lines`/`Paragraphs`/`CharactersWithSpaces` 0, `Application` Microsoft
Office Word, `DocSecurity` 0, `ScaleCrop` false, `HeadingPairs` (lpstr "Titre", i4 1),
`TitlesOfParts` (one empty lpstr), `Manager`, `Company`, `HyperlinkBase` (empty),
`LinksUpToDate`/`SharedDoc`/`HyperlinksChanged` false, `AppVersion` 16.0000.

## 11. Answers to the open questions of `inventory-questionnaire.md`

1. Only the style. A heading's `w:pPr` is `w:pStyle` plus the post-edits `w:keepLines`,
   `w:suppressAutoHyphens`, `w:outlineLvl`; no direct spacing, so the style's 16/3 pt apply.
   The runs repeat the style's full rPr (plus `w:lang` for chrome).
2. Yes, `<w:titlePg/>` is written, with `first` header and footer.
3. Three runs, no `separate`, no result. officer writes `w:dirty="true"` on begin,
   `w:instrText` and end; the post-edit rewrites only the begin, to `w:dirty="1"`.
4. No problem: officer writes nothing after `w:color`, so `w:lang` ends up last. officer's own
   order (`i` before `b`, `u`/`strike` before `sz`, `color` after `sz`) is already not CT_RPr
   order.
5. A relationship: `w:hyperlink r:id` to target `#bookmark` with `TargetMode="External"`. No
   `w:anchor`.
6. Yes, on every non-heading paragraph: `w:jc`, four "none" borders, `w:spacing ...
   w:line="240"` without `w:lineRule`, `w:ind` with `right="0"` and `firstLine="0"
   firstLineChars="0"` or `hanging`. No `w:shd`. All equal Word's defaults under the empty
   Normal.
7. docDefaults: theme minor font (Cambria), 12 pt, `w:lang` = content tag; `w:pPrDefault`
   empty; Normal empty; theme major Calibri, minor Cambria; `w:defaultTabStop` 720 (0.5 in).
8. officer writes empty alt text: `<wp:docPr id="1" name="" descr=""/>` and `<pic:cNvPr id="2"
   name=""/>`.

## 12. Other things a new writer needs to know

- **Tab runs and paragraph marks are 12 pt Cambria.** They have no rPr and take docDefaults. In
  Word the paragraph mark's size counts in the height of the last line, and a tab's size in the
  height of its line. Every line holding a tab, and the last line of every paragraph, is
  therefore probably sized for 12 pt Cambria, not 8-10 pt Calibri. To keep the same vertical
  rhythm, keep these docDefaults and leave those runs bare; setting Calibri on them would
  tighten the lines. To confirm by a side-by-side render.
- No `w:rsid*` attributes in document, headers or footers; settings keeps the template's
  `w:rsids` and a fixed `w15:docId`.
- `w:document` declares 31 namespaces, most unused, with `mc:Ignorable="w14 w15 w16se w16cid
  w16 w16cex wp14"`. Several settings and style elements redeclare `xmlns:w` locally
  (harmless).
- Every `w:t` has `xml:space="preserve"` (564 of 564), even without edge spaces. officer
  indents the XML; whitespace between elements is not significant.
- Text is literal UTF-8, never character references: U+00A0 no-break space (mandatory mark,
  French `?` and `:`), U+00B7 filter separator, U+2019 French apostrophe, U+2003 U+2002 between
  scale points, U+25A1 consent box. No narrow no-break space (U+202F) appears.
- One empty run, `<w:t xml:space="preserve"/>`, in the first-page header.
- The missing-translation mark does not occur in the five demo questionnaires (all texts
  translated); its XML was not observed.
- The non-paged TOC writes the left tab stop on every entry; the paged TOC only on entries with
  a range.
- The logo is stretched: `logo.png` is 1024 x 1024 px, placed at the default 1.5 x 0.75 in.
  Nothing keeps the aspect ratio.
- `[Content_Types].xml` maps `.jpg` to `application/octet-stream`; a JPEG logo named `.jpg`
  would get the wrong type (`.jpeg` is fine).
- Dead weight: `comments.xml`, `footnotes.xml`, `webSettings.xml`, `numbering.xml`, 23 unused
  template styles, most of `latentStyles`.
- The STYLEREF field names the heading style by `w:name` ("Question group"), not by id.
- Output is not byte-reproducible: bookmark UUIDs and core.xml dates change at each render.
