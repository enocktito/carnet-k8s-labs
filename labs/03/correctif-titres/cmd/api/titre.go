package main

import (
	"strings"
	"unicode"
)

// nettoyerTitre retire d'un titre les caractères invisibles (retour à la
// ligne, tabulation…) qui cassaient l'affichage des listes de notes.
// Le titre est lu caractère par caractère (rune) et non octet par octet :
// une lettre accentuée occupe plusieurs octets en UTF-8.
func nettoyerTitre(t string) string {
	return strings.Map(func(r rune) rune {
		if unicode.IsControl(r) {
			return -1
		}
		return r
	}, t)
}
