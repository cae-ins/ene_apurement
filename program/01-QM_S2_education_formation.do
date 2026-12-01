*******************************************************************************
*      VERIFICATION ET TRAITEMENT DE LA SECTION "EDUCATION ET FORMATION"      *
*      ENQUETE EMPLOI - VOLET MENAGE (ENEM) - T2 2026                         *
*                                                                             *
*      RESPONSABLE : DIABATE BEN ISMAEL                                       *
*                                                                             *
*      Bases  : QM_S2_education_formation.dta, QX_EEC_VF.dta, membres.dta    *
*      Sortie : $standard_menage\QM_S2_education_formation.dta                *
*      Erreurs: $folderpath/document/Erreur_*.xlsx                            *
*                                                                             *
*******************************************************************************

*==============================================================================*
*  0. PREPARATION
*==============================================================================*

*--- Programme d'exportation : n'exporte que s'il y a au moins un cas
*    (évite l'erreur r(2000) de export excel quand la sélection est vide)
cap program drop export_err
program define export_err
	syntax varlist [if] , Fichier(string)
	quietly count `if'
	local n = r(N)
	if `n' > 0 {
		export excel `varlist' using "$folderpath/document/`fichier'.xlsx" `if', firstrow(varlabels) replace
		display as text "   -> `n' cas exportés dans `fichier'.xlsx"
	}
	else display as text "   -> RAS : aucun cas pour `fichier'"
end

*--- Année de l'enquête (borne supérieure des années d'obtention de diplôme)
local annee_enq = 2026

*--- Ouverture et fusion des bases
use "$datain_standard\QM_S2_education_formation.dta", clear
// 21 921 individus

merge m:1 interview__key using "$brute_menage_work", keepus(V1interviewkey rgmen HH01 HH2 HH2A HH4 HH8 HH12 HH13 rghab hh)
keep if _merge == 3
drop _merge

* NB : membre_id_v1, Cohorte1 et cle_individu sont déjà dans la base éducation
merge 1:1 interview__key membres__id using "$datain_brute\membres.dta", keepus(AgeAnnee Statut_Res M5 M6_A M7 M4Confirm)
keep if _merge == 3
drop _merge
// 21 921 individus après fusion (aucune perte)

*--- Variables d'identification reprises dans tous les exports
local id interview__key membres__id M0 Cohorte1 HH2 HH12 HH13 rgmen

*--- Variable commentaire (les commentaires s'ajoutent les uns aux autres)
cap drop commentaire
gen commentaire = ""

*--- Nouveau membre (pas d'identifiant du passage précédent)
cap drop nouveau
gen nouveau = (membre_id_v1 == "##N/A##")
// 413 nouveaux membres (Cohorte1 = "##N/A##")

*--- Ordre des niveaux d'études (pour comparer EF3, EF7 et EF11)
//  0 Aucun, 1 Préscolaire, 2 Primaire, 3 Secondaire I (gén. ou tech.),
//  4 Secondaire II (gén. ou tech.), 5 Sup. court, 6 Licence, 7 Master 1,
//  8 Master 2, 9 Doctorat, 10 Post doctorat
cap program drop ordre_niveau
program define ordre_niveau
	args niveau ordre
	cap drop `ordre'
	recode `niveau' (0 = 0) (1 = 1) (2 = 2) (3 4 = 3) (5 6 = 4) (7 = 5) (8 = 6) (9 = 7) (10 = 8) (11 = 9) (12 = 10) (else = .), gen(`ordre')
end

*--- Contrôle préalable : doublons de l'identifiant individuel
cap drop dup_cle
duplicates tag cle_individu if cle_individu != "##N/A##" & cle_individu != "", gen(dup_cle)
count if dup_cle > 0 & !missing(dup_cle)
// 270 individus (90 ménages) : un même ménage du panel a été enquêté dans deux
// interviews différentes (interview__key différents, même cle_individu).
// A arbitrer avec le superviseur avant la tabulation (pas de suppression ici).
export_err `id' cle_individu AgeAnnee M5 Statut_Res if dup_cle > 0 & !missing(dup_cle), fichier(Erreur_doublon_cle_individu)

*--- Contrôle préalable de l'âge
count if (AgeAnnee < 0 | AgeAnnee > 120) & !missing(AgeAnnee)
// 4 individus avec un âge aberrant (-9998, 1962 et 2003) : à revoir dans la section membres
export_err `id' AgeAnnee M6_A M7 Statut_Res if (AgeAnnee < 0 | AgeAnnee > 120) & !missing(AgeAnnee), fichier(Erreur_Age_aberrant)


*==============================================================================*
*  EF1 : a-t-il/elle déjà fréquenté une école ?
*  Champ : AgeAnnee >= 3 & Statut_Res == 1
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF1) & AgeAnnee >= 3 & !missing(AgeAnnee) & Statut_Res == 1
// 329 individus pour qui la variable n'a pas été renseignée, répartis dans 93 ménages
// dont 78 ménages où la section n'a été remplie pour aucun membre

cap drop nb_EF1 section_vide
bysort interview__key : egen nb_EF1 = total(!missing(EF1))
gen section_vide = (nb_EF1 == 0)
label var section_vide "Section éducation vide pour tout le ménage"

replace commentaire = commentaire + "EF1 non renseigné; " if missing(EF1) & AgeAnnee >= 3 & !missing(AgeAnnee) & Statut_Res == 1
export_err `id' EF1 AgeAnnee Statut_Res section_vide commentaire if missing(EF1) & AgeAnnee >= 3 & !missing(AgeAnnee) & Statut_Res == 1, fichier(Erreur_EF1_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF1) & (AgeAnnee < 3 | missing(AgeAnnee) | Statut_Res != 1)
// RAS

** Problème 3 : valeurs s'écartant des valeurs prévues
count if !inlist(EF1, 1, 2) & !missing(EF1)
// RAS


*==============================================================================*
*  EF2 : type d'école fréquentée pour la dernière fois
*  Champ : EF1 == 1 & nouveau membre
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF2) & EF1 == 1 & nouveau == 1
// RAS

replace commentaire = commentaire + "EF2 non renseigné; " if missing(EF2) & EF1 == 1 & nouveau == 1
export_err `id' EF1 EF2 AgeAnnee membre_id_v1 commentaire if missing(EF2) & EF1 == 1 & nouveau == 1, fichier(Erreur_EF2_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF2) & (EF1 != 1 | nouveau != 1)
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF2, 1, 4) & !missing(EF2)
// RAS


*==============================================================================*
*  EF3 : plus haut niveau d'études atteint
*  Champ : EF1 == 1   -   Modalités : 0 (aucun niveau) à 12 (post doctorat)
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF3) & EF1 == 1
// 5 individus

replace commentaire = commentaire + "EF3 non renseigné; " if missing(EF3) & EF1 == 1
export_err `id' EF1 EF3 AgeAnnee Statut_Res commentaire if missing(EF3) & EF1 == 1, fichier(Erreur_EF3_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF3) & EF1 != 1
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF3, 0, 12) & !missing(EF3)
// RAS

** Problème 4 : cohérence EF1 / EF3 (a fréquenté l'école mais "Aucun niveau")
count if EF3 == 0 & EF1 == 1
// 47 individus : à vérifier sur le terrain (EF4 n'est pas renseigné pour eux)

replace commentaire = commentaire + "EF1=Oui mais EF3=Aucun niveau; " if EF3 == 0 & EF1 == 1
export_err `id' EF1 EF3 EF6 EF7 AgeAnnee commentaire if EF3 == 0 & EF1 == 1, fichier(Erreur_EF3_aucun_niveau)

