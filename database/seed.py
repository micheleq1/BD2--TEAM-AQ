from pymongo import MongoClient
client = MongoClient("mongodb://localhost:27017/")
db = client["SmartParkingDB"]
from bson import ObjectId
#db.utenti.insert_many([
#    {
#        "_id": "U1",
#        "nome": "Mario",
#        "cognome": "Rossi",
#        "email": "mariorossi@email.com",
#        "password": "hashed",
#        "ruolo": "user",
#        "preferiti": []
#        
#    },
#    {
#        "_id": "U2",
#        "nome": "Luca",
#        "cognome": "Bianchi",
#        "email": "lucabianchi@email.com",
#        "password": "hashed",
#        "ruolo": "user",
#        "preferiti": []
#    }
#])

db.parcheggi.insert_many([
    {
        "_id": ObjectId("69fb5785d2f7727567643c90"),
        "nome": "VIII Agosto",
        "posti_totali": 625,
        "coordinate": ["44.500297", "11.345368"],
        "recensioni": []
    },
    {
        "_id": ObjectId("69fb5785d2f7727567643c91"),
        "nome": "Riva Reno",
        "posti_totali": 470,
        "coordinate": ["44.501153", "11.336062"],
        "recensioni": []  
    },
    {
        "_id": ObjectId("69fb5785d2f7727567643c92"),
        "nome": "Autostazione",
        "posti_totali": 257,
        "coordinate": ["44.504422", "11.346514"],
        "recensioni": []
    }
])