
*********COMPOSITION DES MENAGES

****RESPONSABLE: ABDOUL KADER
*=============================================
/*
clear

use "$datain_brute\membres.dta", clear 

cap drop _merge

merge m:1 interview__key using "$brute_menage_work", keepusing(M0__0 HH13 HH12 hh V1MODINTR V1interviewkey )

keep if _merge==3
*/
*******************************************

use "$datain_standard\QM_S1_composition_menage.dta", clear

cap drop _merge
merge m:1 interview__key using "$datain_standard\QM_S0_identification.dta", keepus(HH2 HH3 HH12 HH13 HH4 HH6 HH8B V1interviewkey V1MODINTR M0__0 rgmen )
drop if _merge!=3
cap drop _merge



cap drop _merge
merge 1:1 interview__key membres__id using "$datain_brute\membres.dta", keepus( membre_id_v1_IND HH14a HH14a_Aut) 
drop if _merge!=3
cap drop _merge


 

cap drop _merge
merge 1:1 interview__key membres__id using "$datain_standard\INDIV_S1_autres_formes_travail.dta", keepus( M4Confirm) 
drop if _merge!=3
cap drop _merge

cap drop commentaire
gen commentaire=""


// suppression préalable des doublons car il pourrait affecter les resultats
cap drop dup
sort interview__id membres__id M0
quietly by interview__id membres__id M0 : gen dup = cond(_N==1,0,_n) 

ta dup // aucun doublons


*drop if dup > 1

** restriction au interview consenti


******************Controle de la section, question par question ****************************************************

// M0. Donnez-moi s'il vous plaît les noms et prénoms des personnes qui vivent habituellement dans votre ménage et des visiteurs qui ont passé la nuit dernière ici, en commençant par le chef de ménage.

count if M0__0 == "" // Pas de valeurs manquantes


// M1A.Lors du passage à la date du %V1hha% , vous nous avez dressé la liste des membres de votre ménage, avez-vous des personnes qui sont parties de votre ménage ou venues dans votre ménage et qui ont l'intention de faire plus de 6 mois?

count if missing(M1A) & membre_id_v1 !="##N/A##" // 483 individu pour qui la question n'a pas été répondu. Il faut préciser que cette question concerne les réintérrogations, donc il s'agit potentiellement d'un problème au niveau des téléopérateurs


count if (M1A==.a) & membre_id_v1 !="##N/A##" // 845 individu en reinterrogation non interogé (pour qui la question n'a pas été répondu). Il faut préciser que cette question concerne les réintérrogations, donc il s'agit potentiellement d'un problème au niveau des téléopérateurs. Ceux sont des menages en reinterrogations non interrogé

replace commentaire="l'agent téléopérateurs devrait renseigner la question M1A, mais n'a pas renseigné. (Ces entretiens sont perdu)" if  (M1A==.a) & membre_id_v1 !="##N/A##"
**Exportation des individus potentiellement concernés

quietly count if (M1A==.a) & membre_id_v1 !="##N/A##"
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M1A membre_id_v1 V1MODINTR rgmen AgeAnnee M4Confirm commentaire using "$folderpath/document/comp_menage_six_mois_reinterrogation" if  (M1A==.a) & membre_id_v1 !="##N/A##", firstrow(varl) replace
}
**

********** SUPPRESSION DES INDIVIDUS SANS AGE ********************

*cap drop if (M1A == .a) & membre_id_v1 != "##N/A##"

*******************************************

count if (M1A==.a) & membre_id_v1 =="##N/A##" // 0 individu pour qui la question n'a pas été répondu. Il faut préciser que cette question concerne les agents terrains qui n'ont pas renseigner la question



*count if (M1A == 1 | M1A == 2 | M1A == 3 ) & membre_id_v1 == "##N/A##" // tous ceux qui ont repondu avaient le droit de repondre
count if (M1A == 1 | M1A == 2 ) & membre_id_v1 == "##N/A##" // tous ceux qui ont repondu avaient le droit de repondre

// M1.Au cours des 12 derniers mois, durant combien de mois %rostertitle% a vécu dans le ménage ?

count   if missing(M1) & membre_id_v1 == "##N/A##" & rgmen ==1 // 9 individus de 1ere interrogation, pour qui la question n'a pas été repondu. Ces individus sont perdu pour de bon car l'âge n'est pas mentionné

*replace  commentaire="9 individus de 1ere interrogation, pour qui la question M1 n'a pas été repondu. Ces individus sont perdu pour de bon car l'âge n'est pas mentionné" if missing(M1) & membre_id_v1 == "##N/A##" & rgmen ==1 

**Exportation des individus potentiellement concernés

*export excel interview__key HH2 HH12 HH13 M1 membre_id_v1 V1MODINTR rgmen AgeAnnee M4Confirm commentaire using "$folderpath/document/M1_terrain_perdu_sans_age1" if missing(M1) & membre_id_v1 == "##N/A##" & rgmen ==1 , firstrow(varl) replace
**

********** SUPPRESSION DES INDIVIDUS SANS AGE ********************

*cap drop if missing(M1) & membre_id_v1 == "##N/A##" & rgmen ==1

*******************************************


*********************************************************************************************************************************

count   if missing(M1) & membre_id_v1 == "##N/A##" & rgmen ==2 // 60 individus de 2ieme interrogation, pour qui la question n'a pas été repondu. Ces individus sont perdu pour de bon car l'âge n'est pas mentionné

*** Suppression des individus pour lesquelles la durée dans le ménage n'est pas renseigné
*** Exclusion centralisee dans 00-suppression_non_residents.do.
*** Ne pas modifier localement l'univers de la section QM_S1.


**Exportation des individus potentiellement concernés

*export excel interview__key HH2 HH12 HH13 M1 membre_id_v1 V1MODINTR rgmen AgeAnnee M4Confirm commentaire rgmen using "$folderpath/document/M1_age_teleoperateur_perdu" if missing(M1) & membre_id_v1 == "##N/A##" & rgmen ==2 , firstrow(varl) replace

********** SUPPRESSION DES INDIVIDUS SANS AGE ********************

*cap drop if missing(M1) & membre_id_v1 == "##N/A##" & rgmen ==2

*******************************************


count if missing(M1) & membre_id_v1 == "##N/A##" // 165 individu de 1ere et 2eme pour qui la question n'a pas été repondu. 

replace commentaire="l'agent terrain devrait renseigner la question M1, mais n'a pas renseigné" if  missing(M1) & membre_id_v1 == "##N/A##"



**Exportation des individus potentiellement concernés

quietly count if missing(M1) & membre_id_v1 == "##N/A##"
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M1 membre_id_v1 V1MODINTR commentaire rgmen using "$folderpath/document/comp_menage_six_mois_face" if missing(M1) & membre_id_v1 == "##N/A##", firstrow(varl) replace
}
**

count if (M1 == 1 | M1 == 2 ) & membre_id_v1 != "##N/A##" // tous ceux qui ont repondu avaient le droit de repondre


// M2.Si moins de 6 mois, pendant combien de mois, %rostertitle% compte-t'il/t'elle rester dans le ménage ?

count if missing(M2) & (M1==1 | M1A==1) // 1 personnes pour qui la question n'a pas été répondu

********** SUPPRESSION DES INDIVIDUS SANS AGE ********************

*cap drop if missing(M2) & (M1==1 | M1A==1) 

*******************************************


count if !missing(M2) & (M1!=1 & M1A !=1) // tous ceux qui devrait repondre à la question on répondu

** Analyse du statut de residence et restriction de la base qu'au menage resident

count if Statut_Res !=1 // 2184 non resident. C'est beaucoup trop, il se pourrait que les agents mettent intentionnellement

replace commentaire="individus non résident au nombre de 1555" if Statut_Res !=1


** Exportation des agents qui serait potentiellement concernés
 
quietly count if Statut_Res !=1
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 Statut_Res commentaire rgmen using "$folderpath/document/comp_menage_stat_res" if Statut_Res !=1, firstrow(varl) replace
}

*drop if Statut_Res !=1

// M3. %rostertitle% a t-il/t'elle passé la nuit dernière dans le ménage ?

count if missing(M3) & Statut_Res==1 & M5==.a // 25 individus residents pour qui la question n'a pas été repondu. Ils sont perdu car le sexe n'e'st pas renseignés 

replace commentaire="11 individus residents pour qui la question n'a pas été repondu. Ils sont perdu car le sexe n'e'st pas renseignés" if missing(M3) & Statut_Res==1 & M5==.a


**Exportation des individus potentiellement concernés

quietly count if missing(M3) & Statut_Res==1 & M5==.a
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M3 membre_id_v1 V1MODINTR commentaire rgmen using "$folderpath/document/comp_menage_passe_nuit" if missing(M3) & Statut_Res==1 & M5==.a, firstrow(varl) replace
}

**

count if !missing(M3) & Statut_Res!=1 // tous ceux qui devrait repondre à la question on répondu


// M4A. Lors du passage à la date du %V1hha% , vous nous avez indiqué que le lien de parenté de %rostertitle% avec le chef de ménage était %V1M4% , confirmez-vous cette information ?

count if missing(M4A) & membre_id_v1 != "##N/A##" & V1M4!=.a & Statut_Res==1 // 32 personnes pour qui la question M4A n'a pas été répondu 

replace commentaire="L'agent téléopérateur n'a pas renseigner la question M4A. L'âge n'est pas mentionné" if missing(M4A) & membre_id_v1 != "##N/A##" & V1M4!=.a & Statut_Res==1


**Exportation des individus potentiellement concernés

quietly count if missing(M4A) & membre_id_v1 != "##N/A##" & V1M4!=.a & Statut_Res==1
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M4A membre_id_v1 V1MODINTR commentaire rgmen AgeAnnee M4Confirm using "$folderpath/document/comp_menage_passe_lien_confirm" if missing(M4A) & membre_id_v1 != "##N/A##" & V1M4!=.a & Statut_Res==1, firstrow(varl) replace
}

********** SUPPRESSION DES INDIVIDUS SANS AGE ********************

*cap drop if missing(M4A) & membre_id_v1 != "##N/A##" & V1M4!=.a & Statut_Res==1

*******************************************


*On cherche ces individus dans la base T2 pour imputation

*Tous les individus dont le membre_id_v1==1 (Chef de ménage dans la base T3) et qui sont aussi chef de ménage dans la base T3 (membre__id==1), M4A=1


*preserve

*keep if  missing(M4A) & membre_id_v1 != "##N/A##" & V1M4!=.a & Statut_Res==1

*destring membre_id_v1, gen(membre_id_v1_ent) force

*Puisque l'âge n'a pas été renseigné on ne fait d'imputation.
*replace M4A=1 if ( missing(M4A) & membre_id_v1 != "##N/A##" & V1M4!=.a & Statut_Res==1) & (membre_id_v1_ent==membres__id) 


*restore

********************************



**

count if !missing(M4A) & (membre_id_v1 == "##N/A##" | V1M4 ==.a | Statut_Res !=1) // tous ceux qui ont répondu y avait le droit 



// M4. Quel est le lien de parenté de %rostertitle% avec le chef de ménage ? (1ere interrogation)

*count if missing(M4) & Statut_Res==1 & (membre_id_v1=="##N/A##" | M4A==2 | V1M4==.a) // 7 personnes pour qui la variable n'a pas été repondu

*count if missing(M4) & Statut_Res==1 & (membre_id_v1=="##N/A##" | M4A==2 | V1M4==.a) // 1 personnes pour qui la question n'a pas été répondu


*replace commentaire="L'agent terrain n'a pas renseigner la question M4. L'âge n'est aps renseigner" if missing(M4) & Statut_Res==1 & (membre_id_v1=="##N/A##" | M4A==2 | V1M4==.a)


**Exportation des individus potentiellement concernés

*export excel interview__key HH2 HH12 HH13 M4 membre_id_v1 V1MODINTR commentaire rgmen using "$folderpath/document/comp_menage_lien" if missing(M4) & Statut_Res==1 & (membre_id_v1=="##N/A##" | M4A==2 | V1M4==.a), firstrow(varl) replace

**

count if !missing(M4) & Statut_Res !=1 & membre_id_v1 !="##N/A##" & M4A == 1 & V1M4 !=.a // tous ceux qui ont répondu y avaient le droit

// M5. Quel est le sexe de %rostertitle% ?

count if missing(M5) & Statut_Res==1 // 38 personnes pour qui on a pas le sexe : agent teleoperateur

ta rgmen if missing(M5) & Statut_Res==1


*Nous avons retrouvée ces idividus du trimestre 3 (réinterrogation) au trimestre 2, puis nous avons fait correspondre les interview et membres__id. Dans la base du T3 il y a deux variables : membre_id_v1 V1interviewkey qui sont les interview et membres__id du ménage du T3 réintérrogé. 

replace commentaire="Les agents n'ont pas renseigné  le sexe " if missing(M5) & Statut_Res==1 