** Problème 5 : vraisemblance âge / niveau
count if inrange(EF3, 3, 12) & AgeAnnee < 10 & !missing(AgeAnnee)
// 26 enfants de moins de 10 ans déclarés au moins au secondaire (dont 4 au
// secondaire 2nd cycle). Ce n'est pas normal.

replace commentaire = commentaire + "Moins de 10 ans au secondaire ou plus (EF3); " if inrange(EF3, 3, 12) & AgeAnnee < 10 & !missing(AgeAnnee)
export_err `id' EF1 EF3 EF4 EF4_1 AgeAnnee commentaire if inrange(EF3, 3, 12) & AgeAnnee < 10 & !missing(AgeAnnee), fichier(Erreur_EF3_vraisemblance)

count if inrange(EF3, 7, 12) & AgeAnnee < 15 & !missing(AgeAnnee)
// RAS (aucun enfant de moins de 15 ans au supérieur)

*--- Correction :
// Les enfants de moins de 10 ans déclarés au secondaire ou plus sont ramenés au
// primaire, sans diplôme. La classe achevée est fixée selon l'âge théorique
// (entrée au CP1 à 6 ans) : 3-6 ans -> aucune classe ; 7 ans -> CP1 ; 8 ans -> CP2 ; 9 ans -> CE1

cap drop corr_EF3_age
gen corr_EF3_age = (inrange(EF3, 3, 12) & AgeAnnee < 10 & !missing(AgeAnnee) & EF1 == 1)

replace EF3   = 2 if corr_EF3_age == 1
replace EF4   = 0 if corr_EF3_age == 1 & inrange(AgeAnnee, 3, 6)
replace EF4   = 4 if corr_EF3_age == 1 & AgeAnnee == 7
replace EF4   = 5 if corr_EF3_age == 1 & AgeAnnee == 8
replace EF4   = 6 if corr_EF3_age == 1 & AgeAnnee == 9
replace EF4_1 = 0 if corr_EF3_age == 1
// Les variables EF4_3a, EF4_3, EF4_3_AUT et EF4_4 sont vidées dans la partie
// "Nettoyage des filtres" en fin de programme

drop corr_EF3_age


*==============================================================================*
*  EF4 : classe la plus élevée achevée avec succès
*  Champ effectif T2 : EF1 == 1 & 2 <= EF3 <= 12  (non posée pour "Aucun niveau"
*  et "Préscolaire")   -   Modalités : 0 à 22
*  (0 Aucune classe, 1-3 préscolaire, 4 CP1 ... 9 CM2, 10 6ème ... 13 3ème,
*   14 2nde, 15 1ère, 16 Tle, 17 BAC+1, 18 BAC+2, 19 BAC+3, 20 BAC+4,
*   21 BAC+5, 22 Doctorat ou plus)
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF4) & EF1 == 1 & inrange(EF3, 2, 12)
// RAS

replace commentaire = commentaire + "EF4 non renseigné; " if missing(EF4) & EF1 == 1 & inrange(EF3, 2, 12)
export_err `id' EF1 EF3 EF4 AgeAnnee commentaire if missing(EF4) & EF1 == 1 & inrange(EF3, 2, 12), fichier(Erreur_EF4_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF4) & (EF1 != 1 | !inrange(EF3, 2, 12))
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF4, 0, 22) & !missing(EF4)
// RAS

** Problème 4 : cohérence entre le niveau (EF3) et la classe achevée (EF4)
// Bornes admises (classe achevée = classe du niveau, ou dernière classe du niveau précédent) :
//  EF3=2 Primaire           : 0-9
//  EF3=3/4 Secondaire I     : 9-13     EF3=5/6 Secondaire II       : 13-16
//  EF3=7 Supérieur court    : 16-18    EF3=8 Licence               : 16-19
//  EF3=9 Master 1           : 18-20    EF3=10 Master 2/DEA/DESS    : 18-21
//  EF3=11/12 Doctorat/Post  : 20-22
// NB : le questionnaire est plus permissif (ex. Licence admise dès la 2nde) ;
//      on garde les bornes théoriques du T3 pour la comparabilité.

cap drop EF4_min EF4_max
recode EF3 (2 = 0) (3 4 = 9) (5 6 = 13) (7 8 = 16) (9 10 = 18) (11 12 = 20) (else = .), gen(EF4_min)
recode EF3 (2 = 9) (3 4 = 13) (5 6 = 16) (7 = 18) (8 = 19) (9 = 20) (10 = 21) (11 12 = 22) (else = .), gen(EF4_max)

count if !inrange(EF4, EF4_min, EF4_max) & !missing(EF4, EF4_min)
// 4 incohérences, toutes en Master 1 : 3 avec BAC+5 et 1 avec BAC+1

replace commentaire = commentaire + "Incohérence EF3/EF4; " if !inrange(EF4, EF4_min, EF4_max) & !missing(EF4, EF4_min)
export_err `id' EF3 EF4 AgeAnnee commentaire if !inrange(EF4, EF4_min, EF4_max) & !missing(EF4, EF4_min), fichier(Erreur_EF4_coherence)

*--- Correction : classe ramenée dans les bornes du niveau
// (la règle T3 "préscolaire ayant achevé une classe du primaire" est sans objet
//  au T2 puisque EF4 n'est pas posée au préscolaire)
replace EF4 = EF4_min if EF4 < EF4_min & !missing(EF4, EF4_min)
replace EF4 = EF4_max if EF4 > EF4_max & !missing(EF4, EF4_max)

count if !inrange(EF4, EF4_min, EF4_max) & !missing(EF4, EF4_min)
// 0 après correction

drop EF4_min EF4_max


*==============================================================================*
*  EF4_1 : diplôme le plus élevé obtenu
*  Champ : EF4 renseigné   -   Modalités : 0 Aucun, 1 CEPE, 2 BEPC/BEP/CAP,
*  3 BAC/BT, 4 BTS/DEUG 2, 5 Licence/Bachelor, 6 Master/DESS, 7 Doctorat
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF4_1) & !missing(EF4)
// 1 individu : correction "Aucun" plus bas

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF4_1) & missing(EF4)
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF4_1, 0, 7) & !missing(EF4_1)
// RAS

** Problème 4 : cohérence classe achevée (EF4) / diplôme (EF4_1)
// Diplôme maximum possible selon la classe achevée :
//  EF4 0-8 -> Aucun ; 9-12 -> CEPE ; 13-15 -> BEPC ; 16-17 -> BAC ; 18 -> BTS/DEUG ;
//  19 -> Licence ; 20-21 -> Master (Maîtrise à BAC+4) ; 22 -> Doctorat
// NB T2 : BAC+4 avec le diplôme Master/DESS est désormais admis (Maîtrise),
//      ce que le T3 ramenait à tort à la Licence.

cap drop EF4_1_max
recode EF4 (0/8 = 0) (9/12 = 1) (13/15 = 2) (16 17 = 3) (18 = 4) (19 = 5) (20 21 = 6) (22 = 7) (else = .), gen(EF4_1_max)

count if EF4_1 > EF4_1_max & !missing(EF4_1, EF4_1_max)
// 11 individus : 7 à BAC+2 avec une Licence, 4 à BAC+3 avec un Master

replace commentaire = commentaire + "Diplôme EF4_1 trop élevé pour la classe EF4; " if EF4_1 > EF4_1_max & !missing(EF4_1, EF4_1_max)
export_err `id' EF3 EF4 EF4_1 AgeAnnee commentaire if EF4_1 > EF4_1_max & !missing(EF4_1, EF4_1_max), fichier(Erreur_EF4_1_coherence)

