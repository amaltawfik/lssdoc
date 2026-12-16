# Kitchen-sink survey exercising every `lss_kinds` entry, for a manual import
# test in a real LimeSurvey 7.14.0 (DBVersion 724) before releasing lssdoc
# 0.4.0. The files of earlier releases (0.2.0, 0.3.0) stay in dev/validation/:
# tests/testthat/test-as_lss_spec.R reads the 0.2.0 one.
# Run from the package root: Rscript dev/make_validation_lss.R
# Output under dev/validation/ is git-ignored regenerable output: commit only this script.

pkgload::load_all(".", quiet = TRUE)

out_dir <- file.path("dev", "validation")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
out <- file.path(out_dir, "lssdoc_0.4.0_validation.lss")

# Question codes are LimeSurvey variable names: letters and digits only (no
# underscore), so each code carries its number and its kind in camelCase.
# The wording is deliberately accented: the import must round-trip UTF-8.
spec <- lss_spec(
  title = "lssdoc 0.4.0 - validation d'import (toutes les familles de questions)",
  languages = "fr",
  welcome = c(
    "Questionnaire de validation technique généré par lssdoc.",
    "Chaque question porte son type dans son code (Q01SingleOther = question 1, liste simple avec option Autre)."
  ),
  end_text = "Fin du questionnaire de validation.",
  groups = list(

    # ---- Groupe 1 : choix ------------------------------------------------
    list(title = "1. Choix (listes, cases à cocher, classement)", questions = list(

      list(code = "Q01SingleOther", kind = "single", mandatory = TRUE,
           text = "Q01 - Liste à choix unique avec option Autre. Acceptez-vous de participer ?",
           help = "Répondre Non déclenche le quota de fin de questionnaire.",
           options = list(
             list(text = "Oui, je participe"),
             list(text = "Non, je refuse"),
             list(text = "Autre situation, merci de préciser", other = TRUE))),

      list(code = "Q02DropdownOther", kind = "dropdown",
           text = "Q02 - Liste déroulante avec option Autre. Dans quel canton travaillez-vous ?",
           options = list(
             list(text = "Vaud"), list(text = "Genève"), list(text = "Valais"),
             list(text = "Autre canton, merci de préciser", other = TRUE))),

      list(code = "Q03SingleComment", kind = "singlecomment",
           text = "Q03 - Liste avec commentaire libre. Quel est votre statut ?",
           options = list(
             list(text = "Employé·e"), list(text = "Indépendant·e"),
             list(text = "Sans activité"))),

      list(code = "Q04MultiOtherExcl", kind = "multiple", mandatory = TRUE,
           text = "Q04 - Cases à cocher : option Autre, option exclusive et maximum 3 réponses.",
           help = "\"Aucun de ces soutiens\" doit décocher toutes les autres cases.",
           relevance = "Q01SingleOther = 1",
           max_answers = 3,
           other_position = "specific", other_position_code = "4",
           options = list(
             list(text = "Du temps"),
             list(text = "De l'argent"),
             list(text = "Un conseil"),
             list(text = "Une formation"),
             list(text = "Aucun de ces soutiens", exclusive = TRUE),
             list(text = "Autre soutien, merci de préciser", other = TRUE))),

      list(code = "Q05RankingMin", kind = "ranking", mandatory = TRUE,
           text = "Q05 - Classement : exactement 3 éléments sur 5 (min_answers et max_answers).",
           max_answers = 3,
           attributes = list(min_answers = "3"),
           options = list(
             list(text = "La sécurité de l'emploi"), list(text = "Le salaire"),
             list(text = "L'ambiance d'équipe"), list(text = "L'autonomie"),
             list(text = "La formation continue"))),

      list(code = "Q06YesNo", kind = "yesno",
           text = "Q06 - Oui / Non (échelle implicite Y/N). Avez-vous suivi une formation cette année ?")
    )),

    # ---- Groupe 2 : tableaux ---------------------------------------------
    list(title = "2. Tableaux (array et variantes à échelle implicite)", questions = list(

      list(code = "Q07Array", kind = "array",
           text = "Q07 - Tableau générique : lignes et colonnes définies dans la spécification.",
           relevance = "Q02DropdownOther in [1, autre]",
           rows = list(list(text = "La charge de travail"),
                       list(text = "Le soutien de la hiérarchie"),
                       list(text = "Les horaires")),
           columns = list(list(text = "Jamais"), list(text = "Parfois"),
                          list(text = "Souvent"), list(text = "Toujours"))),

      list(code = "Q08Array5", kind = "array5",
           text = "Q08 - Tableau à échelle implicite 1 à 5.",
           rows = list(list(text = "Ma satisfaction globale"),
                       list(text = "Mon équilibre vie privée / travail"))),

      list(code = "Q09Array10", kind = "array10",
           text = "Q09 - Tableau à échelle implicite 1 à 10.",
           rows = list(list(text = "Qualité des outils informatiques"),
                       list(text = "Qualité des locaux"))),

      list(code = "Q10ArrayYesNo", kind = "arrayyesno",
           text = "Q10 - Tableau Oui / Non / Incertain.",
           rows = list(list(text = "J'ai reçu un entretien annuel"),
                       list(text = "J'ai reçu un plan de formation"))),

      list(code = "Q11ArrayTrend", kind = "arraytrend",
           text = "Q11 - Tableau Augmente / Identique / Diminue.",
           rows = list(list(text = "Ma charge de travail depuis un an"),
                       list(text = "Mon intérêt pour le poste depuis un an")))
    )),

    # ---- Groupe 3 : saisie libre, échelles, affichage ---------------------
    list(title = "3. Saisie libre, échelles simples et texte affiché", questions = list(

      list(code = "Q12MultiText", kind = "multitext",
           text = "Q12 - Plusieurs champs texte courts.",
           options = list(list(text = "Fonction"), list(text = "Service"),
                          list(text = "Lieu de travail"))),

      list(code = "Q13MultiNumeric", kind = "multinumeric",
           text = "Q13 - Plusieurs champs numériques.",
           options = list(list(text = "Années dans l'institution"),
                          list(text = "Heures hebdomadaires"),
                          list(text = "Nombre de collaborateurs encadrés"))),

      list(code = "Q14Text", kind = "text",
           text = "Q14 - Texte libre long.",
           help = "Ne s'affiche que si au moins deux cases sont cochées en Q04.",
           relevance = "count(Q04MultiOtherExcl) >= 2"),

      list(code = "Q15ShortText", kind = "shorttext",
           text = "Q15 - Texte libre court."),

      list(code = "Q16HugeText", kind = "hugetext",
           text = "Q16 - Texte libre très long."),

      list(code = "Q17Numeric", kind = "numeric",
           text = "Q17 - Valeur numérique. Combien d'années d'expérience avez-vous ?"),

      list(code = "Q18Date", kind = "date",
           text = "Q18 - Date. Date de votre entrée en fonction ?"),

      list(code = "Q19Gender", kind = "gender",
           text = "Q19 - Genre (échelle implicite M/F)."),

      list(code = "Q20FivePoint", kind = "fivepoint",
           text = "Q20 - Échelle implicite 1 à 5.",
           relevance = "Q06YesNo = Y"),

      list(code = "Q21Display", kind = "display",
           text = "Q21 - Texte affiché sans saisie : vérifier qu'aucune variable n'est créée.")
    )),

    # ---- Groupe 4 : tableaux de saisie, équation ---------------------------
    list(title = "4. Tableaux de textes et de nombres, équation", questions = list(

      list(code = "Q22ArrayText", kind = "arraytext",
           text = "Q22 - Tableau de textes : une case de saisie par ligne et par colonne.",
           rows = list(list(text = "Le loyer"), list(text = "L'alimentation")),
           columns = list(list(text = "Montant en francs"),
                          list(text = "Remarque"))),

      list(code = "Q23ArrayNumeric", kind = "arraynumeric",
           text = "Q23 - Tableau de nombres : une liste déroulante par ligne et par colonne.",
           rows = list(list(text = "Au bureau"), list(text = "À domicile")),
           columns = list(list(text = "En 2025"), list(text = "En 2026"))),

      list(code = "Q24Equation", kind = "equation",
           text = "{sum(Q13MultiNumeric_1.NAOK, Q13MultiNumeric_2.NAOK, Q13MultiNumeric_3.NAOK)}")
    ))
  ),
  quotas = list(
    list(name = "Refus de participer", question = "Q01SingleOther", code = "2",
         message = "Vous avez indiqué ne pas souhaiter participer. Le questionnaire s'arrête ici. Merci.")
  )
)