**Exportation des individus potentiellement concernés

quietly count if missing(M5) & Statut_Res==1
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M5 membre_id_v1 V1MODINTR commentaire rgmen using "$folderpath/document/comp_menage_sexe" if missing(M5) & Statut_Res==1 , firstrow(varl) replace
}
**

*Incoherence sur le sexe entre T1-2025 (terrain) et T4-2024 (teleoperateur)


****Le principe de cette correction est de faire l'hypothèse que les sexe renseigné par l'agent terrain est plus correct que celui renseigne par le teleoperateur dans la situation ou le sexe renseigner par le teleoperateur est different de celui de l'agent terrain.

*** Correction des Individus dont le sexe est renseigné Feminin par erreur 

replace M5 = 1 if  interview__key == "84-40-43-34" & membres__id == 3
replace M5 = 1 if  interview__key == "42-71-50-49" & membres__id == 3
replace M5 = 1 if  interview__key == "77-72-35-86" & membres__id == 3
replace M5 = 1 if  interview__key == "10-84-52-44" & membres__id == 5
replace M5 = 1 if  interview__key == "10-84-52-44" & membres__id == 7
replace M5 = 1 if  interview__key == "41-42-18-10" & membres__id == 5
replace M5 = 1 if  interview__key == "31-92-84-74" & membres__id == 3
replace M5 = 1 if  interview__key == "28-19-78-62" & membres__id == 1
replace M5 = 1 if  interview__key == "81-19-75-66" & membres__id == 7
replace M5 = 1 if  interview__key == "05-19-18-59" & membres__id == 4
replace M5 = 1 if  interview__key == "16-75-50-44" & membres__id == 8
replace M5 = 1 if  interview__key == "45-81-42-77" & membres__id == 3
replace M5 = 1 if  interview__key == "26-69-55-90" & membres__id == 1
replace M5 = 1 if  interview__key == "16-82-58-82" & membres__id == 6
replace M5 = 1 if  interview__key == "20-53-76-77" & membres__id == 4
replace M5 = 1 if  interview__key == "20-53-76-77" & membres__id == 5
replace M5 = 1 if  interview__key == "68-51-77-73" & membres__id == 10
replace M5 = 1 if  interview__key == "74-62-46-13" & membres__id == 1
replace M5 = 1 if  interview__key == "68-01-26-12" & membres__id == 1
replace M5 = 1 if  interview__key == "19-49-61-88" & membres__id == 9
replace M5 = 1 if  interview__key == "98-25-75-40" & membres__id == 4
replace M5 = 1 if  interview__key == "59-08-97-08" & membres__id == 3
replace M5 = 1 if  interview__key == "24-98-30-65" & membres__id == 6
replace M5 = 1 if  interview__key == "97-22-92-88" & membres__id == 6
replace M5 = 1 if  interview__key == "28-84-42-89" & membres__id == 5
replace M5 = 1 if  interview__key == "04-15-47-49" & membres__id == 3
replace M5 = 1 if  interview__key == "31-78-40-24" & membres__id == 5
replace M5 = 1 if  interview__key == "80-75-65-00" & membres__id == 4
replace M5 = 1 if  interview__key == "19-95-30-43" & membres__id == 4
replace M5 = 1 if  interview__key == "39-51-14-08" & membres__id == 7
replace M5 = 1 if  interview__key == "96-21-71-67" & membres__id == 4
replace M5 = 1 if  interview__key == "09-63-75-80" & membres__id == 9
replace M5 = 1 if  interview__key == "41-43-18-38" & membres__id == 4
replace M5 = 1 if  interview__key == "51-72-50-54" & membres__id == 4
replace M5 = 1 if  interview__key == "44-36-10-41" & membres__id == 10
replace M5 = 1 if  interview__key == "69-84-42-63" & membres__id == 8
replace M5 = 1 if  interview__key == "35-69-34-16" & membres__id == 3
replace M5 = 1 if  interview__key == "68-96-01-24" & membres__id == 4
replace M5 = 1 if  interview__key == "47-82-99-34" & membres__id == 16
replace M5 = 1 if  interview__key == "54-32-66-35" & membres__id == 7
replace M5 = 1 if  interview__key == "63-43-17-17" & membres__id == 7
replace M5 = 1 if  interview__key == "70-76-11-36" & membres__id == 4
replace M5 = 1 if  interview__key == "33-17-42-63" & membres__id == 6
replace M5 = 1 if  interview__key == "53-02-22-42" & membres__id == 5
replace M5 = 1 if  interview__key == "58-46-73-07" & membres__id == 4
replace M5 = 1 if  interview__key == "55-63-27-98" & membres__id == 3
replace M5 = 1 if  interview__key == "58-44-52-71" & membres__id == 10
replace M5 = 1 if  interview__key == "97-33-64-77" & membres__id == 5
replace M5 = 1 if  interview__key == "67-31-86-90" & membres__id == 4
replace M5 = 1 if  interview__key == "05-98-94-44" & membres__id == 8
replace M5 = 1 if  interview__key == "63-51-28-45" & membres__id == 5
replace M5 = 1 if  interview__key == "02-49-67-56" & membres__id == 1
replace M5 = 1 if  interview__key == "22-29-32-99" & membres__id == 6
replace M5 = 1 if  interview__key == "58-98-59-42" & membres__id == 1
replace M5 = 1 if  interview__key == "82-27-92-69" & membres__id == 4
replace M5 = 1 if  interview__key == "24-41-10-87" & membres__id == 7
replace M5 = 1 if  interview__key == "33-61-78-62" & membres__id == 4
replace M5 = 1 if  interview__key == "63-77-53-73" & membres__id == 3
replace M5 = 1 if  interview__key == "63-77-53-73" & membres__id == 6
replace M5 = 1 if  interview__key == "52-78-85-80" & membres__id == 5
replace M5 = 1 if  interview__key == "51-98-33-25" & membres__id == 2
replace M5 = 1 if  interview__key == "48-15-92-42" & membres__id == 5
replace M5 = 1 if  interview__key == "59-40-21-26" & membres__id == 3
replace M5 = 1 if  interview__key == "72-40-37-22" & membres__id == 3
replace M5 = 1 if  interview__key == "87-50-19-58" & membres__id == 4
replace M5 = 1 if  interview__key == "00-98-54-17" & membres__id == 4
replace M5 = 1 if  interview__key == "52-96-60-72" & membres__id == 4
replace M5 = 1 if  interview__key == "55-28-68-25" & membres__id == 1
replace M5 = 1 if  interview__key == "47-05-82-80" & membres__id == 5
replace M5 = 1 if  interview__key == "32-74-26-64" & membres__id == 5
replace M5 = 1 if  interview__key == "23-00-51-48" & membres__id == 5
replace M5 = 1 if  interview__key == "46-33-37-52" & membres__id == 8
replace M5 = 1 if  interview__key == "35-28-81-05" & membres__id == 4
replace M5 = 1 if  interview__key == "81-35-42-56" & membres__id == 8
replace M5 = 1 if  interview__key == "07-69-90-23" & membres__id == 1
replace M5 = 1 if  interview__key == "47-87-70-78" & membres__id == 7
replace M5 = 1 if  interview__key == "31-96-12-90" & membres__id == 2
replace M5 = 1 if  interview__key == "23-67-40-38" & membres__id == 6
replace M5 = 1 if  interview__key == "95-62-68-71" & membres__id == 4
replace M5 = 1 if  interview__key == "67-86-12-97" & membres__id == 11
replace M5 = 1 if  interview__key == "81-09-16-27" & membres__id == 1
replace M5 = 1 if  interview__key == "94-19-47-79" & membres__id == 5
replace M5 = 1 if  interview__key == "94-19-47-79" & membres__id == 6
replace M5 = 1 if  interview__key == "19-55-57-41" & membres__id == 1
replace M5 = 1 if  interview__key == "20-54-19-79" & membres__id == 3
replace M5 = 1 if  interview__key == "39-97-59-11" & membres__id == 6
replace M5 = 1 if  interview__key == "32-11-37-97" & membres__id == 3
replace M5 = 1 if  interview__key == "58-02-40-35" & membres__id == 4
replace M5 = 1 if  interview__key == "32-90-67-84" & membres__id == 6
replace M5 = 1 if  interview__key == "60-30-95-51" & membres__id == 7
replace M5 = 1 if  interview__key == "49-19-76-10" & membres__id == 1
replace M5 = 1 if  interview__key == "91-32-72-32" & membres__id == 5
replace M5 = 1 if  interview__key == "55-39-56-46" & membres__id == 7
replace M5 = 1 if  interview__key == "79-28-39-00" & membres__id == 1
replace M5 = 1 if  interview__key == "13-63-62-08" & membres__id == 1
replace M5 = 1 if  interview__key == "96-22-96-69" & membres__id == 6
replace M5 = 1 if  interview__key == "96-22-96-69" & membres__id == 7
replace M5 = 1 if  interview__key == "11-50-08-79" & membres__id == 4
replace M5 = 1 if  interview__key == "11-60-02-67" & membres__id == 6
replace M5 = 1 if  interview__key == "45-11-41-48" & membres__id == 8
replace M5 = 1 if  interview__key == "78-28-25-14" & membres__id == 2
replace M5 = 1 if  interview__key == "13-06-68-29" & membres__id == 5
replace M5 = 1 if  interview__key == "76-33-95-20" & membres__id == 4
replace M5 = 1 if  interview__key == "85-38-94-68" & membres__id == 3
replace M5 = 1 if  interview__key == "82-62-69-07" & membres__id == 4
replace M5 = 1 if  interview__key == "40-52-32-46" & membres__id == 4
replace M5 = 1 if  interview__key == "47-86-23-73" & membres__id == 5
replace M5 = 1 if  interview__key == "28-96-44-03" & membres__id == 8
replace M5 = 1 if  interview__key == "19-79-90-31" & membres__id == 1
replace M5 = 1 if  interview__key == "79-93-19-31" & membres__id == 5
replace M5 = 1 if  interview__key == "08-88-60-95" & membres__id == 1
replace M5 = 1 if  interview__key == "08-88-60-95" & membres__id == 3
replace M5 = 1 if  interview__key == "20-76-52-42" & membres__id == 2
replace M5 = 1 if  interview__key == "65-16-23-29" & membres__id == 4
replace M5 = 1 if  interview__key == "59-25-18-00" & membres__id == 4
replace M5 = 1 if  interview__key == "20-86-49-35" & membres__id == 3
replace M5 = 1 if  interview__key == "20-86-49-35" & membres__id == 7
replace M5 = 1 if  interview__key == "29-86-23-41" & membres__id == 9
replace M5 = 1 if  interview__key == "86-21-70-75" & membres__id == 3
replace M5 = 1 if  interview__key == "51-69-18-48" & membres__id == 3
replace M5 = 1 if  interview__key == "80-99-70-69" & membres__id == 3
replace M5 = 1 if  interview__key == "82-44-75-16" & membres__id == 4
replace M5 = 1 if  interview__key == "19-39-72-57" & membres__id == 4
replace M5 = 1 if  interview__key == "82-76-03-05" & membres__id == 3
replace M5 = 1 if  interview__key == "70-33-39-81" & membres__id == 3
replace M5 = 1 if  interview__key == "43-64-36-63" & membres__id == 3
replace M5 = 1 if  interview__key == "07-80-75-16" & membres__id == 6
replace M5 = 1 if  interview__key == "34-53-94-75" & membres__id == 4
replace M5 = 1 if  interview__key == "06-92-54-88" & membres__id == 3
replace M5 = 1 if  interview__key == "30-09-37-83" & membres__id == 7
replace M5 = 1 if  interview__key == "75-30-11-37" & membres__id == 6
replace M5 = 1 if  interview__key == "47-24-60-88" & membres__id == 8
replace M5 = 1 if  interview__key == "47-24-31-33" & membres__id == 7
replace M5 = 1 if  interview__key == "25-44-03-09" & membres__id == 2
replace M5 = 1 if  interview__key == "64-05-81-38" & membres__id == 3
replace M5 = 1 if  interview__key == "66-46-13-85" & membres__id == 7
replace M5 = 1 if  interview__key == "42-69-00-81" & membres__id == 6
replace M5 = 1 if  interview__key == "19-30-03-34" & membres__id == 4
replace M5 = 1 if  interview__key == "60-39-62-74" & membres__id == 4
replace M5 = 1 if  interview__key == "42-91-99-48" & membres__id == 3
replace M5 = 1 if  interview__key == "78-78-77-48" & membres__id == 4
replace M5 = 1 if  interview__key == "82-93-06-98" & membres__id == 5
replace M5 = 1 if  interview__key == "69-19-48-95" & membres__id == 4
replace M5 = 1 if  interview__key == "69-19-48-95" & membres__id == 9
replace M5 = 1 if  interview__key == "43-74-37-41" & membres__id == 28
replace M5 = 1 if  interview__key == "83-79-64-37" & membres__id == 4
replace M5 = 1 if  interview__key == "34-14-56-06" & membres__id == 7
replace M5 = 1 if  interview__key == "25-42-49-62" & membres__id == 8
replace M5 = 1 if  interview__key == "96-69-48-74" & membres__id == 4
replace M5 = 1 if  interview__key == "35-95-09-37" & membres__id == 1
replace M5 = 1 if  interview__key == "18-24-37-76" & membres__id == 3
replace M5 = 1 if  interview__key == "89-12-18-95" & membres__id == 8
replace M5 = 1 if  interview__key == "70-46-13-31" & membres__id == 1
replace M5 = 1 if  interview__key == "92-16-08-02" & membres__id == 4
replace M5 = 1 if  interview__key == "03-63-37-27" & membres__id == 4
replace M5 = 1 if  interview__key == "95-56-31-28" & membres__id == 5
replace M5 = 1 if  interview__key == "59-20-32-44" & membres__id == 3
replace M5 = 1 if  interview__key == "18-66-47-42" & membres__id == 5
replace M5 = 1 if  interview__key == "90-24-69-95" & membres__id == 5
replace M5 = 1 if  interview__key == "72-81-67-44" & membres__id == 3
replace M5 = 1 if  interview__key == "16-32-61-55" & membres__id == 5
replace M5 = 1 if  interview__key == "15-59-54-02" & membres__id == 5
replace M5 = 1 if  interview__key == "16-26-62-90" & membres__id == 4
replace M5 = 1 if  interview__key == "90-78-86-20" & membres__id == 7
replace M5 = 1 if  interview__key == "65-73-93-11" & membres__id == 3
replace M5 = 1 if  interview__key == "32-38-50-80" & membres__id == 4
replace M5 = 1 if  interview__key == "06-52-76-80" & membres__id == 7
replace M5 = 1 if  interview__key == "95-71-20-92" & membres__id == 6
replace M5 = 1 if  interview__key == "70-85-41-40" & membres__id == 1
replace M5 = 1 if  interview__key == "82-97-97-11" & membres__id == 6
replace M5 = 1 if  interview__key == "39-31-77-36" & membres__id == 5
replace M5 = 1 if  interview__key == "96-99-53-94" & membres__id == 2
replace M5 = 1 if  interview__key == "12-12-16-15" & membres__id == 9
replace M5 = 1 if  interview__key == "32-77-77-74" & membres__id == 15
replace M5 = 1 if  interview__key == "46-80-50-29" & membres__id == 3
replace M5 = 1 if  interview__key == "27-44-56-06" & membres__id == 11
replace M5 = 1 if  interview__key == "21-04-13-28" & membres__id == 5
replace M5 = 1 if  interview__key == "21-04-13-28" & membres__id == 6
replace M5 = 1 if  interview__key == "46-79-00-31" & membres__id == 7
replace M5 = 1 if  interview__key == "75-20-99-07" & membres__id == 1
replace M5 = 1 if  interview__key == "80-58-94-50" & membres__id == 4
replace M5 = 1 if  interview__key == "36-72-49-97" & membres__id == 5
replace M5 = 1 if  interview__key == "36-72-49-97" & membres__id == 10
replace M5 = 1 if  interview__key == "60-95-14-59" & membres__id == 6
replace M5 = 1 if  interview__key == "15-73-15-38" & membres__id == 5
replace M5 = 1 if  interview__key == "34-39-99-50" & membres__id == 4
replace M5 = 1 if  interview__key == "00-96-52-92" & membres__id == 5
replace M5 = 1 if  interview__key == "79-83-70-22" & membres__id == 4
replace M5 = 1 if  interview__key == "02-95-04-17" & membres__id == 21
replace M5 = 1 if  interview__key == "18-16-63-70" & membres__id == 4
replace M5 = 1 if  interview__key == "99-63-63-14" & membres__id == 4
replace M5 = 1 if  interview__key == "13-75-97-74" & membres__id == 6
replace M5 = 1 if  interview__key == "15-86-63-78" & membres__id == 5
replace M5 = 1 if  interview__key == "15-86-63-78" & membres__id == 6
replace M5 = 1 if  interview__key == "25-13-55-93" & membres__id == 4
replace M5 = 1 if  interview__key == "24-14-80-00" & membres__id == 3
replace M5 = 1 if  interview__key == "59-31-30-06" & membres__id == 4
replace M5 = 1 if  interview__key == "18-51-61-55" & membres__id == 6
replace M5 = 1 if  interview__key == "40-46-51-61" & membres__id == 1
replace M5 = 1 if  interview__key == "09-48-81-22" & membres__id == 4
replace M5 = 1 if  interview__key == "31-44-63-03" & membres__id == 3
replace M5 = 1 if  interview__key == "88-03-51-19" & membres__id == 3
replace M5 = 1 if  interview__key == "12-84-02-05" & membres__id == 11
replace M5 = 1 if  interview__key == "91-79-73-36" & membres__id == 4
replace M5 = 1 if  interview__key == "48-27-65-84" & membres__id == 3
replace M5 = 1 if  interview__key == "15-61-83-47" & membres__id == 5
replace M5 = 1 if  interview__key == "75-05-02-04" & membres__id == 3
replace M5 = 1 if  interview__key == "64-89-79-09" & membres__id == 3
replace M5 = 1 if  interview__key == "58-46-53-99" & membres__id == 7
replace M5 = 1 if  interview__key == "12-68-42-53" & membres__id == 4
replace M5 = 1 if  interview__key == "12-69-32-88" & membres__id == 4
replace M5 = 1 if  interview__key == "73-87-78-05" & membres__id == 6
replace M5 = 1 if  interview__key == "61-62-61-64" & membres__id == 2
replace M5 = 1 if  interview__key == "52-04-40-56" & membres__id == 2
replace M5 = 1 if  interview__key == "10-08-17-59" & membres__id == 10
replace M5 = 1 if  interview__key == "42-57-33-11" & membres__id == 4
replace M5 = 1 if  interview__key == "32-17-42-84" & membres__id == 10
replace M5 = 1 if  interview__key == "72-55-46-19" & membres__id == 8
replace M5 = 1 if  interview__key == "30-29-58-21" & membres__id == 6
replace M5 = 1 if  interview__key == "42-19-87-37" & membres__id == 12
replace M5 = 1 if  interview__key == "32-31-23-85" & membres__id == 5
replace M5 = 1 if  interview__key == "42-70-02-15" & membres__id == 3
replace M5 = 1 if  interview__key == "39-83-62-44" & membres__id == 1
replace M5 = 1 if  interview__key == "23-69-38-49" & membres__id == 4
replace M5 = 1 if  interview__key == "23-69-38-49" & membres__id == 5
replace M5 = 1 if  interview__key == "44-76-29-09" & membres__id == 5
replace M5 = 1 if  interview__key == "89-13-32-73" & membres__id == 1
replace M5 = 1 if  interview__key == "89-13-32-73" & membres__id == 3
replace M5 = 1 if  interview__key == "14-26-76-98" & membres__id == 2
replace M5 = 1 if  interview__key == "99-08-54-92" & membres__id == 4
replace M5 = 1 if  interview__key == "51-02-30-46" & membres__id == 6
replace M5 = 1 if  interview__key == "61-79-37-35" & membres__id == 2
replace M5 = 1 if  interview__key == "56-74-99-07" & membres__id == 4
replace M5 = 1 if  interview__key == "94-65-51-35" & membres__id == 3
replace M5 = 1 if  interview__key == "43-00-06-49" & membres__id == 6
replace M5 = 1 if  interview__key == "03-29-04-28" & membres__id == 10
replace M5 = 1 if  interview__key == "83-24-77-80" & membres__id == 4
replace M5 = 1 if  interview__key == "79-34-08-19" & membres__id == 3
replace M5 = 1 if  interview__key == "36-89-44-59" & membres__id == 8
replace M5 = 1 if  interview__key == "31-83-82-01" & membres__id == 3
replace M5 = 1 if  interview__key == "60-81-11-86" & membres__id == 2
replace M5 = 1 if  interview__key == "91-09-76-36" & membres__id == 3
replace M5 = 1 if  interview__key == "28-96-95-72" & membres__id == 9
replace M5 = 1 if  interview__key == "17-97-65-84" & membres__id == 3
replace M5 = 1 if  interview__key == "65-44-97-02" & membres__id == 3
replace M5 = 1 if  interview__key == "99-25-96-03" & membres__id == 3
replace M5 = 1 if  interview__key == "16-57-83-08" & membres__id == 6
replace M5 = 1 if  interview__key == "97-28-06-36" & membres__id == 6
replace M5 = 1 if  interview__key == "56-36-37-56" & membres__id == 5
replace M5 = 1 if  interview__key == "05-01-95-14" & membres__id == 2
replace M5 = 1 if  interview__key == "43-41-06-73" & membres__id == 10
replace M5 = 1 if  interview__key == "03-39-58-58" & membres__id == 5
replace M5 = 1 if  interview__key == "06-31-70-79" & membres__id == 7
replace M5 = 1 if  interview__key == "20-54-49-86" & membres__id == 4
replace M5 = 1 if  interview__key == "50-80-13-07" & membres__id == 3
replace M5 = 1 if  interview__key == "69-34-02-30" & membres__id == 6
replace M5 = 1 if  interview__key == "67-40-12-17" & membres__id == 3
replace M5 = 1 if  interview__key == "79-57-22-28" & membres__id == 4
replace M5 = 1 if  interview__key == "74-17-18-04" & membres__id == 4
replace M5 = 1 if  interview__key == "61-21-96-68" & membres__id == 6
replace M5 = 1 if  interview__key == "63-43-73-98" & membres__id == 5
replace M5 = 1 if  interview__key == "97-14-35-85" & membres__id == 2
replace M5 = 1 if  interview__key == "69-48-52-10" & membres__id == 4
replace M5 = 1 if  interview__key == "96-83-23-91" & membres__id == 3
replace M5 = 1 if  interview__key == "44-53-68-46" & membres__id == 4
replace M5 = 1 if  interview__key == "17-91-07-17" & membres__id == 5
replace M5 = 1 if  interview__key == "27-77-67-44" & membres__id == 2
replace M5 = 1 if  interview__key == "98-52-32-42" & membres__id == 6
replace M5 = 1 if  interview__key == "87-85-91-67" & membres__id == 7
replace M5 = 1 if  interview__key == "04-07-85-66" & membres__id == 4
replace M5 = 1 if  interview__key == "22-99-64-48" & membres__id == 3
replace M5 = 1 if  interview__key == "22-46-91-63" & membres__id == 2
replace M5 = 1 if  interview__key == "62-99-06-56" & membres__id == 3
replace M5 = 1 if  interview__key == "62-99-06-56" & membres__id == 10
replace M5 = 1 if  interview__key == "71-96-88-58" & membres__id == 7
replace M5 = 1 if  interview__key == "13-08-68-67" & membres__id == 7
replace M5 = 1 if  interview__key == "93-17-04-09" & membres__id == 9
replace M5 = 1 if  interview__key == "93-17-04-09" & membres__id == 10
replace M5 = 1 if  interview__key == "64-99-34-16" & membres__id == 7
replace M5 = 1 if  interview__key == "65-88-23-55" & membres__id == 6
replace M5 = 1 if  interview__key == "19-37-48-95" & membres__id == 7
replace M5 = 1 if  interview__key == "83-56-98-06" & membres__id == 3
replace M5 = 1 if  interview__key == "09-76-47-41" & membres__id == 3
replace M5 = 1 if  interview__key == "58-30-92-83" & membres__id == 3
replace M5 = 1 if  interview__key == "77-74-39-92" & membres__id == 5
replace M5 = 1 if  interview__key == "61-95-61-97" & membres__id == 3
replace M5 = 1 if  interview__key == "85-42-39-00" & membres__id == 3
replace M5 = 1 if  interview__key == "79-14-80-55" & membres__id == 3
replace M5 = 1 if  interview__key == "14-16-31-43" & membres__id == 2
replace M5 = 1 if  interview__key == "86-22-25-42" & membres__id == 4
replace M5 = 1 if  interview__key == "19-64-82-02" & membres__id == 5
replace M5 = 1 if  interview__key == "18-50-80-23" & membres__id == 7
replace M5 = 1 if  interview__key == "77-52-28-15" & membres__id == 4
replace M5 = 1 if  interview__key == "14-86-20-35" & membres__id == 1
replace M5 = 1 if  interview__key == "13-18-58-59" & membres__id == 4
replace M5 = 1 if  interview__key == "90-13-72-60" & membres__id == 3
replace M5 = 1 if  interview__key == "98-39-53-38" & membres__id == 1
replace M5 = 1 if  interview__key == "62-21-46-59" & membres__id == 3
replace M5 = 1 if  interview__key == "95-79-16-91" & membres__id == 3
replace M5 = 1 if  interview__key == "69-19-07-17" & membres__id == 3
replace M5 = 1 if  interview__key == "63-56-64-21" & membres__id == 5
replace M5 = 1 if  interview__key == "17-56-77-38" & membres__id == 5
replace M5 = 1 if  interview__key == "39-60-96-16" & membres__id == 3
replace M5 = 1 if  interview__key == "96-28-22-23" & membres__id == 3
replace M5 = 1 if  interview__key == "05-38-91-50" & membres__id == 4
replace M5 = 1 if  interview__key == "64-13-26-62" & membres__id == 3
replace M5 = 1 if  interview__key == "36-28-04-00" & membres__id == 4
replace M5 = 1 if  interview__key == "15-57-44-00" & membres__id == 13
replace M5 = 1 if  interview__key == "75-11-69-22" & membres__id == 10
replace M5 = 1 if  interview__key == "54-99-30-39" & membres__id == 3
replace M5 = 1 if  interview__key == "17-98-72-27" & membres__id == 4
replace M5 = 1 if  interview__key == "98-21-35-14" & membres__id == 8
replace M5 = 1 if  interview__key == "28-78-44-72" & membres__id == 4
replace M5 = 1 if  interview__key == "42-58-72-85" & membres__id == 5
replace M5 = 1 if  interview__key == "42-58-72-85" & membres__id == 6
replace M5 = 1 if  interview__key == "20-68-70-43" & membres__id == 3
replace M5 = 1 if  interview__key == "04-62-37-16" & membres__id == 4
replace M5 = 1 if  interview__key == "38-67-20-99" & membres__id == 3


