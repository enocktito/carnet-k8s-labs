package main

// nettoyerTitre retire d'un titre les caractères invisibles (retour à la
// ligne, tabulation…) qui cassaient l'affichage des listes de notes.
func nettoyerTitre(t string) string {
	for i := 0; i < len(t); i++ {
		if t[i] < 0x20 || t[i] > 0x7e {
			return t[:i]
		}
	}
	return t
}