// Contrôle du questionnaire (W1) : au-delà de la Terminale sans aucun diplôme
count if EF4_1 == 0 & EF4 > 16 & !missing(EF4)
// 1 individu

// Au supérieur (EF4 >= BAC+1) le BAC est forcément obtenu
count if EF4_1 < 3 & EF4 >= 17 & !missing(EF4, EF4_1)
// 2 individus

replace commentaire = commentaire + "Supérieur sans le BAC (EF4_1); " if EF4_1 < 3 & EF4 >= 17 & !missing(EF4, EF4_1)
export_err `id' EF3 EF4 EF4_1 AgeAnnee commentaire if EF4_1 < 3 & EF4 >= 17 & !missing(EF4, EF4_1), fichier(Erreur_EF4_1_sup_sans_bac)

// Pour information : CM2 achevé avec succès sans le CEPE (pas corrigé)
count if EF4 == 9 & EF4_1 == 0
// 139 individus

*--- Correction :
replace EF4_1 = 0         if missing(EF4_1) & !missing(EF4)
replace EF4_1 = EF4_1_max if EF4_1 > EF4_1_max & !missing(EF4_1, EF4_1_max)
replace EF4_1 = 3         if EF4_1 < 3 & EF4 >= 17 & !missing(EF4, EF4_1)

drop EF4_1_max


*==============================================================================*
*  EF4_3a / EF4_3 : spécialité du diplôme le plus élevé  -  EF4_3_AUT : autre
*  Champ : EF1 == 1 & EF3 hors (1,2,3) & EF4_1 hors (0,1)
*==============================================================================*

cap drop filtre_EF4_3
gen filtre_EF4_3 = (EF1 == 1 & !inlist(EF3, 1, 2, 3) & !missing(EF3) & !inlist(EF4_1, 0, 1) & !missing(EF4_1))

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if trim(EF4_3a) == "" & filtre_EF4_3 == 1
// 2 individus
count if missing(EF4_3) & filtre_EF4_3 == 1
// 7 individus

replace commentaire = commentaire + "EF4_3 non renseigné; " if missing(EF4_3) & filtre_EF4_3 == 1
export_err `id' EF1 EF3 EF4_1 EF4_3a EF4_3 AgeAnnee commentaire if missing(EF4_3) & filtre_EF4_3 == 1, fichier(Erreur_EF4_3_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF4_3) & filtre_EF4_3 == 0
// 2 individus : conséquence des corrections de EF3/EF4_1 -> vidés dans le nettoyage final

** Problème 3 : valeurs permises (-1 Autre, 0 Pas concerné, 1 à 426)
count if !inrange(EF4_3, -1, 426) & !missing(EF4_3)
// RAS

// Pour information : "PAS CONCERNÉ" choisi alors que la personne a un diplôme >= BEPC
count if EF4_3 == 0 & filtre_EF4_3 == 1
// 1 165 individus (souvent diplômes de l'enseignement général)

** EF4_3_AUT : autre spécialité
count if trim(EF4_3_AUT) == "" & EF4_3 == -1
// RAS
count if trim(EF4_3_AUT) != "" & EF4_3 != -1
// RAS

// "Autre spécialité" qui désigne en réalité l'enseignement général (GENERAL,
// BEPC, BAC enseignement général) : même traitement que "PAS CONCERNÉ"
cap drop aut_up
gen aut_up = ustrupper(ustrtrim(EF4_3_AUT))
count if EF4_3 == -1 & (ustrregexm(aut_up, "G[EÉ]N[EÉ]RAL") | aut_up == "BEPC")
// 19 individus (17 "GENERAL", 1 "BEPC", 1 "BACCALAURÉAT ENSEIGNEMENT GÉNÉRAL")

*--- Correction :
replace EF4_3     = 0  if EF4_3 == -1 & (ustrregexm(aut_up, "G[EÉ]N[EÉ]RAL") | aut_up == "BEPC")
replace EF4_3_AUT = "" if EF4_3 == 0
drop aut_up


*==============================================================================*
*  EF4_4 : année d'obtention du diplôme le plus élevé
*  Champ : EF4_1 != 0   -   Valeurs : 1922 à 2026 ou 9998 (NSP)
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF4_4) & EF4_1 != 0 & !missing(EF4_1)
// 17 individus

replace commentaire = commentaire + "EF4_4 non renseigné; " if missing(EF4_4) & EF4_1 != 0 & !missing(EF4_1)
export_err `id' EF4_1 EF4_4 AgeAnnee commentaire if missing(EF4_4) & EF4_1 != 0 & !missing(EF4_1), fichier(Erreur_EF4_4_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF4_4) & (EF4_1 == 0 | missing(EF4_1))
// 25 individus : diplôme ramené à "Aucun" par les corrections -> vidés dans le nettoyage final

** Problème 3 : valeurs permises
count if (EF4_4 < 1922 | EF4_4 > `annee_enq') & !missing(EF4_4) & EF4_4 != 9998
// 21 individus (16 fois 9999, 999999998, 999999, 20216, 2) : l'agent voulait saisir 9998

*--- Correction :
replace EF4_4 = 9998 if (EF4_4 < 1922 | EF4_4 > `annee_enq') & !missing(EF4_4) & EF4_4 != 9998

** Problème 4 : vraisemblance
// Diplôme obtenu avant ou l'année de la naissance
count if EF4_4 <= M6_A & inrange(M6_A, 1900, `annee_enq') & inrange(EF4_4, 1922, `annee_enq')
// 32 individus

replace commentaire = commentaire + "Année du diplôme <= année de naissance; " if EF4_4 <= M6_A & inrange(M6_A, 1900, `annee_enq') & inrange(EF4_4, 1922, `annee_enq')
export_err `id' EF4_1 EF4_4 M6_A AgeAnnee commentaire if EF4_4 <= M6_A & inrange(M6_A, 1900, `annee_enq') & inrange(EF4_4, 1922, `annee_enq'), fichier(Erreur_EF4_4_coh1)

