# Wotta per Apple Watch

Prototipo autonomo per watchOS 10 o successivo. Due serie da 30 secondi con
15 secondi di recupero. Avanti conclude la fase corrente. Pausa e ripresa
seguono gli eventi della sessione HealthKit. Il prototipo richiede il permesso
di scrivere allenamenti ma non salva un allenamento in Salute, non legge
metriche e non ripristina lo stato dopo la terminazione del processo.

## Test del motore

Dalla cartella prototype con Zig 0.17.1 e un compilatore C eseguire

```sh
zig test core/engine.zig
./prepare.sh
cc -Icore/include generated/engine.c core/check.c -o generated/check
./generated/check
```

Su macOS installare anche XcodeGen prima di eseguire prepare.sh.
Lo script genera C e copia zig.h dalla distribuzione Zig. Xcode compila
il C selezionato da `core/watch.c` per ogni architettura watchOS. Il file
`generated/engine.c` serve al test locale. Mantenere sincronizzati il tipo extern
in engine.zig e wotta.h. Rigenerare dopo ogni modifica Zig o del progetto.
La durata zero abilita il conteggio manuale nel motore. La UI di prova usa
solo intervalli a tempo.

## Prova Apple

Su Mac con Xcode e SDK watchOS eseguire ./prepare.sh, aprire Wotta.xcodeproj,
selezionare WottaWatch, impostare Team e un bundle ID disponibile per la firma.
Verificare HealthKit e Background Modes → Workout processing. Compilare prima
per simulatore, poi per Apple Watch fisico. La generazione del progetto,
la compilazione Swift, la firma e le prove hardware richiedono macOS.

1. Autorizzare gli allenamenti e avviare. Controllare i cambi a 30, 45 e 75
   secondi con un cronometro esterno. Verificare i segnali aptici.
2. Ripetere senza telefono con il polso abbassato. Annotare separatamente
   eventuali ritardi delle vibrazioni e il tempo mostrato al risveglio.
3. Mettere in pausa per 10 secondi. Il totale deve diventare 85 secondi.
4. Provare Avanti, Termina, riavvio e permessi negati. Verificare che non
   restino sessioni attive dopo la fine.

## Verifica automatica su Mac

Con Xcode completo, piattaforma watchOS e XcodeGen, dalla cartella prototype
dello ZIP eseguire `sh verify-mac.sh --bundled`. Usa il C già generato da Zig
0.17.1 per Mac Apple Silicon e non richiede Zig installato. Dal repository o dopo modifiche al motore
usare `sh verify-mac.sh` con Zig 0.17.1. Lo script rigenera il progetto Xcode
(sovrascrive le impostazioni manuali di firma), verifica il collegamento C
e compila per simulatore e dispositivo senza firma. Non installa l'app.