write_lss(spec, out)

# Round-trip control: a warning here (newer DBVersion, unreadable section) is a bug.
warned <- character()
lss <- withCallingHandlers(
  read_lss(out),
  warning = function(w) {
    warned <<- c(warned, class(w)[1L])
    invokeRestart("muffleWarning")
  }
)
if (length(warned)) {
  stop("read_lss() warned on the generated file: ", paste(warned, collapse = ", "))
}

# The items of a ranking are subquestions of type R, as LimeSurvey 7.14.0
# stores and exports them, and no answer row belongs to a ranking.
check_rankings <- function(lss, what) {
  rk <- lss$questions$qid[lss$questions$type == "R"]
  if (any(lss$answers$qid %in% rk)) {
    stop(what, ": a ranking stores answer rows")
  }
  sq <- lss$subquestions[lss$subquestions$parent_qid %in% rk, , drop = FALSE]
  if (!nrow(sq) || any(sq$type != "R") || any(sq$relevance != "1")) {
    stop(what, ": the items of a ranking are not subquestions of type R")
  }
  nrow(sq)
}
n_items <- check_rankings(lss, "validation file")

kinds <- unlist(lapply(spec$groups, function(g) {
  vapply(g$questions, function(q) q$kind, character(1))
}))
missing <- setdiff(lss_kinds$kind, kinds)
if (length(missing)) {
  stop("kinds not exercised: ", paste(missing, collapse = ", "))
}