*** Correction des Individus dont le sexe est renseigné Masculin par erreur 

replace M5 = 2 if  interview__key == "99-08-06-87" & membres__id == 5
replace M5 = 2 if  interview__key == "55-37-50-65" & membres__id == 3
replace M5 = 2 if  interview__key == "41-42-18-10" & membres__id == 4
replace M5 = 2 if  interview__key == "32-40-20-82" & membres__id == 3
replace M5 = 2 if  interview__key == "13-81-88-34" & membres__id == 7
replace M5 = 2 if  interview__key == "62-47-56-71" & membres__id == 3
replace M5 = 2 if  interview__key == "21-17-34-43" & membres__id == 6
replace M5 = 2 if  interview__key == "42-99-21-66" & membres__id == 4
replace M5 = 2 if  interview__key == "04-61-73-30" & membres__id == 1
replace M5 = 2 if  interview__key == "44-30-68-00" & membres__id == 4
replace M5 = 2 if  interview__key == "03-84-17-51" & membres__id == 5
replace M5 = 2 if  interview__key == "38-55-83-13" & membres__id == 5
replace M5 = 2 if  interview__key == "18-09-30-16" & membres__id == 1
replace M5 = 2 if  interview__key == "16-75-50-44" & membres__id == 5
replace M5 = 2 if  interview__key == "06-54-86-28" & membres__id == 3
replace M5 = 2 if  interview__key == "99-73-33-34" & membres__id == 2
replace M5 = 2 if  interview__key == "81-37-08-41" & membres__id == 4
replace M5 = 2 if  interview__key == "30-09-63-63" & membres__id == 5
replace M5 = 2 if  interview__key == "96-47-72-95" & membres__id == 1
replace M5 = 2 if  interview__key == "52-56-90-19" & membres__id == 4
replace M5 = 2 if  interview__key == "68-01-26-12" & membres__id == 3
replace M5 = 2 if  interview__key == "17-33-10-98" & membres__id == 8
replace M5 = 2 if  interview__key == "08-22-47-80" & membres__id == 4
replace M5 = 2 if  interview__key == "37-55-28-24" & membres__id == 4
replace M5 = 2 if  interview__key == "43-26-35-28" & membres__id == 6
replace M5 = 2 if  interview__key == "45-15-52-69" & membres__id == 3
replace M5 = 2 if  interview__key == "45-15-52-69" & membres__id == 8
replace M5 = 2 if  interview__key == "59-08-97-08" & membres__id == 4
replace M5 = 2 if  interview__key == "09-41-24-72" & membres__id == 7
replace M5 = 2 if  interview__key == "68-59-31-92" & membres__id == 6
replace M5 = 2 if  interview__key == "93-99-34-57" & membres__id == 2
replace M5 = 2 if  interview__key == "70-43-73-62" & membres__id == 5
replace M5 = 2 if  interview__key == "73-85-03-05" & membres__id == 6
replace M5 = 2 if  interview__key == "73-85-03-05" & membres__id == 7
replace M5 = 2 if  interview__key == "73-85-03-05" & membres__id == 16
replace M5 = 2 if  interview__key == "09-09-38-30" & membres__id == 3
replace M5 = 2 if  interview__key == "04-15-47-49" & membres__id == 4
replace M5 = 2 if  interview__key == "86-74-90-47" & membres__id == 4
replace M5 = 2 if  interview__key == "62-55-27-24" & membres__id == 9
replace M5 = 2 if  interview__key == "62-55-27-24" & membres__id == 10
replace M5 = 2 if  interview__key == "35-40-25-53" & membres__id == 3
replace M5 = 2 if  interview__key == "19-95-30-43" & membres__id == 1
replace M5 = 2 if  interview__key == "05-81-18-86" & membres__id == 10
replace M5 = 2 if  interview__key == "19-98-69-29" & membres__id == 4
replace M5 = 2 if  interview__key == "17-23-33-24" & membres__id == 1
replace M5 = 2 if  interview__key == "70-44-23-24" & membres__id == 6
replace M5 = 2 if  interview__key == "41-43-18-38" & membres__id == 5
replace M5 = 2 if  interview__key == "41-43-18-38" & membres__id == 7
replace M5 = 2 if  interview__key == "58-15-83-61" & membres__id == 12
replace M5 = 2 if  interview__key == "43-18-66-67" & membres__id == 3
replace M5 = 2 if  interview__key == "51-03-30-88" & membres__id == 11
replace M5 = 2 if  interview__key == "82-30-83-56" & membres__id == 8
replace M5 = 2 if  interview__key == "82-30-83-56" & membres__id == 12
replace M5 = 2 if  interview__key == "16-00-54-14" & membres__id == 5
replace M5 = 2 if  interview__key == "26-23-64-45" & membres__id == 2
replace M5 = 2 if  interview__key == "83-81-63-76" & membres__id == 1
replace M5 = 2 if  interview__key == "68-57-45-66" & membres__id == 3
replace M5 = 2 if  interview__key == "84-49-87-02" & membres__id == 2
replace M5 = 2 if  interview__key == "11-35-03-85" & membres__id == 3
replace M5 = 2 if  interview__key == "69-84-42-63" & membres__id == 6
replace M5 = 2 if  interview__key == "41-65-22-07" & membres__id == 4
replace M5 = 2 if  interview__key == "62-37-05-30" & membres__id == 7
replace M5 = 2 if  interview__key == "54-32-66-35" & membres__id == 5
replace M5 = 2 if  interview__key == "63-43-17-17" & membres__id == 6
replace M5 = 2 if  interview__key == "95-67-51-26" & membres__id == 3
replace M5 = 2 if  interview__key == "02-38-15-84" & membres__id == 4
replace M5 = 2 if  interview__key == "37-46-73-51" & membres__id == 4
replace M5 = 2 if  interview__key == "68-26-79-63" & membres__id == 6
replace M5 = 2 if  interview__key == "08-78-51-97" & membres__id == 3
replace M5 = 2 if  interview__key == "80-04-43-77" & membres__id == 3
replace M5 = 2 if  interview__key == "07-38-60-99" & membres__id == 5
replace M5 = 2 if  interview__key == "20-51-55-36" & membres__id == 10
replace M5 = 2 if  interview__key == "92-17-67-40" & membres__id == 5
replace M5 = 2 if  interview__key == "82-49-12-61" & membres__id == 5
replace M5 = 2 if  interview__key == "34-15-57-77" & membres__id == 12
replace M5 = 2 if  interview__key == "61-88-32-21" & membres__id == 1
replace M5 = 2 if  interview__key == "44-06-62-03" & membres__id == 3
replace M5 = 2 if  interview__key == "03-07-75-98" & membres__id == 4
replace M5 = 2 if  interview__key == "37-60-21-06" & membres__id == 8
replace M5 = 2 if  interview__key == "87-75-09-09" & membres__id == 3
replace M5 = 2 if  interview__key == "87-75-09-09" & membres__id == 4
replace M5 = 2 if  interview__key == "09-15-84-82" & membres__id == 1
replace M5 = 2 if  interview__key == "37-86-46-36" & membres__id == 4
replace M5 = 2 if  interview__key == "79-05-10-32" & membres__id == 7
replace M5 = 2 if  interview__key == "84-23-23-36" & membres__id == 5
replace M5 = 2 if  interview__key == "56-39-19-93" & membres__id == 3
replace M5 = 2 if  interview__key == "78-54-62-02" & membres__id == 2
replace M5 = 2 if  interview__key == "51-05-39-13" & membres__id == 4
replace M5 = 2 if  interview__key == "00-10-20-34" & membres__id == 6
replace M5 = 2 if  interview__key == "40-82-48-39" & membres__id == 4
replace M5 = 2 if  interview__key == "23-27-47-71" & membres__id == 4
replace M5 = 2 if  interview__key == "47-05-82-80" & membres__id == 4
replace M5 = 2 if  interview__key == "35-28-81-05" & membres__id == 5
replace M5 = 2 if  interview__key == "38-45-31-26" & membres__id == 2
replace M5 = 2 if  interview__key == "81-92-43-13" & membres__id == 5
replace M5 = 2 if  interview__key == "37-34-02-60" & membres__id == 1
replace M5 = 2 if  interview__key == "20-40-85-57" & membres__id == 1
replace M5 = 2 if  interview__key == "07-49-78-64" & membres__id == 4
replace M5 = 2 if  interview__key == "95-62-68-71" & membres__id == 5
replace M5 = 2 if  interview__key == "95-62-68-71" & membres__id == 7
replace M5 = 2 if  interview__key == "67-86-12-97" & membres__id == 3
replace M5 = 2 if  interview__key == "86-78-04-23" & membres__id == 4
replace M5 = 2 if  interview__key == "58-44-94-56" & membres__id == 6
replace M5 = 2 if  interview__key == "32-11-37-97" & membres__id == 5
replace M5 = 2 if  interview__key == "75-06-17-22" & membres__id == 5
replace M5 = 2 if  interview__key == "58-02-40-35" & membres__id == 6
replace M5 = 2 if  interview__key == "37-38-79-66" & membres__id == 4
replace M5 = 2 if  interview__key == "15-11-86-24" & membres__id == 1
replace M5 = 2 if  interview__key == "68-63-68-08" & membres__id == 6
replace M5 = 2 if  interview__key == "80-78-08-34" & membres__id == 3
replace M5 = 2 if  interview__key == "46-01-82-90" & membres__id == 3
replace M5 = 2 if  interview__key == "09-73-87-08" & membres__id == 17
replace M5 = 2 if  interview__key == "08-26-86-68" & membres__id == 3
replace M5 = 2 if  interview__key == "79-28-39-00" & membres__id == 2
replace M5 = 2 if  interview__key == "79-28-39-00" & membres__id == 3
replace M5 = 2 if  interview__key == "48-03-78-53" & membres__id == 4
replace M5 = 2 if  interview__key == "13-63-62-08" & membres__id == 2
replace M5 = 2 if  interview__key == "64-23-01-89" & membres__id == 6
replace M5 = 2 if  interview__key == "68-04-20-31" & membres__id == 7
replace M5 = 2 if  interview__key == "85-43-16-69" & membres__id == 7
replace M5 = 2 if  interview__key == "28-76-82-72" & membres__id == 1
replace M5 = 2 if  interview__key == "02-70-61-60" & membres__id == 5
replace M5 = 2 if  interview__key == "21-39-86-21" & membres__id == 1
replace M5 = 2 if  interview__key == "32-69-46-60" & membres__id == 7
replace M5 = 2 if  interview__key == "66-61-42-05" & membres__id == 4
replace M5 = 2 if  interview__key == "82-52-70-38" & membres__id == 3
replace M5 = 2 if  interview__key == "19-54-18-97" & membres__id == 3
replace M5 = 2 if  interview__key == "64-50-25-42" & membres__id == 1
replace M5 = 2 if  interview__key == "30-13-64-91" & membres__id == 4
replace M5 = 2 if  interview__key == "37-40-35-50" & membres__id == 3
replace M5 = 2 if  interview__key == "62-10-17-43" & membres__id == 4
replace M5 = 2 if  interview__key == "62-10-17-43" & membres__id == 5
replace M5 = 2 if  interview__key == "52-94-92-82" & membres__id == 2
replace M5 = 2 if  interview__key == "37-09-27-14" & membres__id == 4
replace M5 = 2 if  interview__key == "19-34-12-21" & membres__id == 3
replace M5 = 2 if  interview__key == "19-34-12-21" & membres__id == 4
replace M5 = 2 if  interview__key == "21-10-03-58" & membres__id == 1
replace M5 = 2 if  interview__key == "36-51-79-53" & membres__id == 8
replace M5 = 2 if  interview__key == "01-40-09-32" & membres__id == 7
replace M5 = 2 if  interview__key == "47-86-23-73" & membres__id == 3
replace M5 = 2 if  interview__key == "12-83-75-45" & membres__id == 2
replace M5 = 2 if  interview__key == "28-96-44-03" & membres__id == 7
replace M5 = 2 if  interview__key == "92-75-60-10" & membres__id == 3
replace M5 = 2 if  interview__key == "19-79-90-31" & membres__id == 2
replace M5 = 2 if  interview__key == "08-88-60-95" & membres__id == 2
replace M5 = 2 if  interview__key == "43-34-92-39" & membres__id == 4
replace M5 = 2 if  interview__key == "82-11-11-18" & membres__id == 7
replace M5 = 2 if  interview__key == "67-08-52-92" & membres__id == 7
replace M5 = 2 if  interview__key == "97-89-89-52" & membres__id == 7
replace M5 = 2 if  interview__key == "83-98-95-78" & membres__id == 3
replace M5 = 2 if  interview__key == "20-76-52-42" & membres__id == 4
replace M5 = 2 if  interview__key == "95-81-61-89" & membres__id == 12
replace M5 = 2 if  interview__key == "25-70-25-66" & membres__id == 3
replace M5 = 2 if  interview__key == "05-32-90-51" & membres__id == 3
replace M5 = 2 if  interview__key == "09-62-68-78" & membres__id == 4
replace M5 = 2 if  interview__key == "74-63-90-09" & membres__id == 4
replace M5 = 2 if  interview__key == "08-90-01-63" & membres__id == 10
replace M5 = 2 if  interview__key == "07-80-75-16" & membres__id == 1
replace M5 = 2 if  interview__key == "57-22-14-66" & membres__id == 4
replace M5 = 2 if  interview__key == "66-87-08-77" & membres__id == 3
replace M5 = 2 if  interview__key == "75-30-11-37" & membres__id == 7
replace M5 = 2 if  interview__key == "12-84-54-66" & membres__id == 1
replace M5 = 2 if  interview__key == "49-04-40-31" & membres__id == 2
replace M5 = 2 if  interview__key == "31-05-11-01" & membres__id == 3
replace M5 = 2 if  interview__key == "47-24-31-33" & membres__id == 6
replace M5 = 2 if  interview__key == "45-74-09-51" & membres__id == 3
replace M5 = 2 if  interview__key == "15-54-60-90" & membres__id == 5
replace M5 = 2 if  interview__key == "25-37-82-55" & membres__id == 5
replace M5 = 2 if  interview__key == "05-18-94-88" & membres__id == 6
replace M5 = 2 if  interview__key == "50-20-44-42" & membres__id == 6
replace M5 = 2 if  interview__key == "23-47-67-04" & membres__id == 4
replace M5 = 2 if  interview__key == "51-00-94-12" & membres__id == 4
replace M5 = 2 if  interview__key == "51-00-94-12" & membres__id == 6
replace M5 = 2 if  interview__key == "49-32-65-09" & membres__id == 5
replace M5 = 2 if  interview__key == "93-21-81-55" & membres__id == 2
replace M5 = 2 if  interview__key == "60-10-11-87" & membres__id == 1
replace M5 = 2 if  interview__key == "60-10-11-87" & membres__id == 2
replace M5 = 2 if  interview__key == "73-51-22-60" & membres__id == 3
replace M5 = 2 if  interview__key == "85-98-16-00" & membres__id == 4
replace M5 = 2 if  interview__key == "70-04-03-65" & membres__id == 1
replace M5 = 2 if  interview__key == "53-77-83-63" & membres__id == 1
replace M5 = 2 if  interview__key == "53-77-83-63" & membres__id == 4
replace M5 = 2 if  interview__key == "53-77-83-63" & membres__id == 6
replace M5 = 2 if  interview__key == "32-98-68-79" & membres__id == 3
replace M5 = 2 if  interview__key == "24-82-37-49" & membres__id == 3
replace M5 = 2 if  interview__key == "07-62-50-31" & membres__id == 6
replace M5 = 2 if  interview__key == "33-79-78-21" & membres__id == 10
replace M5 = 2 if  interview__key == "64-31-84-04" & membres__id == 7
replace M5 = 2 if  interview__key == "05-06-65-26" & membres__id == 2
replace M5 = 2 if  interview__key == "83-79-64-37" & membres__id == 5
replace M5 = 2 if  interview__key == "39-13-14-94" & membres__id == 4
replace M5 = 2 if  interview__key == "97-78-52-34" & membres__id == 8
replace M5 = 2 if  interview__key == "96-69-48-74" & membres__id == 1
replace M5 = 2 if  interview__key == "27-00-32-14" & membres__id == 2
replace M5 = 2 if  interview__key == "51-69-32-90" & membres__id == 1
replace M5 = 2 if  interview__key == "53-00-78-28" & membres__id == 1
replace M5 = 2 if  interview__key == "78-68-03-93" & membres__id == 5
replace M5 = 2 if  interview__key == "18-24-37-76" & membres__id == 6
replace M5 = 2 if  interview__key == "95-56-31-28" & membres__id == 1
replace M5 = 2 if  interview__key == "59-20-32-44" & membres__id == 5
replace M5 = 2 if  interview__key == "37-34-23-11" & membres__id == 3
replace M5 = 2 if  interview__key == "37-34-23-11" & membres__id == 6
replace M5 = 2 if  interview__key == "37-34-23-11" & membres__id == 7
replace M5 = 2 if  interview__key == "76-52-04-34" & membres__id == 6
replace M5 = 2 if  interview__key == "16-32-61-55" & membres__id == 2
replace M5 = 2 if  interview__key == "25-57-03-21" & membres__id == 4
replace M5 = 2 if  interview__key == "15-59-54-02" & membres__id == 7
replace M5 = 2 if  interview__key == "78-61-39-19" & membres__id == 2
replace M5 = 2 if  interview__key == "88-40-95-81" & membres__id == 3
replace M5 = 2 if  interview__key == "56-92-28-57" & membres__id == 4
replace M5 = 2 if  interview__key == "82-41-88-02" & membres__id == 6
replace M5 = 2 if  interview__key == "56-83-10-49" & membres__id == 9
replace M5 = 2 if  interview__key == "21-20-57-21" & membres__id == 5
replace M5 = 2 if  interview__key == "61-51-13-11" & membres__id == 7
replace M5 = 2 if  interview__key == "79-00-12-04" & membres__id == 4
replace M5 = 2 if  interview__key == "88-35-79-46" & membres__id == 3
replace M5 = 2 if  interview__key == "74-29-04-70" & membres__id == 5
replace M5 = 2 if  interview__key == "80-37-05-68" & membres__id == 5
replace M5 = 2 if  interview__key == "50-36-31-24" & membres__id == 4
replace M5 = 2 if  interview__key == "46-80-50-29" & membres__id == 17
replace M5 = 2 if  interview__key == "66-10-42-84" & membres__id == 2
replace M5 = 2 if  interview__key == "27-44-56-06" & membres__id == 4
replace M5 = 2 if  interview__key == "21-04-13-28" & membres__id == 3
replace M5 = 2 if  interview__key == "39-77-40-58" & membres__id == 2
replace M5 = 2 if  interview__key == "14-36-98-10" & membres__id == 9
replace M5 = 2 if  interview__key == "19-40-51-25" & membres__id == 4
replace M5 = 2 if  interview__key == "06-39-40-51" & membres__id == 1
replace M5 = 2 if  interview__key == "99-32-19-48" & membres__id == 5
replace M5 = 2 if  interview__key == "80-58-94-50" & membres__id == 5
replace M5 = 2 if  interview__key == "80-58-94-50" & membres__id == 6
replace M5 = 2 if  interview__key == "80-58-94-50" & membres__id == 7
replace M5 = 2 if  interview__key == "82-34-51-90" & membres__id == 1
replace M5 = 2 if  interview__key == "09-91-66-83" & membres__id == 13
replace M5 = 2 if  interview__key == "79-91-38-94" & membres__id == 5
replace M5 = 2 if  interview__key == "34-97-92-73" & membres__id == 14
replace M5 = 2 if  interview__key == "26-29-53-17" & membres__id == 4
replace M5 = 2 if  interview__key == "85-11-94-30" & membres__id == 5
replace M5 = 2 if  interview__key == "71-66-53-83" & membres__id == 3
replace M5 = 2 if  interview__key == "86-63-77-21" & membres__id == 4
replace M5 = 2 if  interview__key == "49-56-34-49" & membres__id == 2
replace M5 = 2 if  interview__key == "17-89-98-98" & membres__id == 7
replace M5 = 2 if  interview__key == "80-73-64-68" & membres__id == 1
replace M5 = 2 if  interview__key == "20-42-38-75" & membres__id == 3
replace M5 = 2 if  interview__key == "61-55-89-23" & membres__id == 5
replace M5 = 2 if  interview__key == "53-28-18-67" & membres__id == 3
replace M5 = 2 if  interview__key == "53-28-18-67" & membres__id == 18
replace M5 = 2 if  interview__key == "97-52-42-39" & membres__id == 6
replace M5 = 2 if  interview__key == "39-03-50-43" & membres__id == 4
replace M5 = 2 if  interview__key == "48-09-93-36" & membres__id == 3
replace M5 = 2 if  interview__key == "56-54-06-07" & membres__id == 3
replace M5 = 2 if  interview__key == "63-77-69-77" & membres__id == 3
replace M5 = 2 if  interview__key == "06-29-99-12" & membres__id == 4
replace M5 = 2 if  interview__key == "13-58-42-18" & membres__id == 4
replace M5 = 2 if  interview__key == "36-19-70-38" & membres__id == 3
replace M5 = 2 if  interview__key == "36-19-70-38" & membres__id == 7
replace M5 = 2 if  interview__key == "45-02-71-39" & membres__id == 3
replace M5 = 2 if  interview__key == "51-29-10-57" & membres__id == 1
replace M5 = 2 if  interview__key == "59-31-30-06" & membres__id == 3
replace M5 = 2 if  interview__key == "04-58-44-09" & membres__id == 3
replace M5 = 2 if  interview__key == "77-59-69-81" & membres__id == 3
replace M5 = 2 if  interview__key == "62-81-02-17" & membres__id == 8
replace M5 = 2 if  interview__key == "75-07-63-71" & membres__id == 13
replace M5 = 2 if  interview__key == "16-53-15-48" & membres__id == 4
replace M5 = 2 if  interview__key == "58-56-73-10" & membres__id == 3
replace M5 = 2 if  interview__key == "09-46-04-64" & membres__id == 4
replace M5 = 2 if  interview__key == "09-46-04-64" & membres__id == 5
replace M5 = 2 if  interview__key == "75-05-02-04" & membres__id == 4
replace M5 = 2 if  interview__key == "34-21-91-80" & membres__id == 2
replace M5 = 2 if  interview__key == "29-03-17-23" & membres__id == 2
replace M5 = 2 if  interview__key == "35-67-43-07" & membres__id == 3
replace M5 = 2 if  interview__key == "35-67-43-07" & membres__id == 9
replace M5 = 2 if  interview__key == "55-51-63-51" & membres__id == 7
replace M5 = 2 if  interview__key == "55-51-63-51" & membres__id == 8
replace M5 = 2 if  interview__key == "87-46-57-66" & membres__id == 2
replace M5 = 2 if  interview__key == "61-62-61-64" & membres__id == 1
replace M5 = 2 if  interview__key == "61-62-61-64" & membres__id == 5
replace M5 = 2 if  interview__key == "36-46-53-37" & membres__id == 2
replace M5 = 2 if  interview__key == "36-46-53-37" & membres__id == 7
replace M5 = 2 if  interview__key == "32-37-68-82" & membres__id == 5
replace M5 = 2 if  interview__key == "82-52-54-86" & membres__id == 6
replace M5 = 2 if  interview__key == "10-08-17-59" & membres__id == 16
replace M5 = 2 if  interview__key == "89-18-52-27" & membres__id == 6
replace M5 = 2 if  interview__key == "10-94-10-52" & membres__id == 3
replace M5 = 2 if  interview__key == "71-45-22-91" & membres__id == 3
replace M5 = 2 if  interview__key == "03-06-62-84" & membres__id == 4
replace M5 = 2 if  interview__key == "04-27-75-15" & membres__id == 3
replace M5 = 2 if  interview__key == "03-95-57-55" & membres__id == 1
replace M5 = 2 if  interview__key == "96-54-78-43" & membres__id == 8
replace M5 = 2 if  interview__key == "71-91-52-29" & membres__id == 2
replace M5 = 2 if  interview__key == "71-91-52-29" & membres__id == 5
replace M5 = 2 if  interview__key == "24-78-78-11" & membres__id == 2
replace M5 = 2 if  interview__key == "43-92-99-08" & membres__id == 4
replace M5 = 2 if  interview__key == "39-83-62-44" & membres__id == 2
replace M5 = 2 if  interview__key == "51-21-99-80" & membres__id == 8
replace M5 = 2 if  interview__key == "14-16-15-19" & membres__id == 4
replace M5 = 2 if  interview__key == "42-50-32-76" & membres__id == 4
replace M5 = 2 if  interview__key == "60-87-25-33" & membres__id == 4
replace M5 = 2 if  interview__key == "83-20-70-79" & membres__id == 3
replace M5 = 2 if  interview__key == "77-63-57-65" & membres__id == 3
replace M5 = 2 if  interview__key == "89-36-27-30" & membres__id == 3
replace M5 = 2 if  interview__key == "89-36-27-30" & membres__id == 6
replace M5 = 2 if  interview__key == "63-30-40-29" & membres__id == 3
replace M5 = 2 if  interview__key == "35-76-73-39" & membres__id == 4
replace M5 = 2 if  interview__key == "87-41-18-18" & membres__id == 2
replace M5 = 2 if  interview__key == "72-73-56-97" & membres__id == 4
replace M5 = 2 if  interview__key == "47-59-36-64" & membres__id == 3
replace M5 = 2 if  interview__key == "21-18-70-75" & membres__id == 1
replace M5 = 2 if  interview__key == "86-86-57-94" & membres__id == 12
replace M5 = 2 if  interview__key == "93-11-87-18" & membres__id == 3
replace M5 = 2 if  interview__key == "70-02-69-91" & membres__id == 3
replace M5 = 2 if  interview__key == "15-60-91-04" & membres__id == 1
replace M5 = 2 if  interview__key == "24-12-02-95" & membres__id == 3
replace M5 = 2 if  interview__key == "83-24-77-80" & membres__id == 5
replace M5 = 2 if  interview__key == "22-08-99-96" & membres__id == 4
replace M5 = 2 if  interview__key == "21-16-71-41" & membres__id == 4
replace M5 = 2 if  interview__key == "69-09-53-83" & membres__id == 1
replace M5 = 2 if  interview__key == "65-44-97-02" & membres__id == 2
replace M5 = 2 if  interview__key == "16-41-02-85" & membres__id == 4
replace M5 = 2 if  interview__key == "28-36-09-03" & membres__id == 3
replace M5 = 2 if  interview__key == "88-81-11-03" & membres__id == 6
replace M5 = 2 if  interview__key == "34-81-83-86" & membres__id == 3
replace M5 = 2 if  interview__key == "97-28-06-36" & membres__id == 5
replace M5 = 2 if  interview__key == "34-43-40-44" & membres__id == 3
replace M5 = 2 if  interview__key == "18-60-80-63" & membres__id == 3
replace M5 = 2 if  interview__key == "05-01-95-14" & membres__id == 1
replace M5 = 2 if  interview__key == "83-88-04-29" & membres__id == 3
replace M5 = 2 if  interview__key == "67-51-10-93" & membres__id == 3
replace M5 = 2 if  interview__key == "71-15-81-07" & membres__id == 3
replace M5 = 2 if  interview__key == "16-98-42-30" & membres__id == 5
replace M5 = 2 if  interview__key == "43-41-06-73" & membres__id == 6
replace M5 = 2 if  interview__key == "31-29-21-17" & membres__id == 3
replace M5 = 2 if  interview__key == "20-22-43-10" & membres__id == 3
replace M5 = 2 if  interview__key == "06-31-70-79" & membres__id == 5
replace M5 = 2 if  interview__key == "56-19-38-46" & membres__id == 8
replace M5 = 2 if  interview__key == "70-02-59-56" & membres__id == 3
replace M5 = 2 if  interview__key == "68-45-79-58" & membres__id == 4
replace M5 = 2 if  interview__key == "48-98-62-03" & membres__id == 7
replace M5 = 2 if  interview__key == "63-37-66-87" & membres__id == 6
replace M5 = 2 if  interview__key == "57-71-40-52" & membres__id == 9
replace M5 = 2 if  interview__key == "91-05-24-42" & membres__id == 3
replace M5 = 2 if  interview__key == "13-46-12-85" & membres__id == 4
replace M5 = 2 if  interview__key == "88-32-35-19" & membres__id == 9
replace M5 = 2 if  interview__key == "06-88-20-83" & membres__id == 4
replace M5 = 2 if  interview__key == "06-88-20-83" & membres__id == 9
replace M5 = 2 if  interview__key == "20-50-15-78" & membres__id == 7
replace M5 = 2 if  interview__key == "20-50-15-78" & membres__id == 8
replace M5 = 2 if  interview__key == "02-29-36-66" & membres__id == 3
replace M5 = 2 if  interview__key == "83-56-17-86" & membres__id == 4
replace M5 = 2 if  interview__key == "10-74-20-01" & membres__id == 4
replace M5 = 2 if  interview__key == "46-64-55-17" & membres__id == 6
replace M5 = 2 if  interview__key == "83-62-55-94" & membres__id == 3
replace M5 = 2 if  interview__key == "50-83-20-09" & membres__id == 4
replace M5 = 2 if  interview__key == "52-93-97-49" & membres__id == 7
replace M5 = 2 if  interview__key == "52-93-97-49" & membres__id == 10
replace M5 = 2 if  interview__key == "92-85-25-29" & membres__id == 3
replace M5 = 2 if  interview__key == "36-29-88-74" & membres__id == 1
replace M5 = 2 if  interview__key == "36-29-88-74" & membres__id == 2
replace M5 = 2 if  interview__key == "05-16-64-56" & membres__id == 1
replace M5 = 2 if  interview__key == "87-51-77-53" & membres__id == 1
replace M5 = 2 if  interview__key == "62-99-06-56" & membres__id == 8
replace M5 = 2 if  interview__key == "65-00-46-70" & membres__id == 3
replace M5 = 2 if  interview__key == "65-00-46-70" & membres__id == 4
replace M5 = 2 if  interview__key == "42-70-44-15" & membres__id == 1
replace M5 = 2 if  interview__key == "48-83-91-45" & membres__id == 1
replace M5 = 2 if  interview__key == "28-83-85-50" & membres__id == 3
replace M5 = 2 if  interview__key == "46-21-26-37" & membres__id == 3
replace M5 = 2 if  interview__key == "82-79-22-14" & membres__id == 4
replace M5 = 2 if  interview__key == "71-96-88-58" & membres__id == 4
replace M5 = 2 if  interview__key == "93-17-04-09" & membres__id == 11
replace M5 = 2 if  interview__key == "64-99-34-16" & membres__id == 3
replace M5 = 2 if  interview__key == "64-99-34-16" & membres__id == 6
replace M5 = 2 if  interview__key == "16-15-83-98" & membres__id == 1
replace M5 = 2 if  interview__key == "22-62-81-87" & membres__id == 9
replace M5 = 2 if  interview__key == "03-15-03-92" & membres__id == 3
replace M5 = 2 if  interview__key == "80-22-90-15" & membres__id == 8
replace M5 = 2 if  interview__key == "32-07-61-27" & membres__id == 3
replace M5 = 2 if  interview__key == "07-71-91-52" & membres__id == 2
replace M5 = 2 if  interview__key == "87-54-36-08" & membres__id == 3
replace M5 = 2 if  interview__key == "25-39-10-46" & membres__id == 2
replace M5 = 2 if  interview__key == "21-76-43-99" & membres__id == 3
replace M5 = 2 if  interview__key == "87-63-41-62" & membres__id == 5
replace M5 = 2 if  interview__key == "87-63-41-62" & membres__id == 6
replace M5 = 2 if  interview__key == "86-22-25-42" & membres__id == 3
replace M5 = 2 if  interview__key == "18-50-80-23" & membres__id == 3
replace M5 = 2 if  interview__key == "18-50-80-23" & membres__id == 8
replace M5 = 2 if  interview__key == "20-34-60-66" & membres__id == 4
replace M5 = 2 if  interview__key == "59-01-82-92" & membres__id == 5
replace M5 = 2 if  interview__key == "27-59-22-27" & membres__id == 7
replace M5 = 2 if  interview__key == "32-00-07-01" & membres__id == 6
replace M5 = 2 if  interview__key == "17-19-44-37" & membres__id == 4
replace M5 = 2 if  interview__key == "16-54-97-22" & membres__id == 6
replace M5 = 2 if  interview__key == "53-69-80-92" & membres__id == 3
replace M5 = 2 if  interview__key == "75-29-11-84" & membres__id == 4
replace M5 = 2 if  interview__key == "72-02-14-52" & membres__id == 5
replace M5 = 2 if  interview__key == "62-21-46-59" & membres__id == 2
replace M5 = 2 if  interview__key == "95-79-16-91" & membres__id == 4
replace M5 = 2 if  interview__key == "28-47-67-73" & membres__id == 3
replace M5 = 2 if  interview__key == "94-39-25-22" & membres__id == 7
replace M5 = 2 if  interview__key == "25-70-89-51" & membres__id == 5
replace M5 = 2 if  interview__key == "25-70-89-51" & membres__id == 8
replace M5 = 2 if  interview__key == "45-57-73-84" & membres__id == 3
replace M5 = 2 if  interview__key == "29-55-41-88" & membres__id == 3
replace M5 = 2 if  interview__key == "97-60-88-31" & membres__id == 12
replace M5 = 2 if  interview__key == "78-40-82-20" & membres__id == 1
replace M5 = 2 if  interview__key == "78-40-82-20" & membres__id == 2
replace M5 = 2 if  interview__key == "07-83-88-58" & membres__id == 5
replace M5 = 2 if  interview__key == "54-00-50-64" & membres__id == 6
replace M5 = 2 if  interview__key == "32-12-64-79" & membres__id == 1
replace M5 = 2 if  interview__key == "63-74-34-50" & membres__id == 4
replace M5 = 2 if  interview__key == "82-96-45-62" & membres__id == 3
replace M5 = 2 if  interview__key == "19-80-46-50" & membres__id == 7
replace M5 = 2 if  interview__key == "11-55-36-58" & membres__id == 3
replace M5 = 2 if  interview__key == "55-19-73-27" & membres__id == 5
replace M5 = 2 if  interview__key == "45-53-98-21" & membres__id == 7
replace M5 = 2 if  interview__key == "01-85-35-56" & membres__id == 1
replace M5 = 2 if  interview__key == "58-95-15-24" & membres__id == 1
replace M5 = 2 if  interview__key == "47-65-88-30" & membres__id == 2
replace M5 = 2 if  interview__key == "92-67-32-28" & membres__id == 3
replace M5 = 2 if  interview__key == "76-74-04-15" & membres__id == 10