*--- Correction : année inconnue (9998) plutôt que manquante pour rester dans le filtre
replace EF4_4 = 9998 if EF4_4 <= M6_A & inrange(M6_A, 1900, `annee_enq') & inrange(EF4_4, 1922, `annee_enq')

// Diplôme obtenu entre 1 et 8 ans (peu probable) : exporté pour vérification, pas corrigé
count if inrange(EF4_4 - M6_A, 1, 8) & inrange(M6_A, 1900, `annee_enq') & inrange(EF4_4, 1922, `annee_enq')
// 87 individus

export_err `id' EF4_1 EF4_4 M6_A AgeAnnee if inrange(EF4_4 - M6_A, 1, 8) & inrange(M6_A, 1900, `annee_enq') & inrange(EF4_4, 1922, `annee_enq'), fichier(Erreur_EF4_4_coh2)

// NOUVEAU : diplôme obtenu avant l'âge minimum théorique (hors cas 1-8 ans ci-dessus)
//  CEPE 9 ans ; BEPC 13 ans ; BAC 15 ans ; BTS 17 ans ; Licence 18 ans ;
//  Master 20 ans ; Doctorat 23 ans (marges d'un an par rapport au cursus normal)
cap drop age_dipl age_min_dipl
gen age_dipl = EF4_4 - M6_A if inrange(M6_A, 1900, `annee_enq') & inrange(EF4_4, 1922, `annee_enq')
recode EF4_1 (1 = 9) (2 = 13) (3 = 15) (4 = 17) (5 = 18) (6 = 20) (7 = 23) (else = .), gen(age_min_dipl)

count if age_dipl < age_min_dipl & age_dipl > 8 & !missing(age_dipl, age_min_dipl)
// 41 individus : exportés pour vérification, pas corrigés

export_err `id' EF4 EF4_1 EF4_4 M6_A AgeAnnee age_dipl if age_dipl < age_min_dipl & age_dipl > 8 & !missing(age_dipl, age_min_dipl), fichier(Erreur_EF4_4_age_min)

drop age_dipl age_min_dipl


*==============================================================================*
*  EF5 : raisons de la non-fréquentation scolaire
*  Champ : EF1 == 2   -   Modalités : 1 à 21 (21 = Madrassa, Dougoumakalan...)
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF5) & EF1 == 2
// 1 individu

replace commentaire = commentaire + "EF5 non renseigné; " if missing(EF5) & EF1 == 2
export_err `id' EF1 EF5 AgeAnnee commentaire if missing(EF5) & EF1 == 2, fichier(Erreur_EF5_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF5) & EF1 != 2
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF5, 1, 21) & !missing(EF5)
// RAS

** Problème 4 : vraisemblance
count if EF5 == 15 & EF1 == 2
// RAS ("Etudes achevées" alors que jamais scolarisé)

count if EF5 == 4 & AgeAnnee >= 12 & !missing(AgeAnnee)
// 36 individus de 12 ans ou plus déclarés "Trop jeune"

count if inlist(EF5, 5, 13) & M5 == 1
// 26 hommes avec la raison "Fille (pesanteur culturelle)" ou "Grossesse"

count if EF5 == 3 & AgeAnnee <= 8
// NOUVEAU : 13 enfants de 8 ans ou moins déclarés "Trop âgé"

replace commentaire = commentaire + "EF5 invraisemblable (âge ou sexe); " if (EF5 == 4 & AgeAnnee >= 12 & !missing(AgeAnnee)) | (inlist(EF5, 5, 13) & M5 == 1) | (EF5 == 3 & AgeAnnee <= 8)
export_err `id' EF1 EF5 AgeAnnee M5 commentaire if (EF5 == 4 & AgeAnnee >= 12 & !missing(AgeAnnee)) | (inlist(EF5, 5, 13) & M5 == 1) | (EF5 == 3 & AgeAnnee <= 8), fichier(Erreur_EF5_vraisemblance)
// 75 individus au total


*==============================================================================*
*  EF5_AUTRE : autre raison à préciser   -   Champ : EF5 == 20
*==============================================================================*

count if trim(EF5_AUTRE) == "" & EF5 == 20
// RAS
count if trim(EF5_AUTRE) != "" & EF5 != 20
// RAS
// Pour information : les précisions les plus fréquentes sont "NE SAIT PAS" (48),
// "MANQUE DE MOYEN(S)" (29) et "CHOIX / VOLONTE / DECISION DES PARENTS" (37).
// "MANQUE DE MOYENS" pourrait être recodé en 9 (Ecole trop chère) : non fait, à valider.


*==============================================================================*
*  EF6 : a fréquenté l'école durant l'année scolaire en cours (2025/2026) ?
*  Champ : EF1 == 1 & 3 <= AgeAnnee <= 40
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF6) & EF1 == 1 & inrange(AgeAnnee, 3, 40)
// 5 individus

replace commentaire = commentaire + "EF6 non renseigné; " if missing(EF6) & EF1 == 1 & inrange(AgeAnnee, 3, 40)
export_err `id' EF1 EF6 AgeAnnee commentaire if missing(EF6) & EF1 == 1 & inrange(AgeAnnee, 3, 40), fichier(Erreur_EF6_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF6) & (EF1 != 1 | !inrange(AgeAnnee, 3, 40))
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF6, 1, 2) & !missing(EF6)
// RAS


*==============================================================================*
*  EF7 : niveau d'études actuel (année en cours)
*  Champ : EF6 == 1   -   Modalités : 1 à 12
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF7) & EF6 == 1
// RAS

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF7) & EF6 != 1
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF7, 1, 12) & !missing(EF7)
// NOUVEAU : 1 individu scolarisé cette année avec "Aucun niveau" (EF8 non renseigné)
replace commentaire = commentaire + "EF7=Aucun niveau alors que scolarisé; " if EF7 == 0 & EF6 == 1
export_err `id' EF3 EF6 EF7 EF8 AgeAnnee commentaire if !inrange(EF7, 1, 12) & !missing(EF7), fichier(Erreur_EF7_valeurs)

** Problème 4 : vraisemblance âge / niveau actuel
count if EF7 == 1 & AgeAnnee >= 7 & !missing(AgeAnnee)
// 4 individus de 7 ans ou plus au préscolaire
count if EF7 == 2 & AgeAnnee >= 15 & !missing(AgeAnnee)
// 94 individus de 15 ans ou plus au primaire
count if inrange(EF7, 2, 12) & AgeAnnee < 5
// 43 enfants de moins de 5 ans au primaire ou plus

replace commentaire = commentaire + "Age peu compatible avec EF7; " if (EF7 == 1 & AgeAnnee >= 7 & !missing(AgeAnnee)) | (EF7 == 2 & AgeAnnee >= 15 & !missing(AgeAnnee)) | (inrange(EF7, 2, 12) & AgeAnnee < 5)
export_err `id' EF6 EF7 EF8 AgeAnnee commentaire if (EF7 == 1 & AgeAnnee >= 7 & !missing(AgeAnnee)) | (EF7 == 2 & AgeAnnee >= 15 & !missing(AgeAnnee)) | (inrange(EF7, 2, 12) & AgeAnnee < 5), fichier(Erreur_EF7_vraisemblance)
// 141 individus au total

// Pour information : seuils (souples) du contrôle W1 du questionnaire
count if EF7 == 2 & AgeAnnee >= 12 & !missing(AgeAnnee)
// 661 individus de 12 ans ou plus au primaire
count if inrange(EF7, 3, 6) & AgeAnnee >= 20 & !missing(AgeAnnee)
// 276 individus de 20 ans ou plus au secondaire (cours du soir, reprise d'études...)

count if inrange(EF7, 5, 12) & AgeAnnee <= 10
// 1 enfant de 10 ans ou moins au secondaire 2nd cycle ou plus

*--- Correction : ramené au secondaire 1er cycle (la classe EF8 est revue juste après)
replace EF7 = 3 if inrange(EF7, 5, 12) & AgeAnnee <= 10


*==============================================================================*
*  EF8 : classe actuelle (année en cours)
*  Champ : EF6 == 1   -   Modalités : 0 à 22
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF8) & EF6 == 1
// 1 individu (celui avec EF7 = Aucun niveau)

replace commentaire = commentaire + "EF8 non renseigné; " if missing(EF8) & EF6 == 1
export_err `id' EF6 EF7 EF8 AgeAnnee commentaire if missing(EF8) & EF6 == 1, fichier(Erreur_EF8_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF8) & EF6 != 1
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF8, 0, 22) & !missing(EF8)
// RAS

count if EF8 == 0 & EF6 == 1
// RAS (scolarisé cette année avec "Aucune classe")
export_err `id' EF6 EF7 EF8 AgeAnnee if EF8 == 0 & EF6 == 1, fichier(Erreur_EF8_aucune_classe)

