# The LimeSurvey release the package follows, and its schema version.
# `write_lss()` emits `LSS_DBVERSION` as `<DBVersion>`. The two change
# together: LimeSurvey 7.14.0 has DBVersion 724
# (`application/config/version.php` of the release). Bump them here -- and
# only here -- when the package follows a newer LimeSurvey, and record the
# bump in NEWS.md.
LSS_DBVERSION <- "724"
LSS_LIMESURVEY_VERSION <- "7.14.0"

# The newest LimeSurvey release whose `.lss` files have, as far as the
# package knows, the structure of `LSS_LIMESURVEY_VERSION`. `read_lss()`
# reads a file up to this DBVersion without a warning, and its messages
# name this release. LimeSurvey 7.15.0 has DBVersion 725: its database
# update `Update_725.php` is empty ("Compatibility update for cloud"), and
# the code that exports and imports the survey structure did not change
# from 7.14.0. When LimeSurvey releases a newer version, read its database
# updates and that code. Bump these two if the structure is the same, and
# the two above as well, with the writer, if it changed.
LSS_DBVERSION_READ <- "725"
LSS_LIMESURVEY_VERSION_READ <- "7.15.0"

# Version of the Word authoring form contract. `write_form_docx()` stores the
# current version as the custom document property `lssdoc-template-version`,
# and the reader reads every version from 1 to the current one. Version 2
# only adds to version 1 (the Encrypted row, the caption of the default
# position of "Other" on a single choice, two filter forms), so a version-1
# form parses with the same labels. A later version is refused rather than
# parsed against row labels this version does not know; a version that
# changes a label instead of adding one would have to narrow that range.
# Bump this constant here -- and only here -- whenever a row label, a
# reserved word, a value vocabulary or the block layout changes
# incompatibly, and record the bump in NEWS.md.
LSS_FORM_VERSION <- 2L

# Default values for the `surveys` and `surveys_languagesettings` sections
# of an emitted `.lss` file.
#
# Provenance: a real export of LimeSurvey 7.0.0-beta1 (DBVersion 700),
# scrubbed of anything dated, personal, or instance-specific: no expiry or
# start date, no last-modified stamp, admin and bounce addresses left to
# "inherit", e-mail templates left empty (LimeSurvey lets them be filled in
# the interface). Inventing these ~60 fields instead of copying them from a
# real export is the surest way to produce an import that LimeSurvey
# accepts in appearance and silently amputates.
#
# The fields follow the `surveys` table of LimeSurvey 7.14.0
# (`installer/create-database.php`): `nokeyboard` and `othersettings`,
# which that table does not have, are left out; `savequotaexit`,
# `showregisterpolicy`, `showtokenpolicy`, `preselectnoanswer` and `code`,
# which the beta did not have, take the defaults of a fresh 7.14.0
# installation and sit where that table has them among their neighbours.
# `code`, the "Internal title" of the survey (7.14.0, `Update_723`), is a
# NULL column like `expires` and `startdate` and is written empty as they
# are.
# `welcome_image` is not written: an export writes nothing for an empty
# value.
#
# Runtime fields (survey id, language, title, welcome and end texts) are
# not listed here: `write_lss()` sets them from the spec.

lss_default_surveys_fields <- list(
  gsid = "1",
  admin = "inherit",
  expires = "",
  adminemail = "inherit",
  anonymized = "N",
  format = "G",
  savetimings = "N",
  template = "vanilla",
  language = "fr",
  additional_languages = "",
  datestamp = "I",
  usecookie = "Y",
  allowregister = "I",
  allowsave = "N",
  autonumber_start = "2",
  autoredirect = "I",
  allowprev = "Y",
  printanswers = "I",
  ipaddr = "N",
  refurl = "N",
  savequotaexit = "N",
  showsurveypolicynotice = "0",
  showregisterpolicy = "I",
  showtokenpolicy = "I",
  publicstatistics = "I",
  publicgraphs = "I",
  listpublic = "I",
  htmlemail = "I",
  sendconfirmation = "I",
  tokenanswerspersistence = "I",
  assessments = "I",
  usecaptcha = "E",
  usetokens = "N",
  bounce_email = "inherit",
  attributedescriptions = "",
  emailresponseto = "inherit",
  emailnotificationto = "inherit",
  tokenlength = "-1",
  showxquestions = "N",
  showgroupinfo = "I",
  shownoanswer = "N",
  preselectnoanswer = "I",
  showqnumcode = "I",
  bouncetime = "",
  bounceprocessing = "N",
  bounceaccounttype = "",
  bounceaccounthost = "",
  bounceaccountpass = "",
  bounceaccountencryption = "",
  bounceaccountuser = "",
  showwelcome = "I",
  showprogress = "N",
  questionindex = "-1",
  navigationdelay = "-1",
  alloweditaftercompletion = "I",
  googleanalyticsstyle = "0",
  googleanalyticsapikey = "",
  tokenencryptionoptions = "{ \"enabled\":\"Y\",\"columns\":{ \"firstname\":\"N\",\"lastname\":\"N\",\"email\":\"N\" } }",
  ipanonymize = "Y",
  access_mode = "O",
  lastmodified = "",
  code = "",
  startdate = ""
)

lss_default_language_settings <- list(
  surveyls_policy_error = "",
  surveyls_email_invite_subj = "",
  surveyls_email_invite = "",
  surveyls_email_remind_subj = "",
  surveyls_email_remind = "",
  surveyls_email_register_subj = "",
  surveyls_email_register = "",
  surveyls_email_confirm_subj = "",
  surveyls_email_confirm = "",
  surveyls_dateformat = "5",
  surveyls_attributecaptions = "",
  email_admin_notification_subj = "",
  email_admin_notification = "",
  email_admin_responses_subj = "",
  email_admin_responses = "",
  surveyls_numberformat = "1",
  attachments = "",
  surveyls_alias = "",
  surveyls_description = "",
  surveyls_policy_notice = "",
  surveyls_policy_notice_label = "",
  surveyls_url = "",
  surveyls_urldescription = ""
)