count if !missing(M5) & Statut_Res== 0 // tous ceux qui ont repondu à la question M5 n'y avait pas le droit


*replace commentaire="tous ceux qui ont repondu à la question M5 n'y avait pas le droit car l'individu n'est pas resident" if !missing(M5) & Statut_Res== 0

*export excel interview__key HH2 HH12 HH13 M6_J membre_id_v1 V1MODINTR commentaire using "$folderpath/document/comp_menage_M5_nonresident" if !missing(M5) & Statut_Res== 0 , firstrow(varl) replace


**Pas de personnes pour qui la données sur le sexe est manquante

*drop if missing(M5) & Statut_Res==1 

// M6_J . Veuillez saisir le jour de naissance de %rostertitle% ?

count if missing(M6_J) & Statut_Res==1 // 6 personnes pour qui on a pas le  jour de naissance

replace commentaire="personnes pour qui on a pas le  jour de naissance" if missing(M6_J) & Statut_Res==1

**Exportation des individus potentiellement concernés

quietly count if missing(M6_J) & Statut_Res==1
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M6_J membre_id_v1 V1MODINTR commentaire using "$folderpath/document/comp_menage_jour_naiss" if missing(M6_J) & Statut_Res==1 , firstrow(varl) replace
}
**

count if !missing(M6_J) & Statut_Res== 0 // tous ceux qui ont repondu à la question y avait le droit

