*================================================
* 00-codification_brute.do
*
* Intègre les codes CIAP dans membres.dta brute
* AVANT standard_db.do, pour que les sections
* d'apurement (S3, S5, S6) puissent y accéder.
*
* Prérequis : les fichiers Excel de codification
* doivent être présents dans $codification
* (= $document/codification, sous-dossier dédié
* pour ne pas les mélanger aux exports d'erreurs).
* Classeurs attendus : voir la table par trimestre ci-dessous.
* Un nom vide signifie « pas de classeur ce trimestre » : les variables
* correspondantes sont alors créées vides (ex. emploi secondaire au T2 2026).
*================================================

if "$ene_quarter" == "T2_2026" {
    * Codification T2 2026.rar (ENEM-Suite) ; pas de classeur emploi secondaire
    local citp_principal  "codification_emploi_principal_T2_2026.xlsx"
    local citp_secondaire ""
    local citp_pluri      "codification_autre_emploi_T2_2026.xlsx"
    * CIAP T2 2026 : proposition automatique retenue telle quelle (suffixe _auto)
    local ciap_principal  "codification_emploi_principal_T2_2026__ciap_activite_principale_auto.xlsx"
    local ciap_secondaire ""
    local ciap_pluri      "codification_autre_emploi_T2_2026__ciap_pluriactivite_auto.xlsx"
}
else if "$ene_quarter" == "T3_2026" {
    * Codification_V1_V2_V3_08112026.rar (ENEM-Suite) et CIAP T3 2026 (_final)
    local citp_principal  "codification_emploi_principal_T3_2026_v3.xlsx"
    local citp_secondaire "codification_emploi_secondaire_T3_2026.xlsx"
    local citp_pluri      "codification_autre_emploi_T3_2026.xlsx"
    local ciap_principal  "codification_emploi_principal_T3_2026__ciap_activite_principale_final.xlsx"
    local ciap_secondaire "codification_emploi_secondaire_T3_2026__ciap_activite_secondaire_final.xlsx"
    local ciap_pluri      "codification_autre_emploi_T3_2026__ciap_pluriactivite_final.xlsx"
}
else {
    display as error "00-codification_brute.do : pas de classeurs déclarés pour $ene_quarter"
    exit 198
}

foreach fichier in "`citp_principal'" "`citp_secondaire'" "`citp_pluri'" ///
    "`ciap_principal'" "`ciap_secondaire'" "`ciap_pluri'" "referentiel_citp_codes.xlsx" {
    if "`fichier'" == "" continue
    capture confirm file "$codification/`fichier'"
    if _rc {
        display as error "Fichier de codification absent: $codification/`fichier'"
        exit 601
    }
}

use "$datain_brute\membres.dta", clear

capture program drop report_codif_merge
program define report_codif_merge
    args libelle
    quietly count if _merge == 1
    display as text "`libelle': " r(N) " observation(s) de membres sans correspondance codification."
    quietly count if _merge == 2
    display as text "`libelle': " r(N) " cle(s) de codification hors membres ignoree(s)."
end

* ---- 1. Emploi principal : code_citp_emp_principal ----

preserve
    import excel "$codification/`citp_principal'", ///
        sheet("Emploi_principal") firstrow clear

    destring membres__id, replace force
    drop if missing(interview__key)
    keep interview__key membres__id code_citp_emp_principal
    isid interview__key membres__id

    save "$datatemp\codif_emploi_principal.dta", replace
restore

cap drop code_citp_emp_principal
cap drop _merge
merge 1:1 interview__key membres__id using "$datatemp\codif_emploi_principal.dta", ///
    keepus(code_citp_emp_principal)
report_codif_merge "CITP emploi principal"
drop if _merge == 2
cap drop _merge

* ---- 2. Emploi secondaire : code_citp_emp_secondaire ----

cap drop code_citp_emp_secondaire
if "`citp_secondaire'" == "" {
    display as text "CITP emploi secondaire : pas de classeur pour $ene_quarter, variable créée vide."
    gen code_citp_emp_secondaire = ""
}
else {

    preserve
        import excel "$codification/`citp_secondaire'", ///
            sheet("Emploi_secondaire") firstrow clear

        destring membres__id, replace force
        drop if missing(interview__key)
        keep interview__key membres__id code_citp_emp_secondaire
        isid interview__key membres__id

        save "$datatemp\codif_emploi_secondaire.dta", replace
    restore

    cap drop code_citp_emp_secondaire
    cap drop _merge
    merge 1:1 interview__key membres__id using "$datatemp\codif_emploi_secondaire.dta", ///
        keepus(code_citp_emp_secondaire)
    report_codif_merge "CITP emploi secondaire"
    drop if _merge == 2
    cap drop _merge
}

* ---- 3. Pluriactivité : code_citp_autre_emploi → reshape wide ----

preserve
    import excel "$codification/`citp_pluri'", ///
        sheet("Autre_emploi") firstrow clear

    destring membres__id r_activite_s__id, replace force
    drop if missing(interview__key)
    keep interview__key membres__id r_activite_s__id code_citp_autre_emploi
    isid interview__key membres__id r_activite_s__id

    reshape wide code_citp_autre_emploi, i(interview__key membres__id) j(r_activite_s__id)

    cap rename code_citp_autre_emploi1 pluriactivite1_codif
    cap rename code_citp_autre_emploi2 pluriactivite2_codif
    cap rename code_citp_autre_emploi3 pluriactivite3_codif
    cap rename code_citp_autre_emploi4 pluriactivite4_codif
    cap rename code_citp_autre_emploi5 pluriactivite5_codif

    save "$datatemp\codif_pluriactivite.dta", replace
restore

cap drop pluriactivite1_codif pluriactivite2_codif pluriactivite3_codif ///
         pluriactivite4_codif pluriactivite5_codif
cap drop _merge
merge 1:1 interview__key membres__id using "$datatemp\codif_pluriactivite.dta"
report_codif_merge "CITP pluriactivite"
drop if _merge == 2
cap drop _merge

* ---- 4. CIAP emploi secondaire ----
cap drop CodeCIAPactivite_sec
if "`ciap_secondaire'" == "" {
    display as text "CIAP emploi secondaire : pas de classeur pour $ene_quarter, variable créée vide."
    gen CodeCIAPactivite_sec = ""
}
else {
    preserve
        import excel "$codification/`ciap_secondaire'", ///
            sheet("Sheet1") firstrow clear
        cap rename Codeactivité CodeCIAPactivite_sec
        cap rename CodeactivitÃ© CodeCIAPactivite_sec
        keep interview__key membres__id CodeCIAPactivite_sec
        destring membres__id, replace force
        drop if missing(interview__key)
        isid interview__key membres__id
        save "$datatemp\codif_ciap_secondaire.dta", replace
    restore
    cap drop CodeCIAPactivite_sec
    cap drop _merge
    merge 1:1 interview__key membres__id using "$datatemp\codif_ciap_secondaire.dta", keepus(CodeCIAPactivite_sec)
    report_codif_merge "CIAP emploi secondaire"
    drop if _merge == 2
    cap drop _merge
}

* ---- 5. CIAP pluriactivite ----
preserve
    import excel "$codification/`ciap_pluri'", ///
        sheet("Sheet1") firstrow clear
    cap rename Code CodeCIAPactivite_pluri
    keep interview__key membres__id r_activite_s__id CodeCIAPactivite_pluri
    destring membres__id r_activite_s__id, replace force
    drop if missing(interview__key)
    isid interview__key membres__id r_activite_s__id
    reshape wide CodeCIAPactivite_pluri, i(interview__key membres__id) j(r_activite_s__id)
    save "$datatemp\codif_ciap_pluri.dta", replace
restore
cap drop CodeCIAPactivite_pluri*
cap drop _merge
merge 1:1 interview__key membres__id using "$datatemp\codif_ciap_pluri.dta"
report_codif_merge "CIAP pluriactivite"
drop if _merge == 2
cap drop _merge

* ---- 6. CIAP emploi principal ----
preserve
    import excel "$codification/`ciap_principal'", ///
        sheet("Sheet1") firstrow clear
    cap rename Codeactivité CodeCIAPactivité
    cap rename CodeactivitÃ© CodeCIAPactivité
    keep interview__key membres__id CodeCIAPactivité
    destring membres__id, replace force
    drop if missing(interview__key)
    isid interview__key membres__id
    save "$datatemp\codif_ciap_principal.dta", replace
restore

cap drop CodeCIAPactivité
cap drop _merge
merge 1:1 interview__key membres__id using "$datatemp\codif_ciap_principal.dta", keepus(CodeCIAPactivité)
report_codif_merge "CIAP emploi principal"
drop if _merge == 2
cap drop _merge


* ---- 7. Creation des variables branches a partir de CodeCIAPactivité ----
cap drop Code_1er
gen Code_1er=substr(CodeCIAPactivité,1,1)

cap drop branche2
gen branche2=99 if Code_1er != ""
replace branche2=1  if Code_1er=="A"
replace branche2=2  if inlist(Code_1er, "B", "C", "D", "E", "F")
replace branche2=3  if inlist(Code_1er, "G", "H", "I", "J", "K", "L", "M", "N") | inlist(Code_1er, "O", "P", "Q", "R", "S", "T")

lab var branche2 "Branche d'activité 2"
cap label drop branche
label define branche 1 "Secteur primaire" 2 "Secteur secondaire" 3 "Secteur tertiaire" 99 "Non-classés"
label values branche2 branche

cap drop branche1
gen branche1=4 if Code_1er != ""
replace branche1=1  if Code_1er=="A"
replace branche1=2  if inlist(Code_1er, "B", "C")
replace branche1=3  if Code_1er=="G"

lab var branche1 "Branche d'activité 1"
cap label drop branche1
label define branche1 1 "Agriculture" 2 "Industrie" 3 "Commerce" 4 "Autre service"
label values branche1 branche1


* ---- 8. Labels de la codification ----
cap label drop codification
preserve
    import excel "$codification\referentiel_citp_codes.xlsx", firstrow clear
    local n_obs = _N
    forvalues i = 1/`n_obs' {
        local val = code[`i']
        local lab = libelle[`i']
        label define codification `val' "`lab'", add
    }
restore

* ---- 9. Finalisation et sauvegarde ----
cap destring code_citp_emp_principal, replace force
cap destring code_citp_emp_secondaire, replace force
forvalues i=1/5 {
    cap destring pluriactivite`i'_codif, replace force
}

label values code_citp_emp_principal codification 
label values code_citp_emp_secondaire codification
label values pluriactivite*_codif codification

label var code_citp_emp_principal "Emploi principal codifié"
label var code_citp_emp_secondaire "Emploi secondaire codifié"
label var CodeCIAPactivite_sec "Activite secondaire codifiee (CIAP)"
forvalues i=1/5 {
    cap label var pluriactivite`i'_codif "Pluriactivité `i' codifiée"
    cap label var CodeCIAPactivite_pluri`i' "Activite `i' de pluriactivite codifiee (CIAP)"
}

save_brute_membres_safe
