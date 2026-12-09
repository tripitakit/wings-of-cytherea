# Pannello strumenti laterale — design breve

## Perché
Il cruscotto attuale (320×484, alto a destra) ha troppi quadranti piccoli, difficili da leggere al volo;
il radar sta staccato in basso a destra. L'utente vuole un unico pannello laterale a tutta altezza,
con pochi strumenti grandi, il radar un po' più grande e un quadrante per la velocità verticale.

## Obiettivi
- Un pannello a destra, alto quanto lo schermo, sovrapposto alla scena 3D (sfondo semitrasparente come oggi).
- Schema "B" scelto dall'utente: sei quadranti grandi in 2×3.
- Radar integrato in basso, più grande di oggi.
- Nuovo quadrante della velocità verticale.

## Non obiettivi
- Nessun cambio a fisica, telemetria o logica di gioco.
- La finestra di navigazione (nav_terminal) tiene il suo radar com'è.
- Nessun restringimento della scena 3D: il pilota resta al centro dello schermo.

## Approcci considerati
1. **Contenitore + due pezzi (scelto).** Nuovo `InstrumentPanel` a tutta altezza (sfondo e cornice) che
   contiene il cruscotto rifatto (in alto) e il `RadarMinimap` esistente ingrandito (in basso).
   Il radar e i suoi test restano quasi intatti; i marker 3D evitano un solo rettangolo.
2. Un unico Control che disegna tutto, radar compreso: duplicherebbe o sposterebbe il radar e
   lascerebbe due versioni dello strumento (nav_terminal). Scartato.

## Disposizione (coordinate base 1600×900, stretch canvas_items)
Pannello circa 375×900, ancorato a destra, bordo a destra e in alto/basso con un piccolo margine.
Dall'alto:
1. **Sei quadranti grandi, tre file da due:**
   - assetto (orizzonte artificiale circolare) | quota (quadrante con fasce di quota colorate come la scala attuale, valore in km);
   - velocità all'aria | velocità verticale (nuovo);
   - spinta | temperatura (zone verde/ambra/rossa come oggi).
2. **Due righe di testo:** `WIND m/s · ACID % · AoA °` e `P bar · WINGS % · ENGINE %` (colori di stato come oggi).
3. **Tuta:** quattro barre con numero grande (energia, ossigeno, calore tuta, usura acido) + targa del pallone.
4. **Radar:** circa 230 px di diametro (oggi 180×180 di controllo, raggio 78), con la scritta sotto.

Il vecchio cruscotto in alto a destra e il radar separato in basso a destra spariscono.

## Comportamento degli strumenti
- **Velocità verticale:** scala ±15 m/s (`FlightInstruments.VARIO_RANGE_MS`); zero a ore 9, salita verso
  l'alto in verde, discesa verso il basso in rosso; valore numerico grande con segno.
- **Angolo d'attacco:** solo testo; in stallo (`is_stalled_aoa` oppure |AoA| ≥ `FlightInstruments.STALL_AOA_DEG`, come oggi) valore rosso
  lampeggiante e scritta STALL ben visibile.
- **Acido:** valore colorato come il quadrante di oggi (verde/giallo/rosso).
- Quadranti, barre e colori riusano gli helper puri esistenti (`gauge_ratio`, `wing_status_color`,
  `FlightInstruments`), stile ottone attuale.

## Vincoli
- Godot 4.6, UI costruita in codice, niente asset binari; warning = errori.
- Marker 3D→2D degli habitat: non devono coprire il pannello (un solo rettangolo da evitare).
- Suite Godot e Python verdi; i test che fissano il vecchio layout vanno aggiornati al nuovo.

## Lasciato a chi costruisce
- Misure precise di raggi, righe e margini dentro il pannello (proporzioni della bozza B ×1.25).
- Come ingrandire il radar (parametro di scala o raggio derivato dalla dimensione), purché nav_terminal non cambi.
