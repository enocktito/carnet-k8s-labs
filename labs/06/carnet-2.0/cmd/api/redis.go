// Carnet 2.0 : avec REDIS_ADDR (par exemple redis:6379), les notes sont rangées
// dans Redis. Chaque pod garde en mémoire une copie des notes déjà lues : si
// Redis ne répond plus, les lectures sont servies depuis cette copie
// ("source": "cache") et les écritures répondent 503.
//
// Routes ajoutées ou changées :
//
//	GET /ready/deps   l'API et Redis répondent (pour la supervision)
//
// Commande ajoutée :
//
//	carnet-api export   écrit les 40 000 notes de démonstration en JSON
package main

import (
	"bufio"
	"encoding/json"
	"errors"
	"fmt"
	"net"
	"net/http"
	"os"
	"strconv"
	"strings"
	"sync"
	"time"
)

const (
	cleNotes = "carnet:notes" // hash id -> note JSON
	cleSuite = "carnet:seq"   // dernier id attribué
)

// redis : un client minimal du protocole RESP, une connexion par appel.
type redis struct{ addr string }

type connexion struct {
	c net.Conn
	r *bufio.Reader
}

func (rd redis) ouvrir() (*connexion, error) {
	c, err := net.DialTimeout("tcp", rd.addr, 2*time.Second)
	if err != nil {
		return nil, err
	}
	c.SetDeadline(time.Now().Add(30 * time.Second))
	return &connexion{c: c, r: bufio.NewReader(c)}, nil
}

func (k *connexion) envoyer(args ...string) {
	var b strings.Builder
	fmt.Fprintf(&b, "*%d\r\n", len(args))
	for _, a := range args {
		fmt.Fprintf(&b, "$%d\r\n%s\r\n", len(a), a)
	}
	k.c.Write([]byte(b.String()))
}

// lireReponse rend un string, un int64, nil, ou un []any.
func (k *connexion) lireReponse() (any, error) {
	ligne, err := k.r.ReadString('\n')
	if err != nil {
		return nil, err
	}
	ligne = strings.TrimRight(ligne, "\r\n")
	if ligne == "" {
		return nil, errors.New("redis: empty reply")
	}
	switch ligne[0] {
	case '+':
		return ligne[1:], nil
	case '-':
		return nil, errors.New("redis: " + ligne[1:])
	case ':':
		return strconv.ParseInt(ligne[1:], 10, 64)
	case '$':
		n, _ := strconv.Atoi(ligne[1:])
		if n < 0 {
			return nil, nil
		}
		buf := make([]byte, n+2)
		if _, err := ioReadFull(k.r, buf); err != nil {
			return nil, err
		}
		return string(buf[:n]), nil
	case '*':
		n, _ := strconv.Atoi(ligne[1:])
		if n < 0 {
			return nil, nil
		}
		tab := make([]any, n)
		for i := range tab {
			if tab[i], err = k.lireReponse(); err != nil {
				return nil, err
			}
		}
		return tab, nil
	}
	return nil, errors.New("redis: unexpected reply " + ligne)
}

func ioReadFull(r *bufio.Reader, buf []byte) (int, error) {
	lu := 0
	for lu < len(buf) {
		n, err := r.Read(buf[lu:])
		lu += n
		if err != nil {
			return lu, err
		}
	}
	return lu, nil
}

func (rd redis) faire(args ...string) (any, error) {
	k, err := rd.ouvrir()
	if err != nil {
		return nil, err
	}
	defer k.c.Close()
	k.envoyer(args...)
	return k.lireReponse()
}

// copie : les notes déjà lues dans Redis, gardées par ce pod.
type copie struct {
	mu    sync.Mutex
	notes map[int]note
}

func (cp *copie) garder(n note) {
	cp.mu.Lock()
	cp.notes[n.ID] = n
	cp.mu.Unlock()
}

func (cp *copie) lire(id int) (note, bool) {
	cp.mu.Lock()
	defer cp.mu.Unlock()
	n, ok := cp.notes[id]
	return n, ok
}

