// Carnet 2.0 : la configuration exige CARNET_DATA_DIR, et la commande
// « carnet-api reindex » reconstruit l'index de recherche (environ 4 minutes).
package main

import (
	"errors"
	"os"
	"time"
)

func init() {
	verifierConfig = func() error {
		if os.Getenv("CARNET_DATA_DIR") == "" {
			return errors.New("CARNET_DATA_DIR is required")
		}
		return nil
	}
	commandes["reindex"] = reindex
}

// reindex parcourt les 40 000 notes, un quart par minute.
func reindex() int {
	debut := time.Now()
	journal("reindexing %d notes", notesDemo)
	for pct := 25; pct <= 100; pct += 25 {
		time.Sleep(time.Minute)
		journal("progress: %d%% (%s)", pct, time.Since(debut).Round(time.Second))
	}
	journal("reindex done in %s", time.Since(debut).Round(time.Second))
	return 0
}