** Problème 4 : cohérence niveau actuel (EF7) / classe actuelle (EF8)
//  EF7=1 : 1-3    EF7=2 : 4-9    EF7=3/4 : 10-13   EF7=5/6 : 14-16
//  EF7=7 : 17-18  EF7=8 : 17-19  EF7=9 : 20        EF7=10 : 20-21   EF7=11/12 : 22

cap drop EF8_min EF8_max EF7_th
recode EF7 (1 = 1) (2 = 4) (3 4 = 10) (5 6 = 14) (7 8 = 17) (9 10 = 20) (11 12 = 22) (else = .), gen(EF8_min)
recode EF7 (1 = 3) (2 = 9) (3 4 = 13) (5 6 = 16) (7 = 18) (8 = 19) (9 = 20) (10 = 21) (11 12 = 22) (else = .), gen(EF8_max)

count if !inrange(EF8, EF8_min, EF8_max) & !missing(EF8, EF8_min) & EF8 != 0
// 5 individus : 1 ramené au secondaire 1er cycle mais en 1ère, 3 en Master 1 à
// BAC+2/BAC+3, 1 en Master 2 à BAC+3

replace commentaire = commentaire + "Incohérence EF7/EF8; " if !inrange(EF8, EF8_min, EF8_max) & !missing(EF8, EF8_min) & EF8 != 0
export_err `id' EF7 EF8 AgeAnnee commentaire if !inrange(EF8, EF8_min, EF8_max) & !missing(EF8, EF8_min) & EF8 != 0, fichier(Erreur_EF8_coherence)

*--- Correction : la classe (plus détaillée) fait foi, le niveau est déduit de la classe
//   (AMELIORATION : on conserve la filière technique 4/6 comme pour EF11)
recode EF8 (1/3 = 1) (4/9 = 2) (10/13 = 3) (14/16 = 5) (17 18 = 7) (19 = 8) (20 = 9) (21 = 10) (22 = 11) (else = .), gen(EF7_th)
replace EF7_th = 4 if EF7_th == 3 & EF7 == 4
replace EF7_th = 6 if EF7_th == 5 & EF7 == 6
replace EF7 = EF7_th if !inrange(EF8, EF8_min, EF8_max) & !missing(EF8, EF8_min, EF7_th) & EF8 != 0

drop EF8_min EF8_max EF7_th

** Problème 5 : cohérence niveau actuel (EF7) / plus haut niveau atteint (EF3)
// AMELIORATION : comparaison sur l'ordre des niveaux. Au T3 la comparaison des
// codes bruts comptait à tort "Secondaire général I (3)" -> "technique I (4)".
ordre_niveau EF3 EF3_ord
ordre_niveau EF7 EF7_ord

count if EF7_ord > EF3_ord & !missing(EF7_ord, EF3_ord)
// 285 individus dont le niveau actuel dépasse le plus haut niveau déclaré
// (302 avec la comparaison brute du T3). Cas typiques : élève en 6ème cette
// année avec EF3 = primaire, élève en 2nde avec EF3 = secondaire I,
// 47 enfants avec EF3 = Aucun niveau / Préscolaire actuellement au primaire

replace commentaire = commentaire + "Niveau actuel EF7 > plus haut niveau EF3; " if EF7_ord > EF3_ord & !missing(EF7_ord, EF3_ord)
export_err `id' EF3 EF4 EF6 EF7 EF8 AgeAnnee commentaire if EF7_ord > EF3_ord & !missing(EF7_ord, EF3_ord), fichier(Erreur_EF7_EF3_coherence)

*--- Correction : le plus haut niveau atteint est au moins le niveau actuel
replace EF3 = EF7 if EF7_ord > EF3_ord & !missing(EF7_ord, EF3_ord)
drop EF3_ord EF7_ord

// Mise en cohérence de EF4 avec le nouveau niveau
cap drop EF4_min
recode EF3 (2 = 0) (3 4 = 9) (5 6 = 13) (7 8 = 16) (9 10 = 18) (11 12 = 20) (else = .), gen(EF4_min)

// a) NOUVEAU : personnes passées de "Aucun niveau"/"Préscolaire" au primaire ou plus,
//    pour qui EF4 n'avait pas été posée : classe achevée = minimum du niveau
count if missing(EF4) & EF1 == 1 & inrange(EF3, 2, 12)
// 99 individus
replace EF4 = EF4_min if missing(EF4) & EF1 == 1 & inrange(EF3, 2, 12)

// b) la classe achevée est au moins la dernière classe du niveau précédent
//    (ex. en 6ème -> CM2 achevé)
count if EF4 < EF4_min & !missing(EF4, EF4_min)
// 29 individus
replace EF4 = EF4_min if EF4 < EF4_min & !missing(EF4, EF4_min)
drop EF4_min

// c) diplôme des 99 individus du point a) : "Aucun"
count if missing(EF4_1) & !missing(EF4)
// 99 individus
replace EF4_1 = 0 if missing(EF4_1) & !missing(EF4)

** Problème 6 : classe achevée (EF4) supérieure à la classe actuelle (EF8)
count if EF4 > EF8 & !missing(EF4, EF8) & EF8 != 0
// 34 individus : exportés pour vérification (pas de correction automatique)

export_err `id' EF3 EF4 EF7 EF8 AgeAnnee if EF4 > EF8 & !missing(EF4, EF8) & EF8 != 0, fichier(Erreur_EF4_EF8_coherence)


*==============================================================================*
*  EF9 : raison de l'arrêt des études pour l'année en cours
*  Champ : EF6 == 2   -   Modalités : 1 à 21
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF9) & EF6 == 2
// RAS

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF9) & EF6 != 2
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF9, 1, 21) & !missing(EF9)
// RAS

** Problème 4 : vraisemblance
count if inlist(EF9, 5, 13) & M5 == 1
// RAS (homme avec la raison "Fille" ou "Grossesse")
count if EF9 == 4 & AgeAnnee >= 12 & !missing(AgeAnnee)
// RAS ("Trop jeune" à 12 ans ou plus)

export_err `id' EF6 EF9 AgeAnnee M5 if (inlist(EF9, 5, 13) & M5 == 1) | (EF9 == 4 & AgeAnnee >= 12 & !missing(AgeAnnee)), fichier(Erreur_EF9_vraisemblance)

** EF9_Aut : autre raison  -  Champ : EF9 == 20
count if trim(EF9_Aut) == "" & EF9 == 20
// RAS
count if trim(EF9_Aut) != "" & EF9 != 20
// RAS


*==============================================================================*
*  EF10 : a fréquenté l'école durant l'année scolaire précédente (2024/2025) ?
*  Champ : EF1 == 1 & 3 <= AgeAnnee <= 40
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF10) & EF1 == 1 & inrange(AgeAnnee, 3, 40)
// 5 individus (les mêmes que EF6)

