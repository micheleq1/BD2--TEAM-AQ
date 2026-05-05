import requests
from pymongo import MongoClient
from datetime import datetime

client = MongoClient("mongodb://localhost:27017/")
db = client["SmartParkingDB"]

url = "https://opendata.comune.bologna.it/api/explore/v2.1/catalog/datasets/disponibilita-parcheggi-storico/records?select=parcheggio%2C%20data%2C%20posti_liberi%2C%20posti_occupati%2C%20occupazione&order_by=data%20desc&limit=3"
response = requests.get(url)
data = response.json()
records = data.get("results", [])

mappa_parcheggi = {
    "VIII Agosto": "P1",
    "Riva Reno": "P2",
    "Autostazione": "P3"
}

for r in records:
    nome = r.get("parcheggio")
    id_parcheggio = mappa_parcheggi.get(nome)

    if id_parcheggio is None:
        continue

    doc = {
        "id_parcheggio": id_parcheggio,
        "parcheggio": nome,
        "posti_liberi": r.get("posti_liberi"),
        "posti_occupati": r.get("posti_occupati"),
        "occupazione_percentuale": r.get("occupazione"),
        "timestamp": datetime.fromisoformat(r.get("data"))
    }

    db.rilevazioni.update_one(
        {
            "id_parcheggio": id_parcheggio,
            "timestamp": doc["timestamp"]
        },
        {"$set": doc},
        upsert=True
    )

print("Import completato")