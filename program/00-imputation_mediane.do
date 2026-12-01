/*
Imputation par la médiane, en cascade du plus fin au plus large.

  imputer_mediane VAR, cible(condition) [valides(condition) avant(varlist) globale]

  cible    observations à imputer (ex. missing(WKT2) & EN_EMP == 1)
  valides  observations qui servent au calcul de la médiane
           (défaut : !missing(VAR)) ; exclure ici les codes 9998/9999 et
           les valeurs que l'on corrige (zéros, valeurs hors bornes)
  avant    variables placées en tête de chaque strate (ex. EP7, la période
           de paiement, pour que les montants restent comparables)
  globale  dernier repli : médiane de tous les valides (par `avant' s'il est donné)

Strates successives (règle de l'utilisateur, 01/12/2026) :
  1. statut (EP3) x secteur institutionnel (EP11) x métier CITP x branche
  2. statut x secteur institutionnel x branche
  3. statut x secteur institutionnel
Une observation reçoit la médiane de la première strate non vide ; une strate
dont une variable est manquante n'est pas utilisée.
*/

capture program drop imputer_mediane
program define imputer_mediane
    syntax varname, CIBle(string) [VALides(string) AVant(varlist) GLOBale]
    if `"`valides'"' == "" local valides "!missing(`varlist')"

    tempvar med
    foreach strate in "EP3 EP11 code_citp_emp_principal branche1" "EP3 EP11 branche1" "EP3 EP11" {
        local s `avant' `strate'
        local s_virgules : subinstr local s " " ",", all
        quietly egen `med' = median(cond(`valides', `varlist', .)) if !missing(`s_virgules'), by(`s')
        display as text "imputer_mediane `varlist' par (`s') :"
        replace `varlist' = `med' if (`cible') & !missing(`med')
        drop `med'
    }
    if "`globale'" != "" {
        if "`avant'" == "" quietly egen `med' = median(cond(`valides', `varlist', .))
        else {
            local s_virgules : subinstr local avant " " ",", all
            quietly egen `med' = median(cond(`valides', `varlist', .)) if !missing(`s_virgules'), by(`avant')
        }
        display as text "imputer_mediane `varlist' (repli global `avant') :"
        replace `varlist' = `med' if (`cible') & !missing(`med')
        drop `med'
    }
    quietly count if (`cible')
    if r(N) > 0 display as text "imputer_mediane `varlist' : " r(N) " observation(s) restée(s) sans médiane."
end