replace commentaire = commentaire + "EF10 non renseigné; " if missing(EF10) & EF1 == 1 & inrange(AgeAnnee, 3, 40)
export_err `id' EF1 EF10 AgeAnnee commentaire if missing(EF10) & EF1 == 1 & inrange(AgeAnnee, 3, 40), fichier(Erreur_EF10_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF10) & (EF1 != 1 | !inrange(AgeAnnee, 3, 40))
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF10, 1, 2) & !missing(EF10)
// RAS


*==============================================================================*
*  EF11 : niveau d'études durant l'année scolaire précédente
*  Champ : EF10 == 1   -   Modalités : 1 à 12
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF11) & EF10 == 1
// RAS

replace commentaire = commentaire + "EF11 non renseigné; " if missing(EF11) & EF10 == 1
export_err `id' EF10 EF11 AgeAnnee commentaire if missing(EF11) & EF10 == 1, fichier(Erreur_EF11_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF11) & EF10 != 1
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF11, 1, 12) & !missing(EF11)
// RAS
export_err `id' EF10 EF11 EF12 AgeAnnee if !inrange(EF11, 1, 12) & !missing(EF11), fichier(Erreur_EF11_valeurs)

** Problème 4 (NOUVEAU) : vraisemblance âge / niveau de l'an dernier
// Mêmes seuils que EF7, décalés d'un an (l'âge est celui d'aujourd'hui)
count if EF11 == 1 & AgeAnnee >= 8 & !missing(AgeAnnee)
// 10 individus de 8 ans ou plus au préscolaire l'an dernier
count if EF11 == 2 & AgeAnnee >= 16 & !missing(AgeAnnee)
// 62 individus de 16 ans ou plus au primaire l'an dernier
count if inrange(EF11, 2, 12) & AgeAnnee < 5
// 13 enfants de moins de 5 ans au primaire ou plus l'an dernier

replace commentaire = commentaire + "Age peu compatible avec EF11; " if (EF11 == 1 & AgeAnnee >= 8 & !missing(AgeAnnee)) | (EF11 == 2 & AgeAnnee >= 16 & !missing(AgeAnnee)) | (inrange(EF11, 2, 12) & AgeAnnee < 5)
export_err `id' EF10 EF11 EF12 EF7 EF8 AgeAnnee commentaire if (EF11 == 1 & AgeAnnee >= 8 & !missing(AgeAnnee)) | (EF11 == 2 & AgeAnnee >= 16 & !missing(AgeAnnee)) | (inrange(EF11, 2, 12) & AgeAnnee < 5), fichier(Erreur_EF11_vraisemblance)
// 85 individus au total


*==============================================================================*
*  EF12 : classe durant l'année scolaire précédente
*  Champ : EF10 == 1   -   Modalités : 0 à 22
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF12) & EF10 == 1
// RAS

replace commentaire = commentaire + "EF12 non renseigné; " if missing(EF12) & EF10 == 1
export_err `id' EF10 EF11 EF12 AgeAnnee commentaire if missing(EF12) & EF10 == 1, fichier(Erreur_EF12_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF12) & EF10 != 1
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF12, 0, 22) & !missing(EF12)
// RAS

count if EF12 == 0 & EF10 == 1
// 1 individu scolarisé l'an dernier avec "Aucune classe"
export_err `id' EF10 EF11 EF12 AgeAnnee if EF12 == 0 & EF10 == 1, fichier(Erreur_EF12_aucune_classe)

** Problème 4 : cohérence classe actuelle (EF8) / classe de l'an dernier (EF12)
count if EF8 > EF12 + 1 & !missing(EF8, EF12)
// 28 individus qui ont sauté au moins une classe en un an

replace commentaire = commentaire + "Saut de classe EF12->EF8; " if EF8 > EF12 + 1 & !missing(EF8, EF12)
export_err `id' EF8 EF11 EF12 EF14 AgeAnnee commentaire if EF8 > EF12 + 1 & !missing(EF8, EF12), fichier(Erreur_EF12_EF8_coherence)

*--- Correction : la classe de l'an dernier est la classe précédant la classe actuelle
replace EF12 = EF8 - 1 if EF8 > EF12 + 1 & !missing(EF8, EF12)

count if EF12 > EF8 & !missing(EF8, EF12)
// 11 individus dont la classe de l'an dernier dépasse la classe actuelle (exportés, pas corrigés)
export_err `id' EF7 EF8 EF11 EF12 AgeAnnee if EF12 > EF8 & !missing(EF8, EF12), fichier(Erreur_EF12_superieur_EF8)

** Problème 5 : cohérence niveau (EF11) / classe (EF12) de l'an dernier
cap drop EF12_min EF12_max EF11_th
recode EF11 (1 = 1) (2 = 4) (3 4 = 10) (5 6 = 14) (7 8 = 17) (9 10 = 20) (11 12 = 22) (else = .), gen(EF12_min)
recode EF11 (1 = 3) (2 = 9) (3 4 = 13) (5 6 = 16) (7 = 18) (8 = 19) (9 = 20) (10 = 21) (11 12 = 22) (else = .), gen(EF12_max)

count if !inrange(EF12, EF12_min, EF12_max) & !missing(EF12, EF12_min) & EF12 != 0
// 11 individus (presque tous issus de la correction précédente de EF12 :
// passage CM2 -> 6ème, 3ème -> 2nde, Tle -> BAC+1...)

replace commentaire = commentaire + "Incohérence EF11/EF12; " if !inrange(EF12, EF12_min, EF12_max) & !missing(EF12, EF12_min) & EF12 != 0
export_err `id' EF11 EF12 EF7 EF8 AgeAnnee commentaire if !inrange(EF12, EF12_min, EF12_max) & !missing(EF12, EF12_min) & EF12 != 0, fichier(Erreur_EF12_coherence)

*--- Correction : le niveau est déduit de la classe (on garde la filière technique 4/6)
recode EF12 (1/3 = 1) (4/9 = 2) (10/13 = 3) (14/16 = 5) (17 18 = 7) (19 = 8) (20 = 9) (21 = 10) (22 = 11) (else = .), gen(EF11_th)
replace EF11_th = 4 if EF11_th == 3 & EF11 == 4
replace EF11_th = 6 if EF11_th == 5 & EF11 == 6
replace EF11 = EF11_th if !inrange(EF12, EF12_min, EF12_max) & !missing(EF12, EF12_min, EF11_th) & EF12 != 0

drop EF12_min EF12_max EF11_th

** Problème 6 : cohérence niveau de l'an dernier (EF11) / niveau actuel (EF7)
// AMELIORATION : comparaison sur l'ordre des niveaux
ordre_niveau EF7  EF7_ord
ordre_niveau EF11 EF11_ord
ordre_niveau EF3  EF3_ord

count if EF11_ord > EF7_ord & !missing(EF11_ord, EF7_ord)
// 2 individus : niveau de l'an dernier supérieur au niveau actuel (contrôle W2 du questionnaire)

count if EF11_ord + 1 < EF7_ord & !missing(EF7_ord, EF11_ord)
// 1 individu : progression de plus d'un niveau en un an

replace commentaire = commentaire + "Incohérence EF11/EF7; " if (EF11_ord > EF7_ord & !missing(EF11_ord, EF7_ord)) | (EF11_ord + 1 < EF7_ord & !missing(EF7_ord, EF11_ord))
export_err `id' EF7 EF8 EF11 EF12 AgeAnnee commentaire if (EF11_ord > EF7_ord & !missing(EF11_ord, EF7_ord)) | (EF11_ord + 1 < EF7_ord & !missing(EF7_ord, EF11_ord)), fichier(Erreur_EF11_EF7_coherence)

** Problème 7 (NOUVEAU) : niveau de l'an dernier (EF11) > plus haut niveau atteint (EF3)
count if EF11_ord > EF3_ord & !missing(EF11_ord, EF3_ord)
// 2 individus

