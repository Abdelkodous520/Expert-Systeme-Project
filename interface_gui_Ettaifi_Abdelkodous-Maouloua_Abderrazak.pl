/*
  interface_gui.pl : interface graphique XPCE.

  L'utilisateur indique la culture, le mode, le stade, puis coche les
  symptômes et les conditions qu'il a effectivement observés. Les éléments
  non cochés restent inconnus et ne sont pas traités comme des signes absents.
*/
:- encoding(utf8).
:- use_module(library(pce)).
:- use_module(library(lists)).

:- dynamic gui_control/2.
:- dynamic gui_result_frame/1.

demarrer_gui :-
    retractall(gui_control(_,_)),
    nouvelle_fenetre_diagnostic.

nouvelle_fenetre_diagnostic :-
    new(Frame, frame('Système expert - Diagnostic des cultures')),
    new(Dialog, dialog),
    send(Dialog, gap, size(8, 6)),
    send(Dialog, append,
         label(titre, 'Diagnostic des maladies de la tomate et de la pomme de terre')),
    send(Dialog, append,
         label(aide, 'Choisissez la culture et cochez uniquement les signes observés. Les cases vides restent inconnues.')),
    ajouter_choix(Dialog, culture, 'Culture :',
                  [tomate-'Tomate', pomme_de_terre-'Pomme de terre']),
    ajouter_choix(Dialog, mode, 'Mode de production :',
                  [biologique-'Biologique', conventionnel-'Conventionnel']),
    ajouter_choix(Dialog, stade, 'Stade de la culture :',
                  [plantule-'Plantule / repiquage', croissance-'Croissance',
                   floraison-'Floraison', fructification-'Fructification',
                   tuberisation-'Tubérisation', maturation-'Maturation']),
    new(ClearButton,
        button(effacer, message(@prolog, gui_effacer))),
    send(ClearButton, label, 'Effacer les sélections'),
    send(Dialog, append, ClearButton),
    send(Dialog, append,
         label(symptomes_titre, 'Symptômes observés (cases à cocher)')),
    organes_cultures(Organes),
    forall(member(Organe, Organes), ajouter_menu_symptomes(Dialog, Organe)),
    send(Dialog, append,
         label(contexte_titre, 'Conditions récentes (facultatif)')),
    ajouter_menu_conditions(Dialog),
    send(Dialog, append,
         label(note, 'Les résultats sont des pistes de diagnostic, pas une confirmation de laboratoire.')),
    new(SubmitButton,
        button(submettre, message(@prolog, gui_diagnostiquer))),
    send(SubmitButton, label, 'Soumettre le diagnostic'),
    send(Dialog, append, SubmitButton),
    % Fixer la zone visible après avoir ajouté tous les contrôles : sinon
    % XPCE agrandit le dialogue à la hauteur de son contenu et masque la barre.
    send(Dialog, scrollbars, vertical),
    send(Dialog, size, size(760, 650)),
    send(Frame, append, Dialog),
    enregistrer_controle(cadre_principal, Frame),
    send(Frame, open),
    send(Dialog, size, size(760, 650)),
    send(Dialog, update_scroll_bar_values).

ajouter_choix(Dialog, Cle, Texte, Options) :-
    new(Menu, menu(Cle, cycle)),
    send(Menu, label, Texte),
    forall(member(Valeur-Libelle, Options),
           send(Menu, append, new(menu_item(Valeur, @default, Libelle)))),
    ( Options = [Premier|_] -> Premier = Valeur-_ , send(Menu, selection, Valeur) ; true ),
    send(Dialog, append, Menu),
    enregistrer_controle(Cle, Menu).

organes_cultures(Organes) :-
    setof(O, M^S^symptom(M,O,S), Organes).

ajouter_menu_symptomes(Dialog, Organe) :-
    organe_libelle(Organe, Libelle),
    format(atom(Titre), '~w :', [Libelle]),
    format(atom(NomMenu), 'symptomes_~w', [Organe]),
    new(Menu, menu(NomMenu, toggle)),
    send(Menu, layout, vertical),
    send(Menu, columns, 1),
    setof(S, M^symptom(M,Organe,S), Symptomes),
    forall(member(S, Symptomes), ajouter_symptome(Menu, S)),
    send(Dialog, append, label(NomMenu, Titre)),
    send(Dialog, append, Menu),
    enregistrer_controle(symptomes, Menu).

ajouter_symptome(Menu, Symptome) :-
    libelle_compact(Symptome, Libelle),
    send(Menu, append, new(menu_item(Symptome, @default, Libelle))).

ajouter_menu_conditions(Dialog) :-
    new(Menu, menu(conditions, toggle)),
    send(Menu, layout, vertical),
    send(Menu, columns, 1),
    setof(C, M^favorable(M,C), Conditions),
    forall(member(C, Conditions), ajouter_condition(Menu, C)),
    send(Dialog, append, Menu),
    enregistrer_controle(conditions, Menu).

ajouter_condition(Menu, Condition) :-
    libelle_compact(Condition, Libelle),
    send(Menu, append, new(menu_item(Condition, @default, Libelle))).

libelle_compact(Code, Libelle) :-
    (   description(Code, Texte)
    ;   question(Code, Texte)
    ),
    atom_length(Texte, Longueur),
    Longueur =< 65, !,
    Libelle = Texte.
libelle_compact(Code, Libelle) :- texte_code(Code, Libelle).

enregistrer_controle(Cle, Objet) :- assertz(gui_control(Cle, Objet)).

gui_effacer :-
    forall(gui_control(symptomes, Menu), send(Menu, clear_selection)),
    ( gui_control(conditions, Conditions) -> send(Conditions, clear_selection) ; true ).

gui_diagnostiquer :-
    gui_control(culture, MenuCulture), get(MenuCulture, selection, Culture),
    gui_control(mode, MenuMode), get(MenuMode, selection, Mode),
    gui_control(stade, MenuStade), get(MenuStade, selection, Stade),
    reinitialiser,
    assertz(contexte(culture, Culture)),
    assertz(contexte(mode, Mode)),
    assertz(contexte(stade, Stade)),
    symptomes_coches(Symptomes),
    forall(member(S, Symptomes), assertz(reponse(S, oui))),
    gui_control(conditions, MenuConditions),
    conditions_cochees(Conditions),
    forall(member(C, Conditions), assertz(reponse(C, oui))),
    classement(Culture, Classement),
    with_output_to(string(Texte), afficher(Culture, Classement)),
    afficher_resultat(Texte).

symptome_coche(Menu, Symptome) :-
    symptom(_, _, Symptome),
    get(Menu, member, Symptome, Item),
    get(Item, selected, @on).

condition_coche(Menu, Condition) :-
    favorable(_, Condition),
    get(Menu, member, Condition, Item),
    get(Item, selected, @on).

symptomes_coches(Symptomes) :-
    findall(S, (gui_control(symptomes, Menu), symptome_coche(Menu, S)), S0),
    sort(S0, Symptomes).

conditions_cochees(Conditions) :-
    gui_control(conditions, Menu),
    findall(C, condition_coche(Menu, C), C0),
    sort(C0, Conditions).

afficher_resultat(Texte) :-
    ( retract(gui_result_frame(Ancien)) -> send(Ancien, destroy) ; true ),
    new(Frame, frame('Résultat du diagnostic')),
    new(View, view),
    send(View, size, size(92, 30)),
    send(View, editable, @off),
    send(View, append, Texte),
    send(Frame, append, View),
    assertz(gui_result_frame(Frame)),
    send(Frame, open).
