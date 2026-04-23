from pymongo import MongoClient
client = MongoClient("mongodb://localhost:27017/")
db = client["SmartParkingDB"]

db.utenti.insert_many([
    {
        "_id": "U1",
        "nome": "Mario",
        "cognome": "Rossi",
        "email": "mariorossi@email.com",
        "password": "hashed",
        "ruolo": "user",
        "preferiti": []
        
    },
    {
        "_id": "U2",
        "nome": "Luca",
        "cognome": "Bianchi",
        "email": "lucabianchi@email.com",
        "password": "hashed",
        "ruolo": "user",
        "preferiti": []
    }
])