// M6_M. Mois de naissance de %rostertitle% ?

count if missing(M6_M) & Statut_Res==1 // 6 personnes pour qui on a pas le mois de naissance

replace commentaire="personnes pour qui on a pas le mois de naissance" if missing(M6_M) & Statut_Res==1

**Exportation des individus potentiellement concernés

quietly count if missing(M6_M) & Statut_Res==1
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M6_M membre_id_v1 V1MODINTR commentaire using "$folderpath/document/comp_menage_mois_naiss" if missing(M6_M) & Statut_Res==1 , firstrow(varl) replace
}
**

count if !missing(M6_M) & Statut_Res== 0 // tous ceux qui ont repondu à la question y avait le droit

// M6_A. Quelle est l'année de naissance de %rostertitle% ?

count if missing(M6_A) & Statut_Res==1 // 3 personnes pour qui on a pas l'année de naissance

replace commentaire="personnes pour qui on a pas l'année de naissance" if missing(M6_A) & Statut_Res==1


**Exportation des individus potentiellement concernés

quietly count if missing(M6_A) & Statut_Res==1
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M6_A membre_id_v1 V1MODINTR commentaire using "$folderpath/document/comp_menage_annee_naiss" if missing(M6_A) & Statut_Res==1 , firstrow(varl) replace
}



