
from datetime import datetime
from bson import ObjectId
import httpx
async def aggiorna_rilevazioni(db):

    url = "https://opendata.comune.bologna.it/api/explore/v2.1/catalog/datasets/disponibilita-parcheggi-storico/records?select=parcheggio,data,posti_liberi,posti_occupati,occupazione&order_by=data desc&limit=3"

    async with httpx.AsyncClient() as client:
        response = await client.get(url)
        data = response.json()

    records = data.get("results", [])

    mappa_parcheggi = {
        "VIII Agosto": ObjectId("69fb5785d2f7727567643c90"),
        "Riva Reno": ObjectId("69fb5785d2f7727567643c91"),
        "Autostazione": ObjectId("69fb5785d2f7727567643c92")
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
            "occupazione_percentuale": round(r.get("occupazione"), 2),
            "timestamp": datetime.fromisoformat(r.get("data"))
        }

        await db.rilevazioni.update_one(
            {
                "id_parcheggio": id_parcheggio,
                "timestamp": doc["timestamp"]
            },
            {"$set": doc},
            upsert=True
        )
