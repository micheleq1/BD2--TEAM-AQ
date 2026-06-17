# SmartParkingBologna
Progetto Basi Dati II - TEAM-AQ
Smart Parking Bologna
1. Introduzione:
Il progetto Smart Parking Bologna nasce con l’obiettivo di sviluppare un’applicazione mobile in grado di monitorare e gestire la disponibilità dei parcheggi del Comune di Bologna.
L’applicazione consente agli utenti di consultare i parcheggi disponibili, visualizzare le informazioni principali relative a ciascuna struttura e controllare lo stato aggiornato dei posti liberi e occupati.
Il sistema è stato progettato secondo un approccio basato su database NoSQL, utilizzando MongoDB per la gestione dei dati, e integra un backend sviluppato con FastAPI per l’esposizione delle API necessarie al funzionamento dell’applicazione.
È stata inoltre sviluppata un’interfaccia grafica tramite Flutter, che permette agli utenti di interagire con il sistema in modo semplice e intuitivo.
Il progetto permette di gestire parcheggi, utenti, rilevazioni aggiornate sulla disponibilità dei posti, autenticazione, profilo utente, preferiti, recensioni dei parcheggi e funzionalità amministrative.
________________________________________
2. Obiettivi del progetto: 
L’obiettivo principale del progetto è realizzare un sistema per il monitoraggio della disponibilità dei parcheggi del Comune di Bologna.
In particolare, il sistema consente di:
•	consultare l’elenco dei parcheggi disponibili;
•	visualizzare il numero di posti liberi e occupati per ciascun parcheggio;
•	ottenere aggiornamenti automatici sulla disponibilità dei parcheggi;
•	effettuare ricerche per città o parcheggio specifico;
•	salvare parcheggi tra i preferiti;
•	modificare i dati personali dell’utente;
•	inserire recensioni per un parcheggio
•	fornire agli amministratori strumenti per gestire parcheggi, utenti e rilevazioni.
Il progetto risponde inoltre agli obiettivi richiesti dal corso, in quanto prevede:
•	utilizzo di un database NoSQL;
•	gestione di dati dinamici e aggiornabili;
•	implementazione di operazioni CRUD;
•	organizzazione dei dati in più collection;
•	progettazione coerente con il modello BASE;
•	possibilità di effettuare operazioni simili a JOIN tramite aggregazioni o interrogazioni combinate tra collection;
•	sviluppo di un’interfaccia applicativa per l’interazione con il sistema.
________________________________________
3. Tecnologie utilizzate:
Per la realizzazione del progetto sono state utilizzate le seguenti tecnologie:
MongoDB
MongoDB è stato utilizzato come database NoSQL documentale.
La scelta di MongoDB è coerente con la natura del progetto, poiché i dati relativi ai parcheggi e alle rilevazioni possono essere aggiornati frequentemente e presentano una struttura flessibile.
FastAPI
Il backend è stato sviluppato utilizzando FastAPI, un framework Python moderno per la creazione di API REST.
FastAPI gestisce le richieste provenienti dall’app Flutter e comunica con MongoDB tramite il driver asincrono motor.
Il backend espone endpoint per:
•	gestione dei parcheggi;
•	gestione degli utenti;
•	login e registrazione;
•	gestione del profilo;
•	gestione dei preferiti;
•	gestione delle rilevazioni;
•	consultazione della disponibilità aggiornata.
Motor e PyMongo
Per la comunicazione con MongoDB è stato utilizzato Motor, driver asincrono basato su PyMongo.
Questo consente al backend FastAPI di eseguire operazioni sul database in modo efficiente e non bloccante.
Flutter
Il frontend dell’applicazione è stato sviluppato con Flutter, framework multipiattaforma per la creazione di applicazioni mobile.
HTTP
La comunicazione tra frontend Flutter e backend FastAPI avviene tramite richieste HTTP, utilizzando il pacchetto http di Flutter.
________________________________________
4. Architettura generale del sistema:
Il sistema è strutturato secondo un’architettura client-server.
L’applicazione Flutter rappresenta il client, mentre il backend FastAPI rappresenta il server applicativo.
Il backend comunica con MongoDB, che costituisce il livello di persistenza dei dati.
La struttura generale può essere rappresentata nel seguente modo:
Utente
  ↓
App Flutter
  ↓ richieste HTTP
Backend FastAPI
  ↓
Database MongoDB
Il frontend invia richieste al backend per ottenere, creare, modificare o eliminare dati.
Il backend riceve le richieste, esegue eventuali controlli di validazione, comunica con MongoDB e restituisce una risposta al frontend.
________________________________________
5. Come installare ed utilizzare:
Per utilizzare il progetto è necessario avviare prima il database MongoDB, poi il backend FastAPI e infine l’applicazione Flutter.
CREAZIONE DEL DATABASE SU MONGODB
Eseguire il file setup.py per la creazione del db e delle collection parcheggi, rilevazioni e utenti.
Successivamente eseguire il file setup.py per popolare la collection Parcheggi.
Il database sarà disponibile per il server all'indirizzo: mongodb://localhost:27017/
AVVIARE IL SERVER
Entrare nella cartella del backend:
cd backend
Creare un ambiente virtuale, se non già presente:
python -m venv venv
Attivare l’ambiente virtuale su Windows:
venv\Scripts\activate
Installare le dipendenze:
python -m pip install -r requirements.txt
Avviare il server FastAPI:
python -m uvicorn API_Request:app --reload
Se il server parte correttamente, sarà disponibile all’indirizzo:
http://127.0.0.1:8000
AVVIARE L'APP FLUTTER
Entrare nella cartella del frontend Flutter:
cd frontend
Installare le dipendenze Flutter:
flutter pub get
Avviare l’applicazione:
flutter run
Se l’app viene eseguita su emulatore Android, le richieste al backend devono usare:
http://10.0.2.2:8000
Questo indirizzo permette all’emulatore Android di raggiungere il server FastAPI in esecuzione sul computer locale.
