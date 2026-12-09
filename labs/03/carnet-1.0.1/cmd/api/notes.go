package main

import "sync"

type note struct {
	ID    int    `json:"id"`
	Title string `json:"title"`
	Body  string `json:"body"`
}

// carnet garde les notes en mémoire.
type carnet struct {
	mu    sync.Mutex
	notes []note
}

// Le jeu de démonstration : 40 000 notes, tirées de ces modèles à tour de rôle.
const notesDemo = 40000

var modeles = []struct{ title, body string }{
	{"Appeler le garage", "rendez-vous pour la révision"},
	{"Réunion lundi", "ordre du jour à préparer"},
	{"Livre à lire", "demander le titre à Mariam"},
	{"Anniversaire", "acheter un cadeau pour Koffi"},
	{"Banque", "envoyer le justificatif de domicile"},
	{"Recette", "riz, poisson, piment, oignons"},
	{"Sport", "course de 5 km samedi matin"},
	{"Plombier", "fuite sous l'évier de la cuisine"},
	{"Factures", "électricité et internet avant le 10"},
	{"Voyage", "réserver le bus pour Cotonou"},
	{"Pharmacie", "renouveler l'ordonnance"},
	{"Courses", "pain, café, tomates"},
	{"Formation", "réviser les sondes Kubernetes"},
	{"Jardin", "arroser les tomates le soir"},
	{"Mot de passe", "changer celui de la messagerie"},
	{"Cadeau", "idée : un carnet en cuir"},
	{"École", "réunion des parents jeudi"},
	{"Voiture", "pneus à vérifier"},
	{"Projet", "relire la proposition avant vendredi"},
	{"Musique", "écouter le nouvel album"},
	{"Santé", "rendez-vous chez le dentiste"},
	{"Déménagement", "cartons pour la cuisine"},
	{"Travail", "préparer la démo de mercredi"},
	{"Famille", "appeler maman dimanche"},
	{"Lecture", "finir le chapitre sur les pods"},
	{"Impôts", "déclaration avant la fin du mois"},
	{"Cuisine", "tester le gâteau à la banane"},
	{"Bricolage", "fixer l'étagère du salon"},
	{"Assurance", "comparer trois devis"},
	{"Vacances", "choisir les dates d'août"},
	{"Idées", "idées pour le week-end"},
	{"Réparation", "téléphone, écran fissuré"},
	{"Club", "cotisation annuelle à payer"},
	{"Restaurant", "réserver pour samedi soir"},
	{"Ordinateur", "sauvegarde des photos"},
	{"Cinéma", "séance de 20 h vendredi"},
	{"Marché", "ignames et gombo"},
}

func (c *carnet) chargerDemo() {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.notes = make([]note, 0, notesDemo)
	for i := 0; i < notesDemo; i++ {
		m := modeles[i%len(modeles)]
		c.notes = append(c.notes, note{ID: i + 1, Title: nettoyerTitre(m.title), Body: m.body})
	}
}

func (c *carnet) ajouter(title, body string) note {
	c.mu.Lock()
	defer c.mu.Unlock()
	n := note{ID: len(c.notes) + 1, Title: nettoyerTitre(title), Body: body}
	c.notes = append(c.notes, n)
	return n
}

func (c *carnet) lire(id int) (note, bool) {
	c.mu.Lock()
	defer c.mu.Unlock()
	if id < 1 || id > len(c.notes) {
		return note{}, false
	}
	return c.notes[id-1], true
}

func (c *carnet) page(num, taille int) []note {
	c.mu.Lock()
	defer c.mu.Unlock()
	debut := (num - 1) * taille
	if debut >= len(c.notes) {
		return []note{}
	}
	fin := min(debut+taille, len(c.notes))
	return append([]note(nil), c.notes[debut:fin]...)
}

func (c *carnet) total() int {
	c.mu.Lock()
	defer c.mu.Unlock()
	return len(c.notes)
}