count if missing(M6_A) & Statut_Res==1 & membre_id_v1!="##N/A##" // 3 personnes pour qui on a pas l'année de naissance


count if !missing(M6_A) & Statut_Res== 0 // tous ceux qui ont repondu à la question y avait le droit

ta M6_A if Statut_Res==1


ta AgeAnnee if Statut_Res==1

* On constate qu'il a une valeur aberante qui vaut 112 pour interview__key =="39-95-24-84" & membres__id==1

replace AgeAnnee=0 if  AgeAnnee ==-9998

cap drop zen
gen zen = 1962 if interview__key=="15-80-82-96" & membres__id==1 

replace AgeAnnee=2026 -zen if interview__key=="15-80-82-96" & membres__id==1
replace M6_A = zen if  interview__key=="15-80-82-96" & membres__id==1
replace M7 = 2026 -zen if  interview__key=="15-80-82-96" & membres__id==1



replace zen = 2003 if interview__key=="79-96-12-50" & membres__id==2 

replace AgeAnnee=2026 -zen if interview__key=="79-96-12-50" & membres__id==2
replace M6_A = zen if  interview__key=="79-96-12-50" & membres__id==2
replace M7 = 2026 -zen if  interview__key=="79-96-12-50" & membres__id==2

cap drop zen








