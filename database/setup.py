from pymongo import MongoClient

# connessione
client = MongoClient("mongodb://localhost:27017/")
db = client["SmartParkingDB"]

#db.create_collection("utenti")
#db.utenti.create_index("email", unique=True)

db.create_collection("parcheggi")

db.create_collection("rilevazioni")