replace commentaire = commentaire + "Niveau de l'an dernier EF11 > plus haut niveau EF3; " if EF11_ord > EF3_ord & !missing(EF11_ord, EF3_ord)
export_err `id' EF3 EF4 EF7 EF11 EF12 AgeAnnee commentaire if EF11_ord > EF3_ord & !missing(EF11_ord, EF3_ord), fichier(Erreur_EF11_EF3_coherence)

*--- Correction : le plus haut niveau atteint est au moins le niveau de l'an dernier
replace EF3 = EF11 if EF11_ord > EF3_ord & !missing(EF11_ord, EF3_ord)
drop EF7_ord EF11_ord EF3_ord

cap drop EF4_min
recode EF3 (2 = 0) (3 4 = 9) (5 6 = 13) (7 8 = 16) (9 10 = 18) (11 12 = 20) (else = .), gen(EF4_min)
replace EF4 = EF4_min if EF4 < EF4_min & !missing(EF4, EF4_min)
drop EF4_min


*==============================================================================*
*  EF14 : dernière classe suivie avec succès durant l'année précédente
*  Champ : EF10 == 1   -   Modalités : 0 à 22
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF14) & EF10 == 1
// RAS

replace commentaire = commentaire + "EF14 non renseigné; " if missing(EF14) & EF10 == 1
export_err `id' EF10 EF12 EF14 AgeAnnee commentaire if missing(EF14) & EF10 == 1, fichier(Erreur_EF14_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF14) & EF10 != 1
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF14, 0, 22) & !missing(EF14)
// RAS

** Problème 4 : cohérence classe suivie (EF12) / classe réussie (EF14)
// La classe réussie l'an dernier est soit la classe suivie (passage), soit la
// classe précédente (échec/redoublement). 0 = aucune classe validée est accepté.
count if EF14 > EF12 & !missing(EF14, EF12)
// 55 individus : l'agent a souvent saisi la classe d'admission au lieu de la classe réussie

count if EF12 > EF14 + 1 & !missing(EF14, EF12) & EF14 != 0
// 12 individus

count if EF14 == 0 & EF12 > 0 & !missing(EF12)
// 153 individus sans classe validée (pour information)

replace commentaire = commentaire + "Incohérence EF12/EF14; " if (EF14 > EF12 & !missing(EF14, EF12)) | (EF12 > EF14 + 1 & !missing(EF14, EF12) & EF14 != 0)
export_err `id' EF8 EF12 EF14 AgeAnnee commentaire if (EF14 > EF12 & !missing(EF14, EF12)) | (EF12 > EF14 + 1 & !missing(EF14, EF12) & EF14 != 0), fichier(Erreur_EF14_coherence)

*--- Correction :
replace EF14 = EF12     if EF14 > EF12 & !missing(EF14, EF12)
replace EF14 = EF12 - 1 if EF12 > EF14 + 1 & !missing(EF14, EF12) & EF14 != 0

** Problème 5 (NOUVEAU) : redoublement alors que la classe est déclarée réussie
// Même classe cette année et l'an dernier (EF8 = EF12) alors que la classe de
// l'an dernier est déclarée réussie (EF14 = EF12)
count if EF8 == EF12 & EF14 == EF12 & !missing(EF8, EF12) & EF12 != 0
// 327 individus : exportés pour vérification (pas de correction automatique,
// l'erreur peut porter sur EF8 comme sur EF14)

export_err `id' EF7 EF8 EF11 EF12 EF14 AgeAnnee if EF8 == EF12 & EF14 == EF12 & !missing(EF8, EF12) & EF12 != 0, fichier(Erreur_EF14_redoublement)

** Problème 6 (NOUVEAU) : classe réussie l'an dernier (EF14) > plus haute classe achevée (EF4)
cap drop EF4_max
recode EF3 (2 = 9) (3 4 = 13) (5 6 = 16) (7 = 18) (8 = 19) (9 = 20) (10 = 21) (11 12 = 22) (else = .), gen(EF4_max)

count if EF14 > EF4 & !missing(EF14, EF4)
// 281 individus (tous compatibles avec le niveau EF3)

replace commentaire = commentaire + "Classe réussie EF14 > classe achevée EF4; " if EF14 > EF4 & !missing(EF14, EF4)
export_err `id' EF3 EF4 EF4_1 EF12 EF14 AgeAnnee commentaire if EF14 > EF4 & !missing(EF14, EF4), fichier(Erreur_EF14_EF4_coherence)

*--- Correction : la plus haute classe achevée est au moins la classe réussie l'an dernier
replace EF4 = EF14 if EF14 > EF4 & !missing(EF14, EF4) & EF14 <= EF4_max
count if EF14 > EF4 & !missing(EF14, EF4)
// 0 après correction
drop EF4_max


*==============================================================================*
*  EF15 : raison de l'arrêt des études l'année précédente
*  Champ : EF10 == 2   -   Modalités : 1 à 21
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF15) & EF10 == 2
// RAS

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF15) & EF10 != 2
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF15, 1, 21) & !missing(EF15)
// RAS

** Problème 4 : vraisemblance
count if inlist(EF15, 5, 13) & M5 == 1
// 1 homme avec la raison "Fille" ou "Grossesse"
export_err `id' EF10 EF15 AgeAnnee M5 if inlist(EF15, 5, 13) & M5 == 1, fichier(Erreur_EF15_vraisemblance)

** EF15_Aut : autre raison  -  Champ : EF15 == 20
count if trim(EF15_Aut) == "" & EF15 == 20
// RAS
count if trim(EF15_Aut) != "" & EF15 != 20
// RAS


*************************** ALPHABETISATION ***********************************

*==============================================================================*
*  EF16A-E : sait lire (__1), écrire (__2) et comprendre (__3) une phrase en
*  langue ivoirienne (A), français (B), arabe (C), anglais (D), autre langue (E)
*  Champ (questionnaire T2) : nouveaux membres de 15 ans et plus (résidents)
*  Modalités : 0 Non / 1 Oui
*==============================================================================*

cap drop filtre_EF16
gen filtre_EF16 = (AgeAnnee >= 15 & !missing(AgeAnnee) & nouveau == 1 & Statut_Res == 1)
// 120 individus dans le champ

local alpha EF16A__1 EF16A__2 EF16A__3 EF16B__1 EF16B__2 EF16B__3 EF16C__1 EF16C__2 EF16C__3 EF16D__1 EF16D__2 EF16D__3 EF16E__1 EF16E__2 EF16E__3