* On constate qu'il a des valeurs aberantes sur la variable AgeAnnee


//M7. Quel âge avait %rostertitle% à son dernier anniversaire?

count if missing(M7) & M6_A==9998 // 8 personnes pour qui on a pas l'age de naissance

* br interview__key membres__id M6_A M7 AgeAnnee M4Confirm  if missing(M7) & M6_A==9998




count if missing(M7) & M6_A==.a // 3 personnes pour qui on a pas l'age et l'année de naissance sont non renseignées

count if missing(M7) & M6_A==9998 // 8 personnes pour qui on a pas l'age et l'année de naissance sont non renseignées


count if AgeAnnee==.a & Statut_Res==1 // 2 personnes pour qui on a pas l'age et l'année de naissance sont non renseignées : Tous des téléopérateurs

* br interview__key membres__id M6_A M7 AgeAnnee M4Confirm  if AgeAnnee==.a & Statut_Res==1



* br interview__key membres__id M6_A M7 AgeAnnee M4Confirm  rgmen if AgeAnnee==.a & Statut_Res==1

ta HH2 if AgeAnnee==.a & Statut_Res==1

replace commentaire="personnes pour qui on a pas l'age de naissance" if AgeAnnee==.a & Statut_Res==1

replace commentaire="(53) personnes pour qui on a pas l'age et l'année de naissance sont non renseignées : Tous des téléopérateurs" if AgeAnnee==.a & Statut_Res==1


**Exportation des individus potentiellement concernés

quietly count if AgeAnnee==.a & Statut_Res==1
if r(N)>0 {
export excel interview__key HH13 M6_A M7 membre_id_v1 V1MODINTR commentaire using "$folderpath/document/Sans_Age" if AgeAnnee==.a & Statut_Res==1, firstrow(varl) replace
}

*export excel interview__key HH13 M6_A M7 membre_id_v1 V1MODINTR commentaire using "$folderpath/document/Sans_Age_AGterrain_" if AgeAnnee==.a & Statut_Res==1 & rgmen==1, firstrow(varl) replace

quietly count if AgeAnnee==.a & Statut_Res==1 & rgmen==2
if r(N)>0 {
export excel interview__key HH13 M6_A M7 membre_id_v1 V1MODINTR commentaire using "$folderpath/document/Sans_Age_AGteleoperateur" if AgeAnnee==.a & Statut_Res==1 & rgmen==2, firstrow(varl) replace
}

/*
interview__key	membres__id


*/
**

count if !missing(M7) & M6_A !=9998 // tous ceux qui ont repondu à la question y avait le droit


// AgeAnnee

count if missing(AgeAnnee) & Statut_Res == 1 // 2  personnes pour qui l'age est manquant

**Exportation des individus potentiellement concernés

quietly count if missing(AgeAnnee) & Statut_Res == 1
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M6_A M6_J M6_M M7 AgeAnnee M5 membre_id_v1 V1MODINTR rgmen using "$folderpath/document/comp_menage_AgeAnnee" if missing(AgeAnnee) & Statut_Res == 1, firstrow(varl) replace
}
**

********** SUPPRESSION DES INDIVIDUS SANS AGE ********************

*cap drop if AgeAnnee==.a & Statut_Res==1 & rgmen==2

*******************************************


*suppression des individus pour qui l'age est manquant

*drop if AgeAnnee ==.a
*

*count if !missing(AgeAnnee) & Statut_Res !=1 // tous ceux qui ont repondu à la section avait le droit 

ta AgeAnnee if Statut_Res==1,miss // plusieurs valeurs aberrantes dans la variable AgeAnnee. 

*br interview__key  membres__id M6_A M6_J M6_M M7 AgeAnnee M4Confirm if AgeAnnee >99 & !missing(AgeAnnee)

*br interview__key  membres__id M6_A M6_J M6_M M7 AgeAnnee M4Confirm if AgeAnnee <0

replace AgeAnnee=0 if AgeAnnee <0

**Proposition de Correction des valeurs aberrantes dans AgeAnnee

*L'information de l'année de naissance a été reporté dans la variable Age (M7).
count if AgeAnnee >1000 & !missing(AgeAnnee)

*replace M6_A=M7 if AgeAnnee >1000 & !missing(AgeAnnee)
*replace AgeAnnee= 2015 - M6_A if inlist(M7,2004,2009,1995)
*replace M7 =. if inlist(M7,2004,2009,1995)


**

count if M4 ==1 & AgeAnnee < 15  // 1 chef  chef de menage agé de moins de 15. Mais il s'agit d'un menage où il est le seul membre

** Age et lien de parenté
// creation de variable 
cap drop cm
gen cm = M4==1
cap drop agecm
gen agecm = cm * AgeAnnee if M4==1
bysort interview__key : egen Age_Cm_men = total( agecm)
cap drop ecart_age
gen ecart_age = Age_Cm_men - AgeAnnee
cap drop ecart_age1
gen ecart_age1 = AgeAnnee - Age_Cm_men



// test des ecarts entre l'age de l'indivu et celui de ses parents

count if ecart_age1 < 11 & M4 == 5 // pas de CM dont le parent en est agé de moins de 11
count if ((ecart_age < 11 & M4 == 3 & M5 ==2) | (ecart_age < 14 & M4 == 3 & M5 ==1)) & agecm !=. // pas CM agé de moins 11/14 par rapport à son fils/filles

count if AgeAnnee != M4Confirm // M4Confirm est l'age confirmé au moment de l'entretien, c'est donc la vrai valeurs de l'age. la variable AgeAnnee et M4Confirm sont différentes pour 50% des individu. 


// M8. Est-ce que la mère biologique de %rostertitle% est encore en vie ? 

count if missing(M8) & Statut_Res==1 & membre_id_v1== "##N/A##" & AgeAnnee < 18 & ((inlist(M4,3,4,7,8)| inlist(V1M4,3,4,7,8))) // 3 individus pour qui la question n'a pas été repondu

*replace commentaire="individus pour qui la question M8 n'a pas été repondu" if missing(M8) & Statut_Res==1 & membre_id_v1== "##N/A##" & AgeAnnee < 18 & ((inlist(M4,3,4,7,8)| inlist(V1M4,3,4,7,8)))

**Exportation des individus potentiellement concernés

*export excel interview__key HH13 M8 membre_id_v1 V1MODINTR commentaire using "$folderpath/document/comp_menage_mere_en_vie" if missing(M8) & Statut_Res==1 & membre_id_v1== "##N/A##" & AgeAnnee < 18 & ((inlist(M4,3,4,7,8)| inlist(V1M4,3,4,7,8))), firstrow(varl) replace
**


count if !missing(M8) & Statut_Res==0 

count if !missing(M8) & membre_id_v1 != "##N/A##" 

count if !missing(M8) & AgeAnnee > 18  

count if !missing(M8) & AgeAnnee < 18 & !inlist(M4,3,4,7,8) & !inlist(V1M4,3,4,7,8) // tous les individus ayant répondu à la question y avait droit



// M9. La mère biologique de %rostertitle% vit-elle habituellement dans ce ménage ou était-elle en visite ici la nuit dernière ?

count if missing(M9) & M8==1 // les individus devant repondre à la question on bien repondu 

count if !missing(M9) & (M8==2 | M8==9998)  // les individus ayant repondu à la question y avait droit

ta M8 M9 // pas d'incoherence entre le fait que la mère soit vivante et qu'elle vive dans le menage


// M10.Qui est la mère biologique de %rostertitle% ?

count if missing(M10) & M9 == 1 & membre_id_v1=="##N/A##" // 4 personnes pour qui la question n'a pas été repondu (1er passage) Ceci n'est pas imputable  

replace commentaire="personnes pour qui la question M10 n'a pas été repondu" if missing(M10) & M9 == 1 & membre_id_v1=="##N/A##"

**Exportation des individus potentiellement concernés

quietly count if missing(M10) & M9 == 1 & membre_id_v1=="##N/A##"
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M10 M9 membre_id_v1 V1MODINTR rgmen using "$folderpath/document/comp_menage_mere_qui" if missing(M10) & M9 == 1 & membre_id_v1=="##N/A##", firstrow(varl) replace
}
**

count if !missing(M10) & M9 == 2 // Tous les individu ayant repondy y avait droit

// M11.Est-ce que le père biologique de %rostertitle% est encore en vie ?

count if missing(M11) & Statut_Res==1 & membre_id_v1== "##N/A##" & AgeAnnee < 18 & ((inlist(M4,3,4,7,8)| inlist(V1M4,3,4,7,8))) // tous ceux qui devaient repondre ont repondu à la question n'a pas été repondu

/*Exportation des individus potentiellement concernés

export excel interview__key HH13 M8 membre_id_v1 V1MODINTR using "$folderpath/document/comp_menage_mere_en_vie" if missing(M8) & Statut_Res==1 & membre_id_v1== "##N/A##" & AgeAnnee < 18 & ((inlist(M4,3,4,7,8)| inlist(V1M4,3,4,7,8))), firstrow(varl) replace
*/


count if !missing(M11) & Statut_Res==0 

count if !missing(M11) & membre_id_v1 != "##N/A##" 

count if !missing(M11) & AgeAnnee > 18  

count if !missing(M11) & AgeAnnee < 18 & !inlist(M4,3,4,7,8) & !inlist(V1M4,3,4,7,8) // tous les individus ayant répondu à la question y avait droit


// M12. Le père biologique de %rostertitle% vit-il habituellement dans ce ménage ou était en visite ici la nuit dernière?

count if missing(M12) & M11==1 & membre_id_v1 == "##N/A##" // 1 individu devant repondre ne l'ont pas fait. 

count if !missing(M12) & (M11==2 | M11==9998)  // les individus ayant repondu à la question y avait droit. Ne peut être imputés

ta M11 M12 // pas d'incoherence entre le fait que 

// M13.Qui est le père biologique de %rostertitle% ?

count if missing(M13) & M12 == 1 & membre_id_v1 == "##N/A##" // 1 personnes pour qui la question n'a pas été repondu. Ne peut être imputés

replace commentaire ="personnes pour qui la question n'a pas été repondu M13" if missing(M13) & M12 == 1 & membre_id_v1 == "##N/A##"
**Exportation des individus potentiellement concernés

quietly count if missing(M13) & M12 == 1 & membre_id_v1 == "##N/A##"
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M12 M13 membre_id_v1 V1MODINTR commentaire rgmen using "$folderpath/document/comp_menage_pere_qui" if missing(M13) & M12 == 1 & membre_id_v1 == "##N/A##", firstrow(varl) replace
}
**

// M14.Qui a la charge de %rostertitle% dans le ménage ?

count if missing(M14) & Statut_Res==1 & membre_id_v1== "##N/A##" & AgeAnnee < 18 & ((inlist(M4,3,4,7,8)| inlist(V1M4,3,4,7,8))) // 1 individus pour qui la question n'a pas été répondu.  Ne peut être imputés

replace commentaire="individus pour qui la question M14  n'a pas été répondu" if missing(M14) & Statut_Res==1 & membre_id_v1== "##N/A##" & AgeAnnee < 18 & ((inlist(M4,3,4,7,8)| inlist(V1M4,3,4,7,8)))

