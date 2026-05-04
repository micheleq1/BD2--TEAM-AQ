from pymongo import MongoClient

# connessione
client = MongoClient("mongodb://localhost:27017/")
db = client["SmartParkingDB"]

#db.create_collection("utenti")
#db.utenti.create_index("email", unique=True)

#db.create_collection("parcheggi")
db.parcheggi.create_index("nome", unique=True)

#db.create_collection("rilevazioni")
db.rilevazioni.create_index([("id_parcheggio", 1), ("timestamp", 1)], unique=True)