func init() {
	commandes["export"] = exporterDemo
	addr := os.Getenv("REDIS_ADDR")
	if addr == "" {
		return
	}
	rd := redis{addr: addr}
	cp := &copie{notes: map[int]note{}}

	avantEcoute = func(c *carnet) {
		rep, err := rd.faire("HGETALL", cleNotes)
		if err != nil {
			journal("redis %s unreachable: %v", addr, err)
			return
		}
		champs, _ := rep.([]any)
		for i := 0; i+1 < len(champs); i += 2 {
			var n note
			if json.Unmarshal([]byte(champs[i+1].(string)), &n) == nil {
				cp.garder(n)
			}
		}
		journal("redis %s: %d notes", addr, len(champs)/2)
	}

	routes = func(table map[string]http.HandlerFunc, c *carnet) {
		indisponible := func(w http.ResponseWriter, err error) {
			journal("redis: %v", err)
			repondre(w, http.StatusServiceUnavailable, map[string]string{"error": "redis unreachable"})
		}
		table["GET /ready/deps"] = func(w http.ResponseWriter, r *http.Request) {
			if _, err := rd.faire("PING"); err != nil {
				repondre(w, http.StatusServiceUnavailable, map[string]string{"api": "ok", "redis": "unreachable"})
				return
			}
			repondre(w, http.StatusOK, map[string]string{"api": "ok", "redis": "ok"})
		}
		table["GET /notes/count"] = func(w http.ResponseWriter, r *http.Request) {
			rep, err := rd.faire("HLEN", cleNotes)
			if err != nil {
				indisponible(w, err)
				return
			}
			repondre(w, http.StatusOK, map[string]int64{"count": rep.(int64)})
		}
		table["GET /notes/{id}"] = func(w http.ResponseWriter, r *http.Request) {
			id, err := strconv.Atoi(r.PathValue("id"))
			if err != nil {
				repondre(w, http.StatusNotFound, map[string]string{"error": "note not found"})
				return
			}
			rep, err := rd.faire("HGET", cleNotes, strconv.Itoa(id))
			if err != nil {
				if n, ok := cp.lire(id); ok {
					repondre(w, http.StatusOK, struct {
						note
						Source string `json:"source"`
					}{n, "cache"})
					return
				}
				indisponible(w, err)
				return
			}
			brut, ok := rep.(string)
			var n note
			if !ok || json.Unmarshal([]byte(brut), &n) != nil {
				repondre(w, http.StatusNotFound, map[string]string{"error": "note not found"})
				return
			}
			cp.garder(n)
			repondre(w, http.StatusOK, n)
		}
		table["POST /notes"] = func(w http.ResponseWriter, r *http.Request) {
			var corps struct {
				Title string `json:"title"`
				Body  string `json:"body"`
			}
			if err := json.NewDecoder(r.Body).Decode(&corps); err != nil || corps.Title == "" {
				repondre(w, http.StatusBadRequest, map[string]string{"error": `expected {"title": "...", "body": "..."}`})
				return
			}
			rep, err := rd.faire("INCR", cleSuite)
			if err != nil {
				indisponible(w, err)
				return
			}
			n := note{ID: int(rep.(int64)), Title: corps.Title, Body: corps.Body}
			brut, _ := json.Marshal(n)
			if _, err := rd.faire("HSET", cleNotes, strconv.Itoa(n.ID), string(brut)); err != nil {
				indisponible(w, err)
				return
			}
			cp.garder(n)
			repondre(w, http.StatusCreated, n)
		}
		importer := table["POST /import"]
		table["POST /import"] = func(w http.ResponseWriter, r *http.Request) {
			// Le contrôle du token reste celui de la route d'origine.
			if t := os.Getenv("API_TOKEN"); t != "" && strings.TrimPrefix(r.Header.Get("Authorization"), "Bearer ") != t {
				importer(w, r)
				return
			}
			var lot []struct {
				Title string `json:"title"`
				Body  string `json:"body"`
			}
			if err := json.NewDecoder(r.Body).Decode(&lot); err != nil {
				repondre(w, http.StatusBadRequest, map[string]string{"error": `expected [{"title": "...", "body": "..."}]`})
				return
			}
			if err := importerDansRedis(rd, cp, lot); err != nil {
				indisponible(w, err)
				return
			}
			journal("import: %d notes", len(lot))
			repondre(w, http.StatusAccepted, map[string]int{"imported": len(lot)})
		}
	}
}

// importerDansRedis réserve un bloc d'ids, puis écrit les notes par lots de 500.
func importerDansRedis(rd redis, cp *copie, lot []struct {
	Title string `json:"title"`
	Body  string `json:"body"`
}) error {
	if len(lot) == 0 {
		return nil
	}
	rep, err := rd.faire("INCRBY", cleSuite, strconv.Itoa(len(lot)))
	if err != nil {
		return err
	}
	premier := int(rep.(int64)) - len(lot) + 1
	k, err := rd.ouvrir()
	if err != nil {
		return err
	}
	defer k.c.Close()
	k.c.SetDeadline(time.Now().Add(2 * time.Minute))
	envois := 0
	for debut := 0; debut < len(lot); debut += 500 {
		args := []string{"HSET", cleNotes}
		for i := debut; i < len(lot) && i < debut+500; i++ {
			n := note{ID: premier + i, Title: lot[i].Title, Body: lot[i].Body}
			brut, _ := json.Marshal(n)
			args = append(args, strconv.Itoa(n.ID), string(brut))
			cp.garder(n)
		}
		k.envoyer(args...)
		envois++
	}
	for ; envois > 0; envois-- {
		if _, err := k.lireReponse(); err != nil {
			return err
		}
	}
	return nil
}

// exporterDemo écrit le jeu de démonstration au format de POST /import.
func exporterDemo() int {
	lot := make([]map[string]string, 0, notesDemo)
	for i := 0; i < notesDemo; i++ {
		m := modeles[i%len(modeles)]
		lot = append(lot, map[string]string{"title": m.title, "body": m.body})
	}
	if err := json.NewEncoder(os.Stdout).Encode(lot); err != nil {
		return 1
	}
	return 0
}