**Exportation des individus potentiellement concernés

quietly count if missing(M14) & Statut_Res==1 & membre_id_v1== "##N/A##" & AgeAnnee < 18 & ((inlist(M4,3,4,7,8)| inlist(V1M4,3,4,7,8)))
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M14 membre_id_v1 V1MODINTR commentaire rgmen using "$folderpath/document/comp_menage_charge_qui" if missing(M14) & Statut_Res==1 & membre_id_v1== "##N/A##" & AgeAnnee < 18 & ((inlist(M4,3,4,7,8)| inlist(V1M4,3,4,7,8))), firstrow(varl) replace
}
**

// M15. %rostertitle% est-il né en Côte d'Ivoire ?

count if missing(M15) & Statut_Res==1 & membre_id_v1=="##N/A##" // 11 personnes pour qui la question n'a pas été répondu.  Ne peut être imputés

count if !missing(M15) & membre_id_v1 != "##N/A##" // tous ceux qui ont repondu avaient le droit

// M16. Quelle est la sous-préfecture ou la commune du lieu de naissance de %rostertitle% ?

count if missing(M16) & M15==1 & membre_id_v1 == "##N/A##" // 2 individu pour qui la question n'a pas été répondu. Ne peux être imputés 

replace commentaire="individu pour qui la question M16 n'a pas été répondu " if missing(M16) & M15==1 & membre_id_v1 == "##N/A##"

quietly count if missing(M16) & M15==1 & membre_id_v1 == "##N/A##"
if r(N)>0 {
export excel interview__key HH2 HH12  HH13 M14 membre_id_v1 V1MODINTR commentaire rgmen using "$folderpath/document/sous_prefecture_maissan" if missing(M16) & M15==1 & membre_id_v1 == "##N/A##" , firstrow(varl) replace
}



count if !missing(M16) & M15 ==2 // tous ceux qui ont repondu avaient le droit

// M18. Précisez le pays de naissance de %rostertitle%

count if missing(M18) & M15==2 // Tous ceux qui devaient repondre on répondu


count if !missing(M18) & M15==1 // tous ceux qui ont repondu avaient le droit

ta M18,miss // les pays mentionné sont vraisembable. Ce sont pour la plupart des pays ayant une forte diaspora en CIV 

// M19. Quelle est la nationalité de %rostertitle% ??

count if missing(M19) & Statut_Res==1 & membre_id_v1=="##N/A##" // 1 individu pour qui la question n'a pas de réponse. Ne peut être imputés

replace commentaire="individu pour qui la question M19 n'a pas de réponse " if missing(M19) & Statut_Res==1 & membre_id_v1=="##N/A##"

quietly count if missing(M19) & Statut_Res==1 & membre_id_v1=="##N/A##"
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M14 membre_id_v1 V1MODINTR commentaire rgmen using "$folderpath/document/nationalite" if missing(M19) & Statut_Res==1 & membre_id_v1=="##N/A##" , firstrow(varl) replace
}

count if !missing(M19) &  membre_id_v1 != "##N/A##" // tous ceux qui ont repondu avaient le droit

// M20. Indiquez le pays dont %rostertitle% a la nationalité .

count if missing(M20) & M19 == 2 // tous les individus devant repondre ont répondu


count if !missing(M20) &  M19 == 1 // tous ceux qui ont repondu avaient le droit

ta M20,miss // les pays mentionné sont vraisembable. Ce sont pour la plupart des pays ayant une forte diaspora en CIV 

// M21. Quelle est l'ethnie de %rostertitle% ?

count if missing(M21) & M19== 1 & membre_id_v1 == "##N/A##" // 9 individu pour qui la question n'a pas été répondu. Ne peux être imputés

replace commentaire="individu pour qui la question M21 (ethnie) n'a pas de réponse " if missing(M21) & M19== 1


**Exportation des individus potentiellement concernés

quietly count if missing(M21) & M19==1
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M19 M21 membre_id_v1 V1MODINTR commentaire rgmen  using "$folderpath/document/comp_menage_charge_qui" if missing(M21) & M19==1 , firstrow(varl) replace
}
**

count if !missing(M21) & M19== 2 // tous les individus devant répondre ont répondu


// M22. Quelle est la réligion de %rostertitle% ?

count if missing(M22) & Statut_Res==1 & membre_id_v1=="##N/A##" // 1 individus pour qui la question n'a pas de réponse

replace commentaire="individu pour qui la question M22 n'a pas de réponse " if missing(M22) & Statut_Res==1 & membre_id_v1=="##N/A##"


**Exportation des individus potentiellement concernés

quietly count if missing(M22) & Statut_Res==1 & membre_id_v1=="##N/A##"
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M19 M21 membre_id_v1 V1MODINTR commentaire rgmen using "$folderpath/document/comp_menage_charge_qui" if missing(M22) & Statut_Res==1 & membre_id_v1=="##N/A##" , firstrow(varl) replace
}




count if !missing(M22) &  membre_id_v1 != "##N/A##" // tous ceux qui ont repondu avaient le droit


// M22_Aut. Veuillez préciser ?

count if missing(M22_Aut) & M22 == 13 // 3  individus devant repondre main n'ont pas répondu


count if !missing(M22_Aut) &  M22 != 13 //RAS

* br M22_Aut M22 if !missing(M22_Aut) &  M22 != 13 

// M23A. Quel est le statut matrimonial de %rostertitle% ?

count if missing(M23A) & AgeAnnee >= 12 & Statut_Res==1 & membre_id_v1=="##N/A##" // 1 individu pour qui la question n'a pas été repondu. NE peux être imputes

replace commentaire="individu pour qui la question M23A(statut matrimonial) n'a pas de réponse " if missing(M23A) & AgeAnnee >= 12 & Statut_Res==1 & membre_id_v1=="##N/A##" 


**Exportation des individus potentiellement concernés

quietly count if missing(M23A) & AgeAnnee >= 12 & Statut_Res==1 & membre_id_v1=="##N/A##"
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M19 M21 membre_id_v1 V1MODINTR rgmen commentaire using "$folderpath/document/stattut_matrimonial"  if missing(M23A) & AgeAnnee >= 12 & Statut_Res==1 & membre_id_v1=="##N/A##"  , firstrow(varl) replace
}


count if !missing(M23A) & (AgeAnnee < 12 | Statut_Res==0 | membre_id_v1 != "##N/A##") // Tous les individus ayant répondu avaient le droit 

count if (AgeAnnee < 16 & M23A > 1 & !missing(M23A)) // 14 individu agés de moins de 15 et ne sont pas celibataire.

replace commentaire=" individu agés de moins de 13 ans et ne sont pas celibataire." if (AgeAnnee < 16 & M23A > 1 & !missing(M23A))


**Exportation des individus potentiellement concernés

quietly count if (AgeAnnee < 16 & M23A > 1 & !missing(M23A))
if r(N)>0 {
export excel interview__key HH13 M19 M21 membre_id_v1 V1MODINTR commentaire using "$folderpath/document/stattut_matrimonial_pour_jeune" if (AgeAnnee < 16 & M23A > 1 & !missing(M23A))  , firstrow(varl) replace
}

*Etape imputation
*replace M23A=1 if (AgeAnnee < 16 & M23A > 1 & !missing(M23A))



// M23B. Quel est le type de mariage de %rostertitle% ?



foreach var in M23B__1 M23B__2 M23B__3 M23B__9998 {
count if missing(`var') & inlist(M23A,3,4)
} // tous les individus ont répondus


* 12 les personnes Mariés (Polygame) qui sont mariés légalement : Incoherence
count if M23A == 4 & M23B__1 == 1 // Les 5 personnes 


// M24A. %rostertitle% a-t-il/elle une assurance maladie ?

count if missing(M24A) & Statut_Res==1 & membre_id_v1=="##N/A##" // 1 individus pour qui la question n'a pas de réponse

* br M5 AgeAnnee M19 M23B__1 M23B__2 M23B__3 M23B__9998 M24A if missing(M24A) & Statut_Res==1 & membre_id_v1=="##N/A##" // il s'agirait du meme individu que pour les variables précédente. Nous pensons judicieux de ne pas le supprimer vu que l'age et le sexe sont non manquant

count if !missing(M24A) &  membre_id_v1 != "##N/A##" // tous ceux qui ont repondu avaient le droit

// M24B. Si oui, qui a souscrit à l'assurance ?

count if missing(M24B) & M24A==1 &  membre_id_v1 == "##N/A##" // Tous les individus devant répondre ont répondu

count if !missing(M24B) & M24A==2  // Tous les individus devant répondre ont répondu

count if M24B==1 & AgeAnnee <14 // 456 enfants de moins de 14 ont une assurance personnelle. Nous estimons que cela est une erreur. IL SE POURRAIT QUE LES AGENTS N'AIT PAS BIEN COMPRIS LE SENS DE LA QUESTION A CE NIVEAU 

replace commentaire="enfants de moins de 13 ont une assurance personnelle " if M24B==1 & AgeAnnee <14 


**Exportation des individus potentiellement concernés

quietly count if M24B==1 & AgeAnnee <14
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M19 M21 membre_id_v1 V1MODINTR commentaire rgmen using "$folderpath/document/assurance_maladie"  if M24B==1 & AgeAnnee <14  , firstrow(varl) replace
}

*Etape de correction 
replace M24B=3 if M24B==1 & AgeAnnee <14


count if M24B== 2  & M23A == 1 // 5 personnes declarent avoir l'assurance des conjoints alors qu'elles sont déclaré célibataire.

replace commentaire="personnes declarent avoir l'assurance des conjoints alors qu'elles sont déclaré célibataire. " if M24B== 2  & M23A == 1

replace M24B=1 if M24B== 2  & M23A == 1 // 1 personnes declarent avoir l'assurance des conjoints alors qu'elles sont déclaré célibataire.


**Exportation des individus potentiellement concernés

*export excel interview__key HH13 M19 M21 membre_id_v1 V1MODINTR commentaire using "$folderpath/document/assurance_maladie2"  if M24B== 2  & M23A == 1  , firstrow(varl) replace

*Etape correction
*replace M24B=1 if M24B== 2  & M23A == 1 



// M24C. Si oui, Quelles sont les couvertures dont %rostertitle% bénéficie ?

foreach var in M24C__1 M24C__2 M24C__3 M24C__4 M24C__7 M24C__8 {
count if missing(`var') & inlist(M24A,1)
} // RAS

foreach var in M24C__1 M24C__2 M24C__3 M24C__4 M24C__7 M24C__8 {
count if !missing(`var') & !inlist(M24A,1)
} //RAS. 

count if M24C__1 == 1 & (M24B==2 | M24B == 3 ) // 1512 personnes ayant répondu possédér la CMU et que cette CMU était l'assurance des parents ou l'assurance du conjoint. Ce qui est une grosse incoherence



*br M24C__1 M24B if M24C__1 == 1 & (M24B==2 | M24B == 3 )

replace commentaire="personnes ayant répondu possédér la CMU et que cette CMU était l'assurance des parents ou l'assurance du conjoint." if M24C__1 == 1 & (M24B==2 | M24B == 3 )
**Exportation des individus potentiellement concernés

quietly count if M24C__1 == 1 & (M24B==2 | M24B == 3 )
if r(N)>0 {
export excel interview__key HH2 HH12 HH13 M24C__1 M24B membre_id_v1 V1MODINTR commentaire rgmen using "$folderpath/document/comp_menage_assurance_CMU" if M24C__1 == 1 & (M24B==2 | M24B == 3 ) , firstrow(varl) replace
}
**

***etape de correction 

replace M24B = 3 if M24C__1 == 1 & M24C__2==0 & M24C__3==0 & M24C__4==0 & M24C__7==0  & AgeAnnee<=16 // nous considerons que toutes les personnes agé de moins de 16 ans ayant une CMU sont sous assurance parent 



// M24B_Aut. Veuillez préciser l'autre Couverture en Assurance maladie ?

count if missing(M24B_Aut) & M24C__7 == 7 // tous les individus devant répondre ont répondus

count if !missing(M24B_Aut) & M24C__7 != 1 // les individus ayant répondu avait le droit de répondre. 

ta M24B_Aut, miss // certains agent on renseigné "Assurance Conjoint/parent" au lieu de mentionné l'assurance en question

**Exportation des individus potentiellement concernés

*export excel interview__key HH13 M24B_Aut M24C__7 membre_id_v1 V1MODINTR using "$folderpath/document/comp_menage_assurance_autre" if M24B_Aut !="" , firstrow(varl) replace
**

cap drop HH2 HH3 HH12 HH13 HH4 HH6 HH8B V1interviewkey V1MODINTR M0__0 rgmen membre_id_v1_IND M4Confirm 

cap drop dup commentaire cm agecm Age_Cm_men ecart_age ecart_age1 HH14a HH14a_Aut

save  "$standard_menage\QM_S1_composition_menage.dta", replace