cap drop nb_EF16
egen nb_EF16 = rownonmiss(`alpha')

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
foreach var of local alpha {
	display as result "`var'"
	count if missing(`var') & filtre_EF16 == 1
}
// 12 à 14 manquants par case

// NOUVEAU : distinction entre bloc entièrement vide et cases non cochées
count if filtre_EF16 == 1 & nb_EF16 == 0
// 12 individus sans aucune réponse sur les 15 cases : non-réponse (pas d'imputation)
count if filtre_EF16 == 1 & inrange(nb_EF16, 1, 14)
// 4 individus avec des cases non cochées

replace commentaire = commentaire + "EF16 entièrement vide; " if filtre_EF16 == 1 & nb_EF16 == 0
export_err `id' `alpha' AgeAnnee nb_EF16 commentaire if filtre_EF16 == 1 & nb_EF16 < 15, fichier(Erreur_EF16_NA)

*--- Correction : une case Oui/Non non cochée est considérée comme "Non",
//   uniquement si la personne a répondu au moins à une case
foreach var of local alpha {
	replace `var' = 0 if missing(`var') & filtre_EF16 == 1 & nb_EF16 > 0
}

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
foreach var of local alpha {
	count if !missing(`var') & filtre_EF16 == 0
}
// RAS

** Problème 3 : valeurs permises
foreach var of local alpha {
	count if !inrange(`var', 0, 1) & !missing(`var')
}
// RAS

** Problème 4 : vraisemblance
// Sait écrire mais ne sait pas lire
foreach L in A B C D E {
	display as result "EF16`L'"
	count if EF16`L'__2 == 1 & EF16`L'__1 == 0
}
// B : 1 ; C : 1 (2 individus)

export_err `id' `alpha' AgeAnnee if (EF16A__2 == 1 & EF16A__1 == 0) | (EF16B__2 == 1 & EF16B__1 == 0) | (EF16C__2 == 1 & EF16C__1 == 0) | (EF16D__2 == 1 & EF16D__1 == 0) | (EF16E__2 == 1 & EF16E__1 == 0), fichier(Erreur_EF16_ecrire_sans_lire)

// Celui qui sait écrire sait lire
foreach L in A B C D E {
	replace EF16`L'__1 = 1 if EF16`L'__2 == 1 & EF16`L'__1 == 0
}

// Pour information (NOUVEAU) : sait lire sans comprendre (pas corrigé)
foreach L in A B C D E {
	display as result "EF16`L'"
	count if EF16`L'__1 == 1 & EF16`L'__3 == 0
}
// 9 individus, surtout en anglais (8)

// Les personnes ayant atteint au moins le secondaire doivent lire, écrire et comprendre le français
count if inrange(EF3, 3, 12) & (EF16B__1 == 0 | EF16B__2 == 0 | EF16B__3 == 0) & filtre_EF16 == 1
// RAS

replace commentaire = commentaire + "Secondaire+ mais ne lit/écrit/comprend pas le français; " if inrange(EF3, 3, 12) & (EF16B__1 == 0 | EF16B__2 == 0 | EF16B__3 == 0) & filtre_EF16 == 1
export_err `id' EF3 EF4 EF16B__1 EF16B__2 EF16B__3 AgeAnnee commentaire if inrange(EF3, 3, 12) & (EF16B__1 == 0 | EF16B__2 == 0 | EF16B__3 == 0) & filtre_EF16 == 1, fichier(Erreur_EF16_coherence)

*--- Correction
foreach var in EF16B__1 EF16B__2 EF16B__3 {
	replace `var' = 1 if inrange(EF3, 3, 12) & `var' == 0 & filtre_EF16 == 1
}

// Pour information : jamais scolarisé mais sait lire le français (alphabétisation possible)
count if EF1 == 2 & EF16B__1 == 1 & filtre_EF16 == 1
// 4 individus

** EF16E_Aut : autre langue à préciser  -  Champ : au moins une case de EF16E cochée
count if trim(EF16E_Aut) == "" & (EF16E__1 == 1 | EF16E__2 == 1 | EF16E__3 == 1)
// RAS
count if trim(EF16E_Aut) != "" & !(EF16E__1 == 1 | EF16E__2 == 1 | EF16E__3 == 1)
// RAS


*==============================================================================*
*  EF17 : langue principalement parlée à la maison
*  Champ : nouveau membre & AgeAnnee >= 4   -   Modalités : 1 à 5
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF17) & AgeAnnee >= 4 & !missing(AgeAnnee) & nouveau == 1
// 19 individus

replace commentaire = commentaire + "EF17 non renseigné; " if missing(EF17) & AgeAnnee >= 4 & !missing(AgeAnnee) & nouveau == 1
export_err `id' EF17 AgeAnnee Statut_Res membre_id_v1 commentaire if missing(EF17) & AgeAnnee >= 4 & !missing(AgeAnnee) & nouveau == 1, fichier(Erreur_EF17_NA)

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF17) & (AgeAnnee < 4 | missing(AgeAnnee) | nouveau != 1)
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF17, 1, 5) & !missing(EF17)
// RAS


*==============================================================================*
*  EF18 : langue locale ivoirienne parlée à la maison
*  Champ : EF17 == 1   -   Modalités : 1 à 89, 98 (autre)
*==============================================================================*

** Problème 1 : ceux qui devaient répondre ont-ils répondu ?
count if missing(EF18) & EF17 == 1
// RAS

** Problème 2 : ceux qui ont répondu devaient-ils répondre ?
count if !missing(EF18) & EF17 != 1
// RAS

** Problème 3 : valeurs permises
count if !inrange(EF18, 1, 89) & EF18 != 98 & !missing(EF18)
// RAS

** EF18_aut : autre langue  -  Champ : EF18 == 98
count if trim(EF18_aut) == "" & EF18 == 98
// RAS
count if trim(EF18_aut) != "" & EF18 != 98
// RAS


*==============================================================================*
*  NETTOYAGE DES FILTRES APRES CORRECTIONS
*  (les corrections ont pu modifier des questions filtres : on vide les
*   questions qui ne devaient plus être posées)
*==============================================================================*

* Classe achevée et diplôme (EF4 posée à partir du primaire au T2)
replace EF4   = . if !(EF1 == 1 & inrange(EF3, 2, 12))
replace EF4_1 = . if missing(EF4)

* Au supérieur le BAC est obtenu (EF4 a pu être relevé par EF14)
count if EF4_1 < 3 & EF4 >= 17 & !missing(EF4, EF4_1)
// 1 individu
replace EF4_1 = 3 if EF4_1 < 3 & EF4 >= 17 & !missing(EF4, EF4_1)

* Spécialité du diplôme
drop filtre_EF4_3
gen filtre_EF4_3 = (EF1 == 1 & !inlist(EF3, 1, 2, 3) & !missing(EF3) & !inlist(EF4_1, 0, 1) & !missing(EF4_1))

replace EF4_3     = .  if filtre_EF4_3 == 0
replace EF4_3a    = "" if filtre_EF4_3 == 0
replace EF4_3_AUT = "" if EF4_3 != -1

// Personnes entrées dans le champ de EF4_3 du fait des corrections (spécialité inconnue)
count if missing(EF4_3) & filtre_EF4_3 == 1
// 40 individus (dont les 7 non renseignés à la collecte) : laissés manquants
export_err `id' EF3 EF4 EF4_1 EF4_3a EF4_3 AgeAnnee if missing(EF4_3) & filtre_EF4_3 == 1, fichier(Erreur_EF4_3_apres_corrections)

* Année du diplôme
replace EF4_4 = . if EF4_1 == 0 | missing(EF4_1)

* Vérification finale des filtres
count if !missing(EF4) & !(EF1 == 1 & inrange(EF3, 2, 12))
count if !missing(EF4_3) & filtre_EF4_3 == 0
count if !missing(EF4_4) & (EF4_1 == 0 | missing(EF4_1))
count if !missing(EF8) & EF6 != 1
count if !missing(EF12) & EF10 != 1
// RAS attendu partout


*==============================================================================*
*  SAUVEGARDE
*==============================================================================*

drop filtre_EF4_3 filtre_EF16 nb_EF16 nouveau dup_cle nb_EF1 section_vide
drop HH01 HH2 HH2A HH4 HH8 HH12 HH13 rghab rgmen hh V1interviewkey
drop AgeAnnee Statut_Res M5 M6_A M7 M4Confirm
drop commentaire

cap program drop export_err
cap program drop ordre_niveau

save "$standard_menage\QM_S2_education_formation.dta", replace