cat(sprintf(
  "OK  %s\n    %d bytes | %d questions | %d groups | %d kinds | %d quota | %d ranking items as subquestions | DBVersion %s\n",
  normalizePath(out, winslash = "/"), file.size(out), length(kinds),
  length(spec$groups), length(unique(kinds)), length(spec$quotas), n_items,
  lss$db_version
))

# Eyeball fixture for the Word authoring form: the same validation spec
# rendered as a form document. Written only when the rendering Suggests are
# installed, so the .lss part of this script never depends on them. The file
# is git-ignored by the repository-wide `*.docx` pattern.
if (requireNamespace("officer", quietly = TRUE) &&
    requireNamespace("flextable", quietly = TRUE)) {
  form_out <- file.path(out_dir, "lssdoc_0.4.0_form.docx")
  write_form_docx(spec, form_out, lang = "fr")
  cat(sprintf("OK  %s\n    %d bytes | form contract version %d\n",
              normalizePath(form_out, winslash = "/"), file.size(form_out),
              LSS_FORM_VERSION))
} else {
  cat("SKIP form document: officer / flextable not installed\n")
}

# ---- emission multilingue ---------------------------------------------------
# Le pendant bilingue du fichier ci-dessus : les memes 24 types, declares en
# francais ET en anglais, pour le test d'import manuel de l'emission
# multilingue. Construit a partir de la spec-exemple du paquet, donc avec les
# formulations qu'affiche le gabarit Word vierge.
bi_out <- file.path(out_dir, "lssdoc_0.4.0_bilingual.lss")
bi_langs <- c("fr", "en")
bi_spec <- lss_example_spec(languages = bi_langs)

write_lss(bi_spec, bi_out)

bi_warned <- character()
bi <- withCallingHandlers(
  read_lss(bi_out),
  warning = function(w) {
    bi_warned <<- c(bi_warned, class(w)[1L])
    invokeRestart("muffleWarning")
  }
)
if (length(bi_warned)) {
  stop("read_lss() warned on the bilingual file: ",
       paste(bi_warned, collapse = ", "))
}
# <languages> is written in LimeSurvey's own order -- additional languages
# first, base language last -- so check the set, and the base language where
# LimeSurvey keeps it: surveys.language.
if (!setequal(bi$languages, bi_langs)) {
  stop("bilingual file declares ", paste(bi$languages, collapse = ", "),
       " instead of ", paste(bi_langs, collapse = ", "))
}
if (!identical(bi$base_language, bi_langs[[1L]])) {
  stop("bilingual file has base language ", bi$base_language,
       " instead of ", bi_langs[[1L]])
}
if (!identical(bi$surveys$additional_languages[[1L]], "en")) {
  stop("bilingual file does not carry 'en' in additional_languages")
}
for (sect in c("survey_language_settings", "group_l10ns", "question_l10ns",
               "answer_l10ns", "quota_languagesettings")) {
  col <- if (identical(sect, "survey_language_settings")) {
    "surveyls_language"
  } else if (identical(sect, "quota_languagesettings")) {
    "quotals_language"
  } else {
    "language"
  }
  seen <- sort(unique(bi[[sect]][[col]]))
  if (!identical(seen, sort(bi_langs))) {
    stop(sect, " covers ", paste(seen, collapse = ", "), " only")
  }
}
invisible(check_rankings(bi, "bilingual file"))
bi_audit <- audit_lss(bi)
bi_missing <- sum(bi_audit$findings$check == "missing_translation")
if (bi_missing) {
  stop(bi_missing, " missing-translation finding(s) on the bilingual file")
}

cat(sprintf(
  "OK  %s\n    %d bytes | %d languages | %d l10n rows | 0 missing translation\n",
  normalizePath(bi_out, winslash = "/"), file.size(bi_out), length(bi$languages),
  nrow(bi$question_l10ns) + nrow(bi$answer_l10ns) + nrow(bi$group_l10ns)
))

if (requireNamespace("officer", quietly = TRUE) &&
    requireNamespace("flextable", quietly = TRUE)) {
  bi_form_out <- file.path(out_dir, "lssdoc_0.4.0_bilingual_form.docx")
  write_form_docx(bi_spec, bi_form_out, lang = "fr")
  cat(sprintf("OK  %s\n    %d bytes | form contract version %d\n",
              normalizePath(bi_form_out, winslash = "/"),
              file.size(bi_form_out), LSS_FORM_VERSION))
} else {
  cat("SKIP bilingual form document: officer / flextable not installed\n")
}
