/*
  Point d'entree de l'interface graphique XPCE.
  Lancer avec : swipl main_gui.pl
*/
:- encoding(utf8).

:- [knowledge_base].
:- [regles_cf].
:- [questions].
:- [traitements].
:- [moteur].
:- [interface].
:- [interface_gui].

:- initialization(demarrer_gui